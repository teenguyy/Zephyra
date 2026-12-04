# ZEPHYRA — companion website

**Breathe Beyond Limits.** Marketing and download site for ZEPHYRA, a smart wearable
personal air purifier with wireless air-quality monitoring.

This is a standalone website. It does not contain or modify the mobile app.

## Stack

Next.js 16 (App Router) · React 19 · TypeScript · Tailwind CSS 4 · Motion · Lenis ·
Lucide icons · Supabase JS · Space Grotesk + Inter (self-hosted via Fontsource).

## Run locally (VS Code)

Requires Node.js 20.9 or newer. Open the folder in VS Code; it will suggest the recommended extensions.

```bash
npm install
cp .env.example .env.local   # then fill in the values
npm run dev                  # http://localhost:3000
```

Production build: `npm run build && npm start`. Checks: `npx tsc --noEmit` and `npm run lint`.

The site works with **no** env vars. The feedback form then shows "not connected yet",
and the download shows "APK not published yet".

## Environment variables

| Variable | Required | What it is |
|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | for feedback | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | for feedback | Publishable / anon key. **Never the service_role key.** |
| `NEXT_PUBLIC_APK_URL` | for download | Direct public URL of the APK |
| `NEXT_PUBLIC_SITE_URL` | recommended | Deployed site URL (SEO) |
| `NEXT_PUBLIC_APP_API_URL` | optional | App API base URL, for future integration |

`NEXT_PUBLIC_*` values are baked in at build time, so rebuild or redeploy after changing them.

## Supabase setup (later, optional)

The website is frontend-only and runs without any backend. When you're ready:

1. In the Supabase dashboard, open **SQL Editor → New query**. Paste all of `supabase/zephyra-database.sql` and click **Run**.
   It creates:
   - `feedback`: anonymous, insert-only, rate limited.
   - `app_releases` (optional): public can read published rows only.
   - A public `releases` storage bucket for the APK (optional).

   It doesn't touch any existing table, and it's safe to re-run.
2. Put the project URL and publishable/anon key in `.env.local` (or in your host's env settings).
3. Read submissions in **Table Editor → feedback**.

What the SQL enforces for feedback, in the database:

- Anyone can **insert** feedback without logging in. The public can't **select, update or delete** it.
- The public can write only `name, email, category, message, rating`. `id`, `created_at` and `sender_hash` are set by the server.
- Length, email format, category and rating rules are enforced with CHECK constraints (the same limits as the form).
- Rate limiting: max 3 per sender per 10 minutes, no duplicate message from the same sender within 24 hours, and max 200 per hour site-wide.
  The sender is identified by a salted SHA-256 of their IP. Raw IPs are never stored.

The form also adds a honeypot field, a minimum fill time and a 60-second per-browser cooldown.
It shows **"Thank you for helping us make ZEPHYRA better."** only after Supabase confirms the insert.

## Publishing the APK

1. Supabase → **Storage** → create a **public** bucket, e.g. `releases`.
2. Upload the APK, e.g. `zephyra-1.0.0.apk`, then copy its public URL.
3. Set `NEXT_PUBLIC_APK_URL` to that URL.
4. Fill in `src/config/release.ts`: version, date, size, minimum Android version, notes and (optionally) the SHA-256.
   Get the hash with `sha256sum zephyra-1.0.0.apk`.
5. Redeploy.

Any other public HTTPS host works too (e.g. a GitHub Release asset).

## Where to change content

| File | Controls |
|---|---|
| `src/config/site.ts` | Product facts, sensor names, demo values, contact email, data-flow flags |
| `src/config/release.ts` | Version, release date, size, compatibility, release notes, APK URL |
| `src/config/faq.ts` | FAQ questions and answers |
| `src/config/integrations.ts` | Supabase settings, future live-data source, app API URL |
| `public/app/` | App screenshots |

### Verified vs. pending

Facts shown on the site come from the app's Air screen (`public/app/air-screen.jpg`):
the Pod device, the GP2Y1014AU0F dust sensor, the DHT11 sensor, a 30 s read interval, the four tabs (Air, History, Devices, Settings), Read now, and the dust index with its level.
All numbers shown are the app's own **demo data** and are always labelled as such.

Waiting for the app team (set in config when known):

- `verified.wirelessLinkConfirmed`: the Devices tab shows a Bluetooth icon, but the protocol isn't confirmed yet.
- `dataFlow.cloudSyncConfirmed`: set to `true` only if readings are synced to a backend. "How it works" then adds a cloud step.
- `demoReading.gaugeMax`: the gauge scale. Currently 150, estimated from the screenshot.
- Everything in `release.ts`, and whether the app needs internet (see the FAQ).
- `integrations.liveData`: keep disabled until there's a public, read-only source of real readings. The site never fakes live data.

## Deploy

Vercel works out of the box: import the repo, add the env vars, deploy.
Any Node host works with `npm run build && npm start`.

## Project structure

```
src/
  app/            layout (SEO metadata), page (section order, JSON-LD), globals.css (design tokens)
  components/
    sections/     Nav, Hero, About, Summary, Features, HowItWorks, AppPreview,
                  Download, Versions, Faq, Feedback, Footer
    app/          AirScreen (app recreation), DustGauge, PhoneFrame
    ui/           Reveal, SmoothScroll, MagneticButton, Particles, SectionHeading, DemoBadge, Logo
  config/         site, release, faq, integrations, nav
  lib/            supabase client, feedback validation and submit, format
supabase/zephyra-database.sql   database setup for later (feedback, releases, APK bucket)
```
