require "json"

module SearchMetadata
  SITE_URL = "https://groenneled.dk"
  COMPANY_NAME = "Grønneled Tømrerentreprise"
  CVR = "44420163"
  PHONE = "+4593938735"
  EMAIL = "info@groenneled.dk"
  HOME_SERVICE = "total-entrepriser-renoveringer"
  HOME_DESCRIPTION = "Tømrer på Østsjælland og i Nordsjælland. Grønneled udfører fag-, hoved- og totalentreprise for private, virksomheder og det offentlige."
  ABOUT_DESCRIPTION = "Mød tømrerne bag #{COMPANY_NAME} i Brøndby, og få svar om fag-, hoved- og totalentreprise, pris, tidsplan, aftalevilkår og hvor vi udfører arbejde."
  CONTACT_DESCRIPTION = "Kontakt #{COMPANY_NAME} i Brøndby på 93 93 87 35 eller #{EMAIL}. Få en uforpligtende snak om dit projekt."

  def canonical_url
    "#{SITE_URL}#{request.path_info.delete_suffix('/')}/"
  end

  def page_title
    "#{@page&.dig(:search_title) || @title} | Grønneled"
  end

  def preview_source
    current_page?("/") ? SERVICE_PAGES.fetch(HOME_SERVICE) : @page
  end

  def preview_image
    SITE_URL + (preview_source&.dig(:image) || "/images/hero.png")
  end

  def preview_image_alt
    preview_source&.dig(:image_alt) || COMPANY_NAME
  end

  def structured_data
    business = {
      "@type" => "GeneralContractor", "@id" => "#{SITE_URL}/#business",
      name: COMPANY_NAME, url: "#{SITE_URL}/", logo: "#{SITE_URL}/images/groenneled-logo.png",
      telephone: PHONE, email: EMAIL, areaServed: ["Østsjælland", "Nordsjælland", "København"],
      identifier: { "@type" => "PropertyValue", propertyID: "CVR", value: CVR }
    }
    provider = { "@id" => business["@id"] }
    website = {
      "@type" => "WebSite", "@id" => "#{SITE_URL}/#website", url: "#{SITE_URL}/",
      name: COMPANY_NAME, inLanguage: "da-DK", publisher: provider
    }
    page = {
      "@type" => { "/om-os/" => "AboutPage", "/kontakt-os/" => "ContactPage" }.fetch(canonical_url.delete_prefix(SITE_URL), "WebPage"),
      "@id" => "#{canonical_url}#page", url: canonical_url, name: page_title,
      description: @description, inLanguage: "da-DK", isPartOf: { "@id" => website["@id"] },
      about: provider
    }
    if @page
      page[:mainEntity] = {
        "@type" => "Service", "@id" => "#{canonical_url}#service", url: canonical_url,
        name: @page[:search_title] || @title, description: @description, image: preview_image,
        provider: provider, areaServed: business[:areaServed]
      }
      page[:breadcrumb] = {
        "@type" => "BreadcrumbList", itemListElement: [
          { "@type" => "ListItem", position: 1, name: "Forside", item: website[:url] },
          { "@type" => "ListItem", position: 2, name: @title, item: canonical_url }
        ]
      }
    end
    JSON.generate("@context" => "https://schema.org", "@graph" => [business, website, page]).gsub("<", '\\u003c')
  end
end