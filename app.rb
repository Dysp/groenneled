require "sinatra/base"
require "digest"
require "cgi"
require_relative "pages"
require_relative "contact_delivery"

class App < Sinatra::Base
  set :contact_delivery, ContactDelivery

  helpers do
    def service_pages
      SERVICE_PAGES
    end

    def current_page?(path)
      request.path_info.delete_suffix("/") == path.delete_suffix("/")
    end

    def stylesheet_version
      Digest::SHA256.file(File.join(settings.public_folder, "application.css")).hexdigest[0, 12]
    end

    def javascript_version
      Digest::SHA256.file(File.join(settings.public_folder, "application.js")).hexdigest[0, 12]
    end

    def h(value)
      CGI.escapeHTML(value.to_s)
    end
  end

  get "/" do
    erb :index
  end

  SERVICE_PAGES.each do |slug, page|
    get %r{/#{slug}/?} do
      @page = page
      @title = page[:title]
      @description = page[:description]
      erb :service
    end
  end

  get %r{/kontakt-os/?} do
    @title = "Kontakt os"
    @description = "Kontakt Grønneled Tømrerentreprise i Brøndby på 93 93 87 35 eller info@groenneled.dk. Få en uforpligtende snak om dit projekt."
    headers "Cache-Control" => "no-store"
    erb :contact
  end

  post "/kontakt-os/" do
    @title = "Kontakt os"
    headers "Cache-Control" => "no-store"
    content_length = request.content_length.to_s
    if !content_length.match?(/\A\d+\z/) || content_length.to_i > 16_384
      status 413
      @contact_error = "Beskeden er for stor. Forkort den og prøv igen."
      erb :contact
    else
      @values = ContactDelivery::LIMITS.keys.to_h { |key| [key, params[key].is_a?(String) ? params[key][0, 5000] : ""] }
      begin
        settings.contact_delivery.new.deliver(params, request.ip)
        redirect "/kontakt-os/?sent=1#kontaktformular", 303
      rescue ContactDelivery::Invalid
        status 422
        @contact_error = "Kontrollér felterne og gennemfør spamkontrollen, før du prøver igen."
        erb :contact
      rescue ContactDelivery::PartialDelivery
        warn "Contact form: email delivered, Slack notification failed"
        status 502
        @contact_partial = true
        erb :contact
      rescue StandardError => error
        warn "Contact form delivery failed: #{error.class}"
        status 503
        @contact_error = "Beskeden kunne ikke sendes. Prøv igen senere, eller kontakt os via telefon eller e-mail."
        erb :contact
      end
    end
  end

  get %r{/cookie-politik/?} do
    @title = "Cookiepolitik"
    @description = "Information om cookies og eksterne tjenester på Grønneleds hjemmeside."
    erb :cookies
  end
end
