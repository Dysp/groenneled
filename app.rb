require "sinatra/base"
require "digest"
require "cgi"
require_relative "pages"
require_relative "search_metadata"
require_relative "contact_delivery"

class App < Sinatra::Base
  include SearchMetadata

  set :contact_delivery, ContactDelivery

  helpers do
    def service_pages
      SERVICE_PAGES
    end

    def customer_pages = CUSTOMER_PAGES

    def webp_path(image)
      image.sub(/\.(?:png|jpe?g)\z/, ".webp")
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

  get "/robots.txt" do
    content_type :txt
    "User-agent: *\nAllow: /\n\nSitemap: #{SITE_URL}/sitemap.xml\n"
  end

  get "/sitemap.xml" do
    content_type "application/xml"
    paths = ["/", *service_pages.merge(customer_pages).keys.map { |slug| "/#{slug}/" }, "/om-os/", "/kontakt-os/", "/cookie-politik/"]
    urls = paths.map { |path| "  <url><loc>#{h(SITE_URL + path)}</loc></url>" }
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
      #{urls.join("\n")}
      </urlset>
    XML
  end

  get "/llms.txt" do
    content_type :txt
    services = ([HOME_SERVICE] | service_pages.keys).map do |slug|
      page = service_pages.fetch(slug)
      "- [#{page[:title]}](#{SITE_URL}/#{slug}/): #{page[:description]}"
    end
    customers = customer_pages.map do |slug, page|
      "- [#{page[:title]}](#{SITE_URL}/#{slug}/): #{page[:description]}"
    end
    <<~TEXT
      # #{COMPANY_NAME}

      > #{HOME_DESCRIPTION}

      ## Ydelser

      #{services.join("\n")}

      ## Erhverv og det offentlige

      #{customers.join("\n")}

      ## Virksomhed og kontakt

      - [Om #{COMPANY_NAME}](#{SITE_URL}/om-os/): CVR #{CVR}.
      - [Ofte stillede spørgsmål](#{SITE_URL}/om-os/#faq): Hvad er forskellen på fag-, hoved- og totalentreprise, og hvad er AB Forbruger?
      - [Kontakt](#{SITE_URL}/kontakt-os/): #{PHONE} eller #{EMAIL}.
    TEXT
  end

  get "/" do
    @title = "Fag-, hoved- og totalentreprise i København og Nordsjælland"
    @description = HOME_DESCRIPTION
    erb :index
  end

  SERVICE_PAGES.merge(CUSTOMER_PAGES).each do |slug, page|
    get %r{/#{slug}/?} do
      @page = page
      @title = page[:title]
      @description = page[:description]
      erb :service
    end
  end

  get %r{/om-os/?} do
    @title = "Om os"
    @description = ABOUT_DESCRIPTION
    erb :about
  end

  get %r{/kontakt-os/?} do
    @title = "Kontakt os"
    @description = CONTACT_DESCRIPTION
    headers "Cache-Control" => "no-store"
    erb :contact
  end

  post "/kontakt-os/" do
    @title = "Kontakt os"
    @description = CONTACT_DESCRIPTION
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
