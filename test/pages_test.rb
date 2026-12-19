require "rack/mock"
require_relative "../app"

request = Rack::MockRequest.new(App)
paths = %w[
  /
  /terrasse-tilbygning/
  /gulv-loft/
  /kokken/
  /tag/
  /total-entrepriser-renoveringer/
  /andet/
  /kontakt-os/
  /cookie-politik/
]
responses = {}
origin = "https://groenneled.dk"
robots = request.get("/robots.txt")
raise "Missing crawler access or sitemap" unless robots.ok? && robots.media_type == "text/plain" && robots.body.include?("User-agent: *\nAllow: /") && robots.body.include?("Sitemap: #{origin}/sitemap.xml")
sitemap = request.get("/sitemap.xml")
raise "Missing XML sitemap" unless sitemap.ok? && sitemap.media_type == "application/xml"
locations = sitemap.body.scan(%r{<loc>([^<]+)</loc>}).flatten
raise "Sitemap must list exactly the canonical pages" unless locations.sort == paths.map { |path| origin + path }.sort
directory = request.get("/llms.txt")
raise "Missing assistant directory" unless directory.ok? && directory.media_type == "text/plain" && directory.body.include?("#{origin}/kontakt-os/")

def metadata(body)
  JSON.parse(body[%r{<script type="application/ld\+json">(.*?)</script>}m, 1]).fetch("@graph")
end

