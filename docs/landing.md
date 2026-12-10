# Landing page

Static page: `landing/index.html` (+ `landing/index-i18n.js`, 11 languages, English fallback). All settings sit in `window.SYLL_LANDING` in the page's `<head>`.

## Launch modes

- `prelaunch: true`: an email waitlist replaces the store buttons (hero, the blue band after "Forget less", and the last section), the nav reads "Join the waitlist", the hero says "Coming soon". `false`: store buttons.
- `?prelaunch=1` / `?prelaunch=0` previews the other mode without changing the config.
- Markup for one mode only carries `data-only="prelaunch"` or `data-only="live"`.

## Content that must match the app

- **Hero demo** (`heroDemo` in the page script): Match → Spell → Listen → the end of a lesson, at the app's 390×844 pt. Only exercises the backend's practice-resolver plans for lessons belong here (select, typing, flyReorder, match, recording); Fill in (cloze) and Fix (surgery) are not lesson exercises. Questions are the resolver's locale strings (`modules/practice-resolver/locale`), buttons and results the app's `Localizable.xcstrings`; meanings per language are `DEMO` in `index-i18n.js`. Syllie plays `CelebrateV2`, variant `fireworks`, from `assets/syllie.riv` (a copy of the app's file); the copy comes in when he lands (3 s).
- **Collections**: names and topics are `CATALOG` in `index-i18n.js`, copied from the backend's translated catalogs (`content/build/<slug>/translations/*.catalog.json`); "+N" is the collection's topic count (`content-pipeline/collections`). IELTS and TOEIC are not in the pipeline yet: their topics are the seed's until they are.
- "10+ kinds of practice" counts the resolver's question variants (11).

## Waitlist

- Posts to `waitlistUrl` = backend `POST /v1/public/waitlist` (contract: backend `docs/FRONTEND_FLOW.md` §21). The landing's origin must be in the backend's `CORS_ORIGINS`.
- Sends the email, the page language, the phone (optional iPhone/Android chips), first-touch UTM tags and the referring host. A hidden honeypot field catches bots.
- The server answers the same for a new and a known email. The page remembers a signup in `localStorage` (`syll-waitlist`) and shows the confirmation, with "Use another email".
- Signups are in the `waitlist_signups` table; there is no admin screen yet, export with SQL.

## UTM and attribution

- First touch: the first visit's `utm_source/medium/campaign/term/content` and external referrer host are kept 30 days (`localStorage` `syll-attr`); a later visit with other tags does not replace them.
- Live mode passes them to the stores: Google Play as the install `referrer`, the App Store as `ct` (campaign) when `stores.appleProviderToken` is set.
- Tag links as `?utm_source=facebook&utm_medium=paid_social&utm_campaign=prelaunch_vn`; keep values lowercase with `_`.

## Analytics (Plausible)

- `analytics.enabled` turns it on; `analytics.domain` is the site's name in Plausible (empty = the page's host). Cookieless, so no consent banner. Localhost is not counted.
- Page views, sources and UTM come from Plausible itself. To see the events below, add each name as a **custom event goal** in the Plausible site settings, and the props (`place`, `reason`, `store`, `to`, `lang`, `mode`) as **custom properties**. Events, each with `lang` and `mode`:

| Event | When | Props |
|---|---|---|
| `cta_click` | nav button | `place` |
| `waitlist_start` | first focus in the email field | `place` (`hero`, `mid`, `final`) |
| `waitlist_join` | signup accepted | `place` |
| `waitlist_error` | signup refused or failed | `place`, `reason` (`invalid`, `rate`, `network`) |
| `store_click` | a store button | `store`, `place` (`hero`, `mid`, `final`) |
| `language_change` | language picker | `to` |
