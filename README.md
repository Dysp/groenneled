# Grønneled

Hjemmesiden for Grønneled Tømrerentreprise ApS, <https://groenneled.dk>: en dansk præsentationsside med seks ydelsessider og en kontaktformular. Den er bygget med Sinatra, ERB og Tailwind CSS og har ingen database.

## Indhold

- [Kom i gang](#kom-i-gang)
- [Kommandoer](#kommandoer)
- [Arkitektur](#arkitektur)
- [Ruter](#ruter)
- [Filindeks](#filindeks)
- [Redigér indhold](#redigér-indhold)
- [Billeder og video](#billeder-og-video)
- [Kontaktformular](#kontaktformular)
- [Miljøvariabler](#miljøvariabler)
- [Test](#test)
- [Før offentliggørelse](#før-offentliggørelse)

## Kom i gang

Kræver Ruby med Bundler samt Node.js 18 eller nyere med npm. Projektet er afprøvet med Ruby 3.3 og Node.js 22.

```sh
bundle install
npm install
npm run build
bundle exec rackup
```

Åbn <http://localhost:9292>. Siden kan køre uden miljøvariabler, men kontaktformularen er så erstattet af telefonnummer og e-mailadresse.

## Kommandoer

| Kommando | Formål |
| --- | --- |
| `bundle exec rackup` | Starter serveren på port 9292 |
| `npm run build` | Bygger skrifttyper, CSS og JavaScript til `public/` |
| `npm run build:css` | Bygger kun CSS |
| `npm run build:js` | Bygger kun JavaScript |
| `npm run build:fonts` | Kopierer skrifttyper og licenser fra `node_modules/` |
| `npm run watch:css` | Genbygger CSS ved ændringer |

De byggede filer i `public/` er med i Git. Kør `npm run build`, og commit resultatet, når du ændrer `assets/`, `tailwind.config.js` eller Tailwind-klasser i views og Ruby-filer. Genstart serveren efter ændringer i Ruby-filer.

## Arkitektur

```mermaid
flowchart LR
  B[Browser] --> A[app.rb]
  A --> P[pages.rb]
  A --> S[search_metadata.rb]
  A --> V[views/]
  A --> C[contact_delivery.rb]
  C --> T[Cloudflare Turnstile]
  C --> M[SMTP]
  C --> L[Slack]
```

Ydelsessiderne oprettes ud fra `SERVICE_PAGES` i `pages.rb` og deler skabelonen `views/service.erb`. CSS og JavaScript får et indholdshash i adressen, så browsere henter nye versioner efter en ændring.

## Ruter

| Adresse | Indhold | Kilde |
| --- | --- | --- |
| `/` | Forside | `views/index.erb` |
| `/terrasse-tilbygning/` | Terrasse og tilbygning | `pages.rb` |
| `/gulv-loft/` | Gulv og loft | `pages.rb` |
| `/kokken/` | Køkken | `pages.rb` |
| `/tag/` | Tag og tagrenovering | `pages.rb` |
| `/total-entrepriser-renoveringer/` | Totalentreprise og renovering | `pages.rb` |
| `/andet/` | Andet tømrerarbejde | `pages.rb` |
| `/om-os/` | Om Grønneled og ofte stillede spørgsmål | `views/about.erb` |
| `/kontakt-os/` | Kontaktside; `POST` sender formularen | `views/contact.erb` |
| `/cookie-politik/` | Cookiepolitik | `views/cookies.erb` |
| `/robots.txt` | Regler for søgerobotter | `app.rb` |
| `/sitemap.xml` | Sitemap med alle sider | `app.rb` |
| `/llms.txt` | Oversigt til AI-assistenter | `app.rb` |

Undersiderne virker med og uden afsluttende skråstreg. `POST` kræver skråstregen.

## Filindeks

### Server

| Fil | Ansvar |
| --- | --- |
| [`config.ru`](config.ru) | Startpunkt for Rack |
| [`app.rb`](app.rb) | Ruter, hjælpefunktioner og formularens HTTP-svar |
| [`pages.rb`](pages.rb) | Tekster og billeder til ydelsessiderne |
| [`search_metadata.rb`](search_metadata.rb) | Firmaoplysninger, sidetitler, delingsbilleder og strukturerede data |
| [`contact_delivery.rb`](contact_delivery.rb) | Validering, spamkontrol, e-mail og Slack |

### Views

| Fil | Ansvar |
| --- | --- |
| [`views/layout.erb`](views/layout.erb) | Fælles HTML, metadata og kontaktikoner |
| [`views/header.erb`](views/header.erb) | Logo og hovedmenu |
| [`views/footer.erb`](views/footer.erb) | Footer med ydelser og kontaktoplysninger |
| [`views/index.erb`](views/index.erb) | Forside med ydelser, kundetyper og proces |
| [`views/about.erb`](views/about.erb) | Om Grønneled og ofte stillede spørgsmål |
| [`views/approach.erb`](views/approach.erb) | Stribe med tre punkter om vores tilgang (forsiden og om os) |
| [`views/service.erb`](views/service.erb) | Fælles skabelon til ydelsessiderne og rækkefølgen af deres sektioner |
| [`views/service_hero.erb`](views/service_hero.erb) | Hero-sektionen på en ydelsesside |
| [`views/service_content.erb`](views/service_content.erb) | Tekstafsnit og sidemenu på en ydelsesside |
| [`views/build_story.erb`](views/build_story.erb) | Rullestyret video, hvor plantegningen bliver til et hus (vises på siden for totalentreprise) |
| [`views/contact.erb`](views/contact.erb) | Kontaktside og formular |
| [`views/contact_cta.erb`](views/contact_cta.erb) | Kontaktopfordring nederst på forsiden (med foto), ydelsessiderne og om os-siden |
| [`views/breadcrumb.erb`](views/breadcrumb.erb) | Brødkrumme på ydelsessiderne |
| [`views/cookies.erb`](views/cookies.erb) | Cookiepolitik |

### Frontend

| Fil | Ansvar |
| --- | --- |
| [`assets/application.css`](assets/application.css) | Kilde til CSS |
| [`assets/application.js`](assets/application.js) | Mobilmenu, billedskifter, detaljepunkter, byggevideo, arbejdsoversigt og animationer |
| [`tailwind.config.js`](tailwind.config.js) | Farver, skrifttyper og filer, der gennemsøges for klasser |
| [`package.json`](package.json) | Byggekommandoer og npm-pakker |
| [`public/`](public) | Byggede filer, skrifttyper, billeder og video |
| [`source_media/`](source_media) | Originale videokilder, som ikke skal kunne hentes fra hjemmesiden |

### Test

| Fil | Ansvar |
| --- | --- |
| [`test/pages_test.rb`](test/pages_test.rb) | Sider, navigation, metadata, billeder og interne links |
| [`test/contact_delivery_test.rb`](test/contact_delivery_test.rb) | Formular, validering, spamkontrol og fejlhåndtering |

## Redigér indhold

| Du vil ændre | Redigér |
| --- | --- |
| En ydelsesside | Siden i `pages.rb` |
| Forsidens tekster, totalentreprise-illustration og ydelseskort | `views/index.erb` |
| Om os-teksten og ofte stillede spørgsmål | `views/about.erb` |
| Detaljepunkter på et hero-billede | `showcaseContent` i `assets/application.js` |
| Teksterne til byggevideoen | `views/build_story.erb`; `data-build-step` er andelen af rulningen (0-1), hvor teksten vises |
| Hovedmenuen | `views/header.erb` |
| Formularens valgmuligheder og længdegrænser | `contact_delivery.rb`; enkelte grænser står også i `views/contact.erb` |
| Telefon, e-mail eller CVR | `search_metadata.rb` samt de views, hvor oplysningen er skrevet direkte; søg efter den gamle værdi |

### Tilføj en ydelsesside

1. Tilføj siden til `SERVICE_PAGES` i `pages.rb`. Nøglen bliver til adressen. Rute, sitemap, `llms.txt`, footer og ydelseslister følger automatisk med.
2. Læg hero-billedet i `public/images/` som både PNG og WebP.
3. Tilføj et kort på forsiden i `views/index.erb`.
4. Opdatér adresser og antal i `test/pages_test.rb`.

Hver side skal have `title`, `description`, `eyebrow`, `heading`, `intro`, `image`, `image_alt` og `sections`. Disse felter er valgfrie:

- `search_title`: en særskilt titel til søgeresultater og deling.
- `showcases`: detaljepunkter på hero-billedet. Hver nøgle skal også findes i `showcaseContent`.
- `hero_video`: en MP4-fil fra `public/videos/`.

## Billeder og video

Ydelsessiderne bruger PNG-stien fra `pages.rb` og finder selv en WebP-fil med samme navn. Begge filer skal derfor findes. Byggekommandoerne konverterer ikke billeder.

Byggevideoen på siden for totalentreprise, `public/videos/fra-tegning-til-hus.mp4`, følger siden, når den besøgende ruller. Når siden i `pages.rb` har `build_story: true`, vises videoen øverst, derefter teksten og til sidst hero-sektionen. Den er klippet fra `source_media/groenneledplaceholder.mp4` (kildematerialet ligger uden for `public/`) og har tætte nøglebilleder, så den kan spoles jævnt. Plantegningen er tegnet oven på videoens første billede. Skiftes videoen, skal både stregerne i `views/build_story.erb` og posterbilledet `public/images/fra-tegning-til-hus.webp` laves om. Besøgende med reduceret bevægelse, databesparelse eller en meget lav skærm får en almindelig video med afspilningsknapper.

En `hero_video` starter kun, når den besøgende vælger afspilning, og hero-billedet bruges som poster. Brug en kort, komprimeret MP4 med H.264, gerne 16:9 i 1080p uden lyd. Brug en video fra det relevante fagområde frem for en generisk pladsholder.

## Kontaktformular

1. Serveren afviser forespørgsler over 16 KB og kontrollerer felter og lokkefelt.
2. Cloudflare Turnstile verificeres på serveren.
3. Beskeden sendes som e-mail via SMTP med STARTTLS. Kundens adresse bruges som Reply-To.
4. Beskeden sendes til Slack.

| Resultat | Status | Den besøgende ser |
| --- | --- | --- |
| Sendt | 303 | Kvittering efter omdirigering |
| Ugyldige felter eller fejlet spamkontrol | 422 | Formularen med de indtastede værdier |
| For stor forespørgsel | 413 | Besked om at forkorte teksten |
| E-mail sendt, men Slack fejlede | 502 | Besked om ikke at sende igen |
| Manglende konfiguration eller fejlet levering | 503 | Henvisning til telefon og e-mail |

Leveringsfejl med status 502 og 503 skrives i serverloggen. Hjemmesiden gemmer ikke beskeden, så en mislykket e-mail kan ikke gendannes.

## Miljøvariabler

Sæt variablerne i serverens miljø. Appen indlæser ikke `.env`-filer.

| Variabel | Påkrævet | Beskrivelse |
| --- | --- | --- |
| `TURNSTILE_SITE_KEY` | Ja | Offentlig Turnstile-nøgle; formularen vises kun, når den er sat |
| `TURNSTILE_SECRET_KEY` | Ja | Hemmelig Turnstile-nøgle |
| `TURNSTILE_HOSTNAME` | Ja | Præcist hostname, f.eks. `groenneled.dk` |
| `SLACK_WEBHOOK_URL` | Ja | Incoming webhook fra `https://hooks.slack.com/services/` |
| `SMTP_HOST` | Ja | SMTP-server |
| `SMTP_PORT` | Nej | Standard er `587` |
| `SMTP_USERNAME` | Ja | SMTP-brugernavn |
| `SMTP_PASSWORD` | Ja | SMTP-adgangskode |
| `SMTP_HELO` | Nej | HELO-navn; standard er `localhost` |
| `CONTACT_FROM_EMAIL` | Ja | Afsenderadresse, som SMTP-kontoen må bruge |
| `CONTACT_TO_EMAIL` | Ja | Modtageradresse |

"Påkrævet" gælder kontaktformularen. Læg aldrig nøgler, webhook eller adgangskoder i Git.

## Test

```sh
bundle exec ruby test/pages_test.rb
bundle exec ruby test/contact_delivery_test.rb
```

GitHub kører de samme test på alle pull requests og kontrollerer, at de byggede filer i `public/` er opdaterede. `master` er beskyttet, så ændringer kommer ind via en pull request, som en person merger på GitHub, når testen er grøn. Arbejdsgangen, herunder oprydning af mergede grene og worktrees, står i [`AGENTS.md`](AGENTS.md).

Testene kontakter ikke Turnstile, SMTP eller Slack. `pages_test.rb` kontrollerer også bestemte tekster og skal opdateres, når de ændres.

## Før offentliggørelse

- Kør `npm run build` og begge test.
- Sæt miljøvariablerne, og send en rigtig besked gennem formularen.
- Konfigurér rate limiting på `/kontakt-os/` i hosting eller Cloudflare.
- Begræns adgangen til Slack-kanalen, da beskederne indeholder personoplysninger.
- Overvåg serverloggen for leveringsfejl.
- Kontrollér tekster, kontaktoplysninger og rettigheder til billeder og video.
