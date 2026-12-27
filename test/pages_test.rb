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
  /erhverv/
  /offentlig/
  /om-os/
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

def check_image(response, source)
  raise "Missing or invalid image: #{source}" unless response.ok? && response.media_type.to_s.start_with?("image/") && !response.body.empty?
end

def section(body, id)
  body[%r{<section\b[^>]*\bid="#{id}"[^>]*>.*?</section>}m] || raise("Missing section ##{id}")
end

def navigation_links(nav)
  nav.scan(%r{<a\b[^>]*href="([^"]+)"[^>]*>([^<]+)}).map { |href, label| [href, CGI.unescapeHTML(label.strip)] }
end

def check_illustration(image, slug)
  page = SERVICE_PAGES.fetch(slug)
  source = page.fetch(:image).sub(/\.png\z/, ".webp")
  raise "Homepage: expected #{source}" unless image && image.include?(%(src="#{source}"))
  alt = CGI.unescapeHTML(image[/alt="([^"]*)"/, 1].to_s)
  raise "Homepage: #{slug} should describe an illustration" unless alt == page.fetch(:image_alt) && alt.start_with?("Illustration", "Visualisering")
  source
end

total_path = "/total-entrepriser-renoveringer/"
menu_links = [
  ["/#ydelser", "Ydelser"], [total_path, "Totalentreprise"], ["/erhverv/", "Erhverv"],
  ["/offentlig/", "Offentlig"], ["/om-os/", "Om os"], ["/kontakt-os/", "Kontakt"]
]

