# Premium setup (App Store)

The app sells Syll Premium only through the App Store. The backend is the source of truth: it verifies every signed transaction and listens to App Store Server Notifications V2. Contract: `vocab-backend/docs/FRONTEND_FLOW.md` §16.

## App Store Connect

1. **Agreements:** the Paid Apps agreement, tax and banking must be active, or products never load.
2. **Subscription group** "Syll Premium" with four auto-renewable subscriptions:
   - `syll.premium.yearly` (1 year, level 1), optional free trial as an introductory offer
   - `syll.premium.yearly.welcome` (1 year, level 1, same price as yearly): the limit offer. Its introductory offer is **Pay up front, 1 year** at the first-year price (Vietnam: 299.000 ₫ against 399.000 ₫). It renews at the yearly price. Never listed on the paywall; the backend hands it out for 48 hours once the free words run out (`limitOffer`). Apple only gives promotional offers to current or lapsed subscribers, hence a separate product.
   - `syll.premium.halfyear` (6 months, level 2)
   - `syll.premium.monthly` (1 month, level 3)
3. **Non-consumable** `syll.premium.lifetime`: Premium for life, paid once (Vietnam: 1.490.000 ₫). Not family-shareable.

   The ids must match `PremiumProduct` (iOS), the backend's `APPSTORE_PRODUCT_IDS` and `Syll.storekit`. Prices are set per storefront in App Store Connect; the app shows only what StoreKit returns. Launch prices for Vietnam: monthly 49.000 ₫, six months 249.000 ₫, yearly 399.000 ₫, lifetime 1.490.000 ₫.
4. **App Store Server Notifications** (App Information → App Store Server Notifications), version 2, the same URL for Production and Sandbox:
   `https://<backend host>/v1/appstore/notifications`
   Use "Request a Test Notification" to check that it answers 200.
5. **Review information:** a screenshot of `PaywallView`, and a privacy policy URL. The app's privacy URL is `PrivacyPolicyURL` in `VocabFlow-Info.plist` (https://syll.me/privacy.html); enter the same one here. Terms of Use is https://syll.me/terms.html (`LegalLinks.terms`), which covers subscriptions: set it as the custom EULA in App Store Connect (App Information → License Agreement) or link it in the App Store description.

No App Store Server API key is needed: the backend checks the signatures locally.

## Backend

| Variable | Value |
| --- | --- |
| `FREE_MAX_TOPICS`, `FREE_MAX_NEW_WORDS` | Free plan limits (default 5 and 90). The free plan is always on |
| `REDEEM_ENABLED` | `true` to let learners redeem codes |
| `APPSTORE_BUNDLE_ID` | `com.visiongroup.syll` |
| `APPSTORE_PRODUCT_IDS` | `syll.premium.monthly,syll.premium.halfyear,syll.premium.yearly,syll.premium.yearly.welcome,syll.premium.lifetime` (the default) |
| `APPSTORE_PAYWALL_PRODUCT_IDS` | The plans the paywall lists, in order. Default `syll.premium.yearly,syll.premium.halfyear,syll.premium.monthly,syll.premium.lifetime`; leave one out to hide it |
| `APPSTORE_LIMIT_OFFER_PRODUCT_ID`, `LIMIT_OFFER_HOURS` | The limit offer: `syll.premium.yearly.welcome`, 48 hours. `LIMIT_OFFER_HOURS=0` turns it off |
| `SPEECH_YEARLY_PRODUCT_IDS` | `syll.premium.yearly,syll.premium.yearly.welcome` (lifetime and six months count speech per month) |
| `APPSTORE_ALLOW_XCODE` | Local only: accepts Xcode StoreKit-testing transactions |

Redeem codes (full admins): `POST /admin/redeem-codes {code, durationDays, maxUses?, expiresAt?, note?}`, `GET /admin/redeem-codes`, `POST /admin/redeem-codes/{code}/disable`.

## Local testing

1. Xcode → Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration: `Syll.storekit`.
2. Run the local backend with `APPSTORE_ALLOW_XCODE=true`, and set `VOCABFLOW_API_URL` to `http://127.0.0.1:3000` in the scheme (the app calls the live server by default).
3. Buy in the simulator; `/me` should turn `premium`. The limit offer's first-year price shows only while the Xcode account is eligible for introductory offers (Debug → StoreKit → Manage Transactions → delete them to start over). Debug → StoreKit → Manage Transactions can refund or expire, but Xcode doesn't send server notifications: test renewals, expiry and refunds with Sandbox on a device.

## Sandbox (device)

Create a Sandbox tester in App Store Connect and sign in under Settings → App Store → Sandbox Account. Sandbox renews monthly plans every few minutes, so renewal, expiry and grace-period notifications arrive quickly. Production accepts Sandbox transactions (App Review buys in Sandbox).
