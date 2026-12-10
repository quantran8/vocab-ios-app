# Landing page

Static page: `landing/index.html` (+ `landing/index-i18n.js`, 11 languages, English fallback). All settings sit in `window.SYLL_LANDING` in the page's `<head>`.

## Launch modes

- `prelaunch: true`: an email waitlist replaces the store buttons (hero and the last section), the nav reads "Join the waitlist", the hero says "Coming soon". `false`: store buttons.
- `?prelaunch=1` / `?prelaunch=0` previews the other mode without changing the config.
- Markup for one mode only carries `data-only="prelaunch"` or `data-only="live"`.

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
| `waitlist_start` | first focus in the email field | `place` (`hero`, `final`) |
| `waitlist_join` | signup accepted | `place` |
| `waitlist_error` | signup refused or failed | `place`, `reason` (`invalid`, `rate`, `network`) |
| `store_click` | a store button | `store`, `place` |
| `language_change` | language picker | `to` |
