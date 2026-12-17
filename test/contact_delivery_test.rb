require_relative "../contact_delivery"

class FakeDelivery < ContactDelivery
    attr_reader :sent
    attr_accessor :slack_fails, :turnstile_result

    def initialize(config)
      super
      @sent = []
    end

    private

    def post(uri, body, content_type)
      if uri.host == "challenges.cloudflare.com"
        Struct.new(:body).new(JSON.generate(turnstile_result || { success: true, hostname: "example.com", action: "contact" }))
      else
        raise "Slack failed" if slack_fails
        @sent << JSON.parse(body)
      end
    end

    def send_email(values)
      @sent << values
    end
end
def expect_error(error)
  begin
    yield
  rescue error
    return
  end
  raise "Expected #{error}"
end

config = {
  "TURNSTILE_SECRET_KEY" => "secret", "TURNSTILE_HOSTNAME" => "example.com",
  "SLACK_WEBHOOK_URL" => "https://hooks.slack.com/services/test/test/test",
  "SMTP_HOST" => "smtp.example.com", "SMTP_USERNAME" => "user", "SMTP_PASSWORD" => "password",
  "CONTACT_FROM_EMAIL" => "site@example.com", "CONTACT_TO_EMAIL" => "info@example.com"
}
params = { "name" => "Test", "email" => "test@example.com", "phone" => "", "address" => "Testvej 1", "city" => "Brøndby", "company" => "Testfirma", "message" => "Hej <!channel>", "website" => "", "cf-turnstile-response" => "token" }
delivery = FakeDelivery.new(config)
delivery.deliver(params, "127.0.0.1")
raise "Expected email and Slack delivery" unless delivery.sent.length == 2
raise "Slack mention was not escaped" unless delivery.sent.last.fetch("text").include?("&lt;!channel&gt;")
%w[address city company].each do |field|
  raise "Email missing #{field}" unless delivery.sent.first[field] == params[field] && delivery.send(:message_text, delivery.sent.first).include?(params[field])
  raise "Slack missing #{field}" unless delivery.sent.last.fetch("text").include?(params[field])
end
delivery.deliver(params.reject { |key, _| %w[address city company].include?(key) }, "127.0.0.1")

delivery = FakeDelivery.new(config)
[{ "website" => "spam" }, { "email" => "bad\r\nBcc: spam@example.com" }, { "message" => "x" * 5001 }, { "address" => "x" * 201 }, { "city" => "A\nB" }, { "company" => "x" * 151 }, { "cf-turnstile-response" => "" }].each do |change|
  expect_error(ContactDelivery::Invalid) { delivery.deliver(params.merge(change), "127.0.0.1") }
end
raise "Invalid submissions must not be delivered" unless delivery.sent.empty?

[{ success: false }, { success: true, hostname: "other.example.com", action: "contact" }, { success: true, hostname: "example.com", action: "other" }].each do |result|
  delivery.turnstile_result = result
  expect_error(ContactDelivery::Invalid) { delivery.deliver(params, "127.0.0.1") }
end
delivery.turnstile_result = nil
raise "Failed challenges must not be delivered" unless delivery.sent.empty?

config["SLACK_WEBHOOK_URL"] = "https://example.com/services/test"
expect_error(ContactDelivery::Unavailable) { delivery.deliver(params, "127.0.0.1") }
raise "Invalid configuration must not deliver" unless delivery.sent.empty?
config["SLACK_WEBHOOK_URL"] = "https://hooks.slack.com/services/test/test/test"

delivery.slack_fails = true
expect_error(ContactDelivery::PartialDelivery) { delivery.deliver(params, "127.0.0.1") }
raise "Partial delivery should send only email" unless delivery.sent.length == 1
puts "Passed: contact delivery, validation, spam protection and partial failures."

require "rack/mock"
require_relative "../app"

class RouteDelivery
  class << self
    attr_accessor :failure, :received
  end

  def deliver(params, remote_ip)
    self.class.received = [params, remote_ip]
    raise self.class.failure if self.class.failure
  end
end

original_delivery = App.contact_delivery
original_site_key = ENV["TURNSTILE_SITE_KEY"]
begin
  App.set :contact_delivery, RouteDelivery
  ENV["TURNSTILE_SITE_KEY"] = "test-site-key"
  request = Rack::MockRequest.new(App)
  page = request.get("/kontakt-os/")
  raise "Contact form missing" unless page.body.include?('action="/kontakt-os/" method="post"') && page.body.include?('data-action="contact"')
  %w[address city company].each do |field|
    raise "Missing optional #{field} input" unless page.body.match?(/<input\b(?=[^>]*name="#{field}")(?![^>]*\brequired\b)[^>]*>/)
  end

  body = URI.encode_www_form(params.merge("name" => '<script>alert(1)</script>'))
  RouteDelivery.failure = ContactDelivery::Invalid
  response = request.post("/kontakt-os/?sent=1", "CONTENT_TYPE" => "application/x-www-form-urlencoded", input: body)
  raise "Invalid submission should show an error" unless response.status == 422 && response.body.include?("Kontrollér felterne")
  raise "Form values must be escaped" unless response.body.include?("&lt;script&gt;") && !response.body.include?("<script>alert(1)</script>")
  %w[address city company].each { |field| raise "Missing preserved #{field}" unless response.body.include?(%(value="#{params[field]}")) }

  RouteDelivery.failure = nil
  response = request.post("/kontakt-os/", "CONTENT_TYPE" => "application/x-www-form-urlencoded", input: body)
  raise "Successful submission should redirect" unless response.status == 303 && response["Location"].include?("sent=1")
  raise "Submission was not passed to delivery" unless RouteDelivery.received.first["email"] == params["email"]

  RouteDelivery.failure = ContactDelivery::PartialDelivery
  response = request.post("/kontakt-os/", "CONTENT_TYPE" => "application/x-www-form-urlencoded", input: body)
  raise "Partial delivery should not offer resubmission" unless response.status == 502 && response.body.include?("Send den ikke igen") && !response.body.include?('method="post"')
ensure
  App.set :contact_delivery, original_delivery
  original_site_key ? ENV["TURNSTILE_SITE_KEY"] = original_site_key : ENV.delete("TURNSTILE_SITE_KEY")
end
puts "Passed: contact form rendering, submission, escaping and partial delivery."