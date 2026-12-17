# Grønneled

En dansk præsentationsside for Grønneled Tømrerentreprise ApS, bygget med Sinatra og Tailwind CSS.

## Kom i gang

```sh
bundle install
npm install
npm run build
bundle exec rackup
```

Åbn <http://localhost:9292>. Under udvikling kan `npm run watch:css` genbygge CSS ved ændringer. Projektbriefen åbner en e-mailkladde i besøgendes eget mailprogram; hjemmesiden gemmer eller sender ikke oplysninger.

Tekster, kontaktoplysninger og billeder er hentet fra den eksisterende hjemmeside. Kontrollér indhold og billedrettigheder inden offentliggørelse.

## Undersider

De seks ydelsessider findes på `/terrasse-tilbygning/`, `/gulv-loft/`, `/kokken/`, `/tag/`, `/total-entrepriser-renoveringer/` og `/andet/`. Derudover findes `/kontakt-os/` og `/cookie-politik/`. Adresserne virker med og uden afsluttende skråstreg.

Ydelsesteksterne er tilpasset fra den eksisterende hjemmeside og samlet i `pages.rb`. Fælles navigation og footer ligger i `views/header.erb` og `views/footer.erb`. Den tidligere cookie-side var tom; den nye beskriver denne hjemmesides brug af eksterne tjenester.

Hver ydelsesside bruger `image` og `image_alt` i `pages.rb` til sit hero-billede. En side kan valgfrit angive `hero_video` med en projektspecifik MP4 fra `public/videos/`; videoen starter kun, når den besøgende vælger afspilning, og billedet bruges som poster. Undgå at genbruge en generisk pladsholdervideo på tværs af ydelser. MP4 med H.264 anbefales for bred browserunderstøttelse; brug gerne 16:9, 1080p, uden lyd og hold filen kort og komprimeret.

Kør `bundle exec ruby test/pages_test.rb` for at kontrollere sider, navigation, billeder og interne ankerlinks.

## Kontaktformular

Kontaktformularen sender beskeden via SMTP og giver derefter besked i Slack. Opret et Cloudflare Turnstile-widget for domænet, en Slack incoming webhook og en SMTP-konto. Konfigurér følgende miljøvariabler på serveren (ikke i kildekoden):

- `TURNSTILE_SITE_KEY` og `TURNSTILE_SECRET_KEY`: nøglerne til Turnstile.
- `TURNSTILE_HOSTNAME`: det præcise hostname, som Turnstile skal verificere, f.eks. `groenneled.dk`.
- `SLACK_WEBHOOK_URL`: Slack-kanalens HTTPS incoming webhook.
- `SMTP_HOST`, `SMTP_PORT` (valgfri, standard 587), `SMTP_USERNAME`, `SMTP_PASSWORD` og eventuelt `SMTP_HELO`: SMTP med STARTTLS.
- `CONTACT_FROM_EMAIL` og `CONTACT_TO_EMAIL`: godkendt afsenderadresse og modtageradresse. Kundens adresse bruges som Reply-To.

Turnstile verificeres på serveren, og formularen har et lokkefelt og begrænsninger på felternes længde. Konfigurér desuden rate limiting på `/kontakt-os/` i hosting eller Cloudflare for at begrænse automatiske forespørgsler på tværs af serverprocesser. Hold webhook og adgangskoder hemmelige, og beskyt Slack-kanalens adgang, da beskederne indeholder personoplysninger. Hvis Slack fejler efter e-mailen er sendt, vises ingen ny formular, og fejlen logges på serveren. Overvåg loggen for fejlede Slack-beskeder.

Kør `bundle exec ruby test/contact_delivery_test.rb` for at kontrollere validering, spamkontrol og leveringens fejlhåndtering. Foretag også en rigtig test med konfigurerede tjenester før offentliggørelse.