paths.each do |path|
  response = request.get(path)
  raise "#{path}: expected 200, got #{response.status}" unless response.status == 200
  canonical = origin + path
  raise "#{path}: wrong canonical" unless response.body.scan(/rel="canonical" href="([^"]+)"/).flatten == [canonical]
  raise "#{path}: wrong sharing URL" unless response.body.include?(%(property="og:url" content="#{canonical}"))
  raise "#{path}: not indexable" if response.body.include?("noindex")
  image = response.body[/property="og:image" content="([^"]+)"/, 1]
  raise "#{path}: invalid preview" unless image.start_with?("#{origin}/images/") && request.get(URI(image).path).ok?
  graph = metadata(response.body)
  page = graph.find { |node| node["url"] == canonical && node["@type"].end_with?("Page") }
  raise "#{path}: incorrect page metadata" unless page && page["name"] == CGI.unescapeHTML(response.body[/<title>(.*?)<\/title>/, 1])
  company = graph.find { |node| node["@id"] == page.dig("about", "@id") }
  raise "#{path}: inconsistent company details" unless company && [company["email"], company["telephone"], company.dig("identifier", "value")].all? { |value| response.body.split("</head>").last.include?(value) }
  raise "#{path}: missing page heading" unless response.body.scan(/<h1\b/).size == 1
  %w[header main footer].each do |element|
    raise "#{path}: expected one #{element}" unless response.body.scan(/<#{element}\b/).size == 1
  end
  responses[path] = response.body

  next if path == "/"

  bare_response = request.get(path.delete_suffix("/"))
  raise "#{path}: slashless route differs" unless bare_response.status == 200 && bare_response.body == response.body
  raise "#{path}: missing active navigation" unless response.body.include?('aria-current="page"')
end

homepage = responses.fetch("/")
raise "Tracking parameters should not change page metadata" unless request.get("/tag?utm_source=chatgpt.com").body == responses.fetch("/tag/")
raise "Confirmation should not be indexed" unless request.get("/kontakt-os/?sent=1").body.include?('name="robots" content="noindex"')
raise "Contact page schema missing" unless metadata(responses.fetch("/kontakt-os/")).any? { |node| node["@type"] == "ContactPage" }
stylesheet = File.read(File.join(App.public_folder, "application.css"))
raise "Stylesheet URL should use its content version" unless homepage.include?(%(/application.css?v=#{Digest::SHA256.hexdigest(stylesheet)[0, 12]}))
javascript = File.read(File.join(App.public_folder, "application.js"))
raise "JavaScript URL should use its content version" unless homepage.include?(%(/application.js?v=#{Digest::SHA256.hexdigest(javascript)[0, 12]}))
logo_classes = homepage[/<img\b[^>]*src="\/images\/groenneled-logo\.png"[^>]*class="([^"]*)"/, 1].to_s.split
logo_classes.grep(/\A[hw]-\d+\z/).each do |utility|
  raise "Stylesheet: missing #{utility}" unless stylesheet.match?(/\.#{Regexp.escape(utility)}(?=[\s,{])/)
end
%w[
  id="projekter"
  id="ydelser"
  project-contact__cta
  href="/kontakt-os/"
  mobile-contact-bar
].each do |feature|
  raise "Homepage: missing interactive feature #{feature}" unless homepage.include?(feature)
end
raise "Homepage: 3D material viewer should be removed" if homepage.include?("data-material-viewer") || homepage.include?("data-material-canvas")
raise "Homepage: showcase should be on service pages" if homepage.include?("data-detail-toggle") || homepage.include?("data-showcase=")
raise "Homepage: unfinished placeholder content should not be displayed" if homepage.match?(/pladsholder/i)
raise "Homepage: hero link should point to services" unless homepage.match?(/href="#ydelser"[^>]*>Se vores ydelser/)
raise "Navigation: services link should match its section" unless homepage.include?('href="/#ydelser">Det vi laver</a>') && homepage.include?("01 / Det vi laver")
timeline = homepage[/<section id="hvorfor-os".*?<\/section>/m]
raise "Homepage: timeline needs five illustrated stages" unless timeline && timeline.scan(/<li class="why-item(?: timeline-build)?">/).size == 5 && timeline.scan('class="timeline-illustration"').size == 5
raise "Homepage: contract and documentation should surround the building phase" unless timeline.match?(/Kontrakt.*Under byggeriet.*Dokumentation.*\(hvis påkrævet\)/m)
raise "Homepage: contract and documentation need explanations" unless timeline.include?("Vi aftaler opgavens omfang og vilkår") && timeline.include?("Du modtager dokumentation for det udførte arbejde")
raise "Homepage: timeline should not contain photos" if timeline.include?("<img")
raise "Homepage: duplicate process section should be removed" if homepage.include?('id="proces"') || homepage.include?("04 / Fra idé til virkelighed")
faq = homepage[/<section id="faq".*?<\/section>/m]
raise "Homepage: FAQ should cover AB Forbruger" unless faq && faq.include?("AB Forbruger")
raise "Homepage: FAQ should explain totalentreprise" unless faq.include?("Hvad er en totalentreprise?") && faq.include?("Hvornår giver totalentreprise mening?")
%w[Østsjælland Nordsjælland Hørsholm Gladsaxe Bagsværd Helsingør Gentofte].each do |place|
  raise "Homepage: FAQ missing service area #{place}" unless faq.include?(place)
end
%w[terrasse gulv kokken tag totalentreprise andet].each do |service|
  card = homepage[/<article id="#{service}"[^>]*>.*?<\/article>/m]
  raise "Homepage: #{service} needs an image card" unless card && card.match?(/<img\b[^>]*class="service-image"/)
end
{ "totalentreprise" => ["/total-entrepriser-renoveringer/", "/images/totaltentreprise_ai.png"], "andet" => ["/andet/", "/images/other_ai.png"] }.each do |service, (path, image)|
  card = homepage[/<article id="#{service}"[^>]*>.*?<\/article>/m]
  raise "Homepage: #{service} needs its configured image and links" unless card.include?(%(src="#{image}")) && card.scan(%(href="#{path}")).size == 3
  raise "#{path}: missing service image" unless responses.fetch(path).include?(%(src="#{image}"))
end
raise "Homepage: missing respect for customers' homes" unless homepage.include?("Som håndværkere er vi gæster i dit hjem")
responses.each do |path, body|
  raise "#{path}: missing company CVR number" unless body.include?("CVR: 44420163")
  raise "#{path}: company address should not be displayed" if body.include?("Mellemmarksvej 5") || body.include?("maps.app.goo.gl/qt9ejw4Qv78Cx7Aa9")
end
raise "Cookie policy: questions section should be removed" if responses.fetch("/cookie-politik/").include?("Spørgsmål?")

raise "Pages should have unique titles" unless responses.values.map { |body| body[/<title>(.*?)<\/title>/, 1] }.uniq.size == paths.size

SERVICE_PAGES.each do |slug, page|
  body = responses.fetch("/#{slug}/")
  url = "#{origin}/#{slug}/"
  raise "#{slug}: missing assistant link" unless directory.body.include?("(#{url}): #{page[:description]}")
  web_page = metadata(body).find { |node| node["@type"] == "WebPage" }
  service = web_page.fetch("mainEntity")
  raise "#{slug}: wrong service metadata" unless service["@type"] == "Service" && service["description"] == page[:description] && service["provider"] == web_page["about"]
  raise "#{slug}: wrong breadcrumb" unless web_page.dig("breadcrumb", "itemListElement").map { |item| item["item"] } == ["#{origin}/", url]
  raise "#{slug}: missing configured hero image" unless body.include?(%(src="#{page[:image]}"))
  raise "#{slug}: shared placeholder video should not autoplay" if body.include?("autoplay")
  next unless page[:showcases]

  page[:showcases].each do |key, _label|
    raise "#{slug}: missing #{key} showcase" unless body.include?(%(data-showcase="#{key}"))
  end
  raise "#{slug}: expected three detail markers" unless body.scan(/data-detail-toggle\b/).size == 3
  raise "#{slug}: missing detail panel" unless body.include?('id="detail-note"') && body.include?("data-detail-close")
  raise "#{slug}: missing reference disclaimer" unless body.include?("ikke dokumentation for et bestemt Grønneled-projekt")
  hero = body[/<main\b.*?<section\b.*?<\/section>/m]
  raise "#{slug}: detail markers should be in the hero" unless hero && hero.scan(/data-detail-toggle\b/).size == 3
  raise "#{slug}: duplicate showcase section" if body.include?('class="project-showcase wrap')
end

floor_page = responses.fetch("/gulv-loft/")
%w[/images/gulv_ai.png /images/loft_ai.png].each do |image|
  raise "Floor and ceiling page: missing #{image}" unless floor_page.include?(%(src="#{image}"))
end

responses.each do |path, body|
  body.scan(/(?:href|src|srcset)="([^"]+)"/).flatten.each do |url|
    next unless url.start_with?("/", "#")

    destination, fragment = url.split("#", 2)
    destination = path if destination.empty?
    target = responses[destination] || request.get(destination).then do |response|
      raise "#{path}: broken local link #{url} (#{response.status})" unless response.status == 200
      response.body
    end
    if fragment && !target.include?("id=\"#{fragment}\"")
      raise "#{path}: missing anchor #{url}"
    end
  end
end

tag_page = SERVICE_PAGES.fetch("tag")
original_video = tag_page[:hero_video]
begin
  tag_page[:hero_video] = "/videos/tag.mp4"
  video_response = request.get("/tag/")
  raise "Tag page: missing user-controlled hero video" unless video_response.body.include?('<video class="service-hero-video" controls playsinline preload="none"')
  raise "Tag page: video should not autoplay" if video_response.body.include?("autoplay")
  raise "Tag page: missing video source" unless video_response.body.include?('<source src="/videos/tag.mp4" type="video/mp4">')
  raise "Tag page: missing poster fallback" unless video_response.body.include?('poster="/images/tag_ai.png"') && video_response.body.include?('<img src="/images/tag_ai.png"')
ensure
  if original_video
    tag_page[:hero_video] = original_video
  else
    tag_page.delete(:hero_video)
  end
end

%w[/missing /tag/extra /prefix/tag/].each do |path|
  raise "#{path}: expected 404" unless request.get(path).status == 404
end

puts "Passed: all #{paths.size} pages, discovery files, canonical URLs, structured data, previews, shared layout, local links, images and anchors."