paths.each do |path|
  response = request.get(path)
  raise "#{path}: expected 200, got #{response.status}" unless response.status == 200
  canonical = origin + path
  raise "#{path}: wrong canonical" unless response.body.scan(/rel="canonical" href="([^"]+)"/).flatten == [canonical]
  raise "#{path}: wrong sharing URL" unless response.body.include?(%(property="og:url" content="#{canonical}"))
  raise "#{path}: not indexable" if response.body.include?("noindex")
  tags = response.body.scan(/<meta (?:property|name)="([^"]+)" content="([^"]*)"/).to_h.transform_values { |value| CGI.unescapeHTML(value) }
  image = tags.fetch("og:image")
  raise "#{path}: invalid preview" unless image.start_with?("#{origin}/images/") && !tags.fetch("og:image:alt").strip.empty?
  check_image(request.get(URI(image).path), image)
  graph = metadata(response.body)
  page = graph.find { |node| node["url"] == canonical && node["@type"].end_with?("Page") }
  title = CGI.unescapeHTML(response.body[/<title>(.*?)<\/title>/, 1])
  description = tags.fetch("description")
  raise "#{path}: inconsistent titles" unless page && page["name"] == title && tags["og:title"] == title
  raise "#{path}: inconsistent descriptions" unless !description.strip.empty? && page["description"] == description && tags["og:description"] == description
  if path == "/"
    raise "Homepage: missing SEO focus in title" unless ["Totalentreprise", "København", "Nordsjælland"].all? { |term| title.include?(term) }
    raise "Homepage: missing area and audiences in description" unless ["Østsjælland", "Nordsjælland", "virksomheder", "det offentlige"].all? { |term| description.include?(term) }
    raise "Homepage: inconsistent assistant description" unless directory.body.lines.map(&:chomp).include?("> #{description}")
    raise "Homepage: assistant directory should lead with totalentreprise" unless directory.body[/^- \[.*?\]\(([^)]+)\)/, 1] == origin + total_path
    villa_service = SERVICE_PAGES.fetch("total-entrepriser-renoveringer")
    raise "Homepage: preview should match the villa illustration" unless image == origin + villa_service.fetch(:image) && tags["og:image:alt"] == villa_service.fetch(:image_alt)
  end
  company = graph.find { |node| node["@id"] == page.dig("about", "@id") }
  raise "#{path}: inconsistent company details" unless company && [company["email"], company["telephone"], company.dig("identifier", "value")].all? { |value| response.body.split("</head>").last.include?(value) }
  raise "#{path}: missing page heading" unless response.body.scan(/<h1\b/).size == 1
  %w[header main footer].each do |element|
    raise "#{path}: expected one #{element}" unless response.body.scan(/<#{element}\b/).size == 1
  end
  header = response.body[%r{<header\b.*?</header>}m]
  menu = header[%r{<nav\b[^>]*id="mobile-menu"[^>]*>.*?</nav>}m]
  raise "#{path}: missing menu toggle" unless menu && header.match?(/<button\b[^>]*data-menu-button[^>]*aria-controls="mobile-menu"/)
  raise "#{path}: wrong main navigation" unless navigation_links(menu) == menu_links
  active = menu.scan(/<a\b[^>]*aria-current="page"[^>]*>/).map { |link| link[/href="([^"]+)"/, 1] }
  raise "#{path}: wrong active navigation" unless active == [path].intersection([total_path, "/erhverv/", "/offentlig/", "/om-os/", "/kontakt-os/"])
  raise "#{path}: missing header contact action" unless header.include?('href="/kontakt-os/#kontaktformular"')
  responses[path] = response.body

  next if path == "/"

  bare_response = request.get(path.delete_suffix("/"))
  raise "#{path}: slashless route differs" unless bare_response.status == 200 && bare_response.body == response.body
end

homepage = responses.fetch("/")
raise "Tracking parameters should not change page metadata" unless request.get("/tag?utm_source=chatgpt.com").body == responses.fetch("/tag/")
raise "Confirmation should not be indexed" unless request.get("/kontakt-os/?sent=1").body.include?('name="robots" content="noindex"')
raise "Contact page schema missing" unless metadata(responses.fetch("/kontakt-os/")).any? { |node| node["@type"] == "ContactPage" }
stylesheet = File.read(File.join(App.public_folder, "application.css"))
raise "Stylesheet URL should use its content version" unless homepage.include?(%(/application.css?v=#{Digest::SHA256.hexdigest(stylesheet)[0, 12]}))
javascript = File.read(File.join(App.public_folder, "application.js"))
raise "JavaScript URL should use its content version" unless homepage.include?(%(/application.js?v=#{Digest::SHA256.hexdigest(javascript)[0, 12]}))
raise "Homepage: unexpected mobile contact bar" if homepage.include?("mobile-contact-bar")
raise "Homepage: 3D material viewer should be removed" if homepage.include?("data-material-viewer") || homepage.include?("data-material-canvas")
raise "Homepage: showcase should be on service pages" if homepage.include?("data-detail-toggle") || homepage.include?("data-showcase=")
raise "Homepage: unfinished placeholder content should not be displayed" if homepage.match?(/pladsholder/i)

villa, approach = homepage.scan(%r{<section\b.*?</section>}m).first(2)
raise "Homepage: missing approach strip after the hero" unless approach.include?('aria-label="Vores tilgang"') && ["Mellemstore og store projekter", "Kvalitet i hver eneste detalje", "En personlig og tryg proces"].all? { |line| approach.include?(line) }
raise "Homepage: villa should introduce residential renovation" unless villa.include?("Tømrer &amp; totalentreprise") && villa.include?("private boligejere i København og Nordsjælland")
raise "Homepage: missing villa actions" unless villa.include?('href="#ydelser"') && villa.include?('href="/kontakt-os/"')
slides = villa.scan(/<img\b[^>]*>/)
raise "Homepage: expected three villa slides" unless slides.size == 3
sources = %w[total-entrepriser-renoveringer kokken terrasse-tilbygning].each_with_index.map do |slug, index|
  slide = slides.fetch(index)
  raise "Homepage: wrong initial visibility for #{slug}" unless slide.include?(%(aria-hidden="#{index != 0}"))
  raise "Homepage: wrong image priority for #{slug}" unless slide.include?(%(fetchpriority="#{index.zero? ? 'high' : 'low'}"))
  check_illustration(slide, slug)
end
preloads = homepage.split("</head>").first.scan(/<link\b[^>]*>/).select { |link| link.include?('rel="preload"') && link.include?('as="image"') }
raise "Homepage: preload only the first optimized villa image" unless preloads.size == 1 && preloads.first.include?(%(href="#{sources.first}")) && preloads.first.include?('fetchpriority="high"')
raise "Homepage: missing live slide count" unless villa.match?(%r{aria-live="polite"[^>]*>\s*<span data-current>01</span>.*?03</span>}m)
{ "-1" => "Forrige billede", "1" => "Næste billede" }.each do |step, label|
  raise "Homepage: missing #{label} control" unless villa.scan(/<button\b[^>]*>/).any? { |button| button.include?(%(data-step="#{step}")) && button.include?(%(aria-label="#{label}")) }
end
portfolio = section(homepage, "ydelser")
raise "Homepage: missing service overview or visualization disclosure" unless portfolio.include?("Det vi laver") && portfolio.include?("Plads til dine idéer.") && portfolio.include?("Billederne er visualiseringer, ikke fotos af udførte Grønneled-projekter.")
raise "Homepage: illustrations must not be presented as completed projects" if portfolio.match?(/(?:vores|udførte|gennemførte|realiserede) projekter|kundecases/i)
articles = portfolio.scan(%r{<article\b.*?</article>}m)
raise "Homepage: expected six featured services" unless articles.size == 6
raise "Homepage: totalentreprise must lead services" unless articles.first.include?(%(href="#{total_path}"))
{ "terrasse-tilbygning" => "Terrasse & tilbygning", "gulv-loft" => "Gulv & loft", "kokken" => "Køkken", "tag" => "Tag & tagrenovering", "total-entrepriser-renoveringer" => "Totalentreprise & renovering", "andet" => "Andet" }.each do |slug, caption|
  article = articles.find { |item| item.include?(%(href="/#{slug}/")) }
  link = article && article[%r{<a\b[^>]*href="/#{slug}/"[^>]*>(.*?)</a>}m, 1]
  raise "Homepage: missing linked service card for #{slug}" unless link && CGI.unescapeHTML(link).include?("<h3>#{caption}</h3>")
  check_illustration(link[/<img\b[^>]*>/], slug)
end

raise "Homepage: build story belongs on the totalentreprise page" if homepage.include?("data-build-story")
total_body = responses.fetch(total_path)
order = ["data-build-story", "<h1", "data-workload", "service-content", 'id="kontakt"'].map { |marker| total_body.index(marker) }
raise "Totalentreprise: expected build story, hero, workload, text, then contact" unless order.all? && order == order.sort
feature = section(total_body, "samlet-plan")
raise "Homepage: workload belongs on the totalentreprise page" if homepage.include?("data-workload")
raise "Homepage: workload should list every task in an ordered phase" unless feature.scan('class="workload__chip"').size == 20 && feature.scan('class="workload__lane"').size == 5
raise "Homepage: missing dedicated totalentreprise feature" unless feature.include?(%(src="#{sources.first}")) && feature.include?("samler vi hele byggeprocessen") && feature.include?("én samarbejdspartner") && feature.include?("Du skal fokusere på drømmen.")
customers = section(homepage, "kunder")
raise "Homepage: customer section should link to each audience" unless [total_path, "/erhverv/", "/offentlig/"].all? { |href| customers.include?(%(href="#{href}")) }

timeline = section(homepage, "hvorfor-os")
raise "Homepage: missing restored process title" unless timeline.include?("Fra første idé.") && timeline.include?("Til færdigt projekt.")
stages = timeline[%r{<ol\b.*?</ol>}m].to_s.scan(%r{<h3>([^<]+)</h3>\s*<p>([^<]+)</p>})
raise "Homepage: expected five explained stages in order" unless timeline.scan(/<li\b/).size == 5 && stages.map(&:first) == ["Fra idé til aftale", "Kontrakt", "Håndværket tager form", "Dokumentation", "Et færdigt projekt"]
raise "Homepage: missing contract terms" unless stages[1].last.include?("Vi aftaler opgavens omfang og vilkår") && stages[1].last.include?("AB Forbruger")
raise "Homepage: missing conditional documentation" unless stages[3].last.include?("Du modtager dokumentation for det udførte arbejde, når det er påkrævet")
raise "Homepage: expected three phase markers and two milestones" unless timeline.scan('class="timeline-marker" aria-hidden="true"').size == 3 && timeline.scan('class="timeline-milestone"').size == 2
raise "Homepage: duplicate process section should be removed" if homepage.include?('id="proces"') || homepage.include?("04 / Fra idé til virkelighed")
about_body = responses.fetch("/om-os/")
raise "Homepage: about and FAQ belong on the about page" if homepage.include?('id="om-os"') || homepage.include?('id="faq"')
raise "About page schema missing" unless metadata(about_body).any? { |node| node["@type"] == "AboutPage" }
faq = section(about_body, "faq")
answers = faq.scan(%r{<details>\s*<summary>([^<]+)</summary>\s*<p>([^<]+)</p>\s*</details>}).to_h
raise "About page: FAQ should explain totalentreprise" unless answers.fetch("Hvad er en totalentreprise?").include?("én samlet aftale") && answers.fetch("Hvornår giver totalentreprise mening?").include?("større renovering")
raise "About page: FAQ should cover AB Forbruger" unless answers.fetch("Hvordan aftaler vi pris og tidsplan?").include?("AB Forbruger")
raise "About page: FAQ should address business and public clients" unless answers.fetch("Arbejder I også for virksomheder og det offentlige?").include?("AB 18")
raise "About page: FAQ should address drawings" unless answers.fetch("Skal jeg have tegninger klar?").start_with?("Nej.")
%w[Østsjælland Nordsjælland Hørsholm Gladsaxe Bagsværd Helsingør Gentofte].each do |place|
  raise "About page: FAQ missing service area #{place}" unless answers.fetch("Hvor udfører I tømrerarbejde?").include?(place)
end
{ total_path => "/images/totaltentreprise_ai.png", "/andet/" => "/images/other_ai.png" }.each do |path, image|
  raise "#{path}: missing service image" unless responses.fetch(path).include?(%(src="#{image}"))
end
about = section(about_body, "om-os")
raise "About page: missing respect for customers' homes" unless about.include?("Som håndværkere er vi gæster i dit hjem") && about.include?('href="/kontakt-os/#kontaktformular"') && about.include?('src="/images/renovering.webp"')
responses.each do |path, body|
  raise "#{path}: missing company CVR number" unless body.include?("CVR: 44420163")
  raise "#{path}: company address should not be displayed" if body.include?("Mellemmarksvej 5") || body.include?("maps.app.goo.gl/qt9ejw4Qv78Cx7Aa9")
end
raise "Cookie policy: questions section should be removed" if responses.fetch("/cookie-politik/").include?("Spørgsmål?")

raise "Pages should have unique titles" unless responses.values.map { |body| body[/<title>(.*?)<\/title>/, 1] }.uniq.size == paths.size

SERVICE_PAGES.merge(CUSTOMER_PAGES).each do |slug, page|
  body = responses.fetch("/#{slug}/")
  url = "#{origin}/#{slug}/"
  raise "#{slug}: missing assistant link" unless directory.body.include?("(#{url}): #{page[:description]}")
  web_page = metadata(body).find { |node| node["@type"] == "WebPage" }
  service = web_page.fetch("mainEntity")
  raise "#{slug}: wrong service metadata" unless service["@type"] == "Service" && service["description"] == page[:description] && service["provider"] == web_page["about"]
  raise "#{slug}: inconsistent service image" unless service["image"] == origin + page.fetch(:image) && body.include?(%(property="og:image" content="#{service['image']}"))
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
  urls = body.scan(/(?:href|src)="([^"]+)"/).flatten
  body.scan(/srcset="([^"]+)"/).flatten.each do |candidates|
    urls.concat(candidates.split(",").map { |candidate| candidate.split.first })
  end
  urls.uniq.each do |url|
    next unless url.start_with?("/", "#")

    destination, fragment = url.split("#", 2)
    destination = path if destination.empty?
    target = responses[destination] || request.get(destination).then do |response|
      raise "#{path}: broken local link #{url} (#{response.status})" unless response.status == 200
      check_image(response, url) if destination.start_with?("/images/")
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

contact_cta = section(homepage, "kontakt")
raise "Homepage: missing contact form or phone CTA" unless contact_cta.include?('href="/kontakt-os/#kontaktformular"') && contact_cta.include?('href="tel:+4593938735"')

puts "Passed: all #{paths.size} pages, discovery files, canonical URLs, structured data, previews, shared layout, local links, images and anchors."
