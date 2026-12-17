require "base64"
require "json"
require "net/http"
require "net/smtp"
require "uri"

class ContactDelivery
  class Invalid < StandardError; end
  class Unavailable < StandardError; end
  class PartialDelivery < StandardError; end

  EMAIL = /\A[A-Za-z0-9.!\#$%&'*+\/= ?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,}\z/x
  LIMITS = { "name" => 100, "email" => 254, "phone" => 40, "address" => 200, "city" => 100, "company" => 150, "message" => 5000 }.freeze

  def initialize(config = ENV)
    @config = config
  end

  def deliver(params, remote_ip)
    values = LIMITS.to_h { |key, limit| [key, params[key].is_a?(String) ? params[key].strip : ""] }
    raise Invalid unless params["website"].to_s.empty?
    raise Invalid unless LIMITS.all? { |key, limit| values[key].length <= limit }
    raise Invalid if values["name"].empty? || values["message"].empty? || !EMAIL.match?(values["email"])
    raise Invalid if values.values.any? { |value| value.match?(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/) }
    raise Invalid if %w[name email phone address city company].any? { |key| values[key].match?(/[\r\n]/) }

    validate_config!
    verify_turnstile!(params["cf-turnstile-response"], remote_ip)
    send_email(values)
    begin
      send_slack(values)
    rescue StandardError
      raise PartialDelivery
    end
  end

  private

  def validate_config!
    required = %w[TURNSTILE_SECRET_KEY TURNSTILE_HOSTNAME SLACK_WEBHOOK_URL SMTP_HOST SMTP_USERNAME SMTP_PASSWORD CONTACT_FROM_EMAIL CONTACT_TO_EMAIL]
    raise Unavailable if required.any? { |key| @config[key].to_s.empty? }
    raise Unavailable unless EMAIL.match?(@config["CONTACT_FROM_EMAIL"]) && EMAIL.match?(@config["CONTACT_TO_EMAIL"])
    uri = URI.parse(@config["SLACK_WEBHOOK_URL"])
    raise Unavailable unless uri.is_a?(URI::HTTPS) && uri.host == "hooks.slack.com" && uri.port == 443 && uri.path.start_with?("/services/") && !uri.userinfo
    port = Integer(@config.fetch("SMTP_PORT", "587"))
    raise Unavailable unless (1..65_535).cover?(port)
  rescue URI::InvalidURIError, ArgumentError
    raise Unavailable
  end

  def verify_turnstile!(token, remote_ip)
    raise Invalid unless token.is_a?(String) && token.length.between?(1, 2048)
    response = post(URI("https://challenges.cloudflare.com/turnstile/v0/siteverify"), URI.encode_www_form(secret: @config["TURNSTILE_SECRET_KEY"], response: token, remoteip: remote_ip), "application/x-www-form-urlencoded")
    result = JSON.parse(response.body)
    raise Invalid unless result["success"] == true && result["hostname"] == @config["TURNSTILE_HOSTNAME"] && result["action"] == "contact"
  rescue JSON::ParserError
    raise Unavailable
  end

  def send_email(values)
    body = message_text(values)
    mail = [
      "From: #{@config['CONTACT_FROM_EMAIL']}",
      "To: #{@config['CONTACT_TO_EMAIL']}",
      "Reply-To: #{values['email']}",
      "Subject: Ny kontaktformular fra Groenneled.dk",
      "MIME-Version: 1.0",
      "Content-Type: text/plain; charset=UTF-8",
      "Content-Transfer-Encoding: base64",
      "",
      Base64.strict_encode64(body).scan(/.{1,76}/).join("\r\n")
    ].join("\r\n")
    smtp = Net::SMTP.new(@config["SMTP_HOST"], Integer(@config.fetch("SMTP_PORT", "587")))
    smtp.open_timeout = 5
    smtp.read_timeout = 10
    smtp.enable_starttls
    smtp.start(@config.fetch("SMTP_HELO", "localhost"), @config["SMTP_USERNAME"], @config["SMTP_PASSWORD"], :plain) do |connection|
      connection.send_message(mail, @config["CONTACT_FROM_EMAIL"], @config["CONTACT_TO_EMAIL"])
    end
  end

  def send_slack(values)
    text = message_text(values).gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
    post(URI(@config["SLACK_WEBHOOK_URL"]), JSON.generate(text: text), "application/json")
  end

  def message_text(values)
    "Ny kontaktforespørgsel\n\nNavn: #{values['name']}\nE-mail: #{values['email']}\nTelefon: #{values['phone']}\nAdresse: #{values['address']}\nBy: #{values['city']}\nVirksomhedsnavn: #{values['company']}\n\nBesked:\n#{values['message']}"
  end

  def post(uri, body, content_type)
    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = content_type
    request.body = body
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) { |http| http.request(request) }
    raise Unavailable unless response.is_a?(Net::HTTPSuccess)
    response
  end
end