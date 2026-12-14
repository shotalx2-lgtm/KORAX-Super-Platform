# FLOUSY Egypt

FLOUSY is an Egypt-only digital services platform for Egyptian customers, Egyptian pounds, local payment methods, game top-ups, telecom services, household bills, NFC utility cards and everyday payments. It is independent from the older KORAX football application.

## Live preview

- **Website:** https://flousy-egypt.vercel.app/
- **PWA source:** `egypt/index.html`, `egypt/app.js`, `egypt/styles.css`
- **Supabase project:** `wgsbpgctdxuvyewochjp` (Frankfurt region)
- **Android app id:** `com.flousy.egypt`

The Vercel production deployment reported `READY`. The Android WebView opens the same HTTPS PWA origin so Supabase Auth, network requests and the service worker use a real secure web origin. The Android wrapper is not an offline-native replacement, and NFC is not yet implemented.

The Vercel project is not connected to GitHub auto-deployment; updates require a new deployment until the Git integration is connected.

## Current verified scope

The hosted Supabase catalogue currently contains:
- 5 public service categories.
- 33 visible Egyptian service entries.
- 4 visible Egyptian payment-method entries.
- 0 sale-enabled services and 0 enabled payment methods.

Anonymous database access was checked using the database's `anon` role: the 33 visible service entries can be read. RLS is enabled on all three Egypt catalogue/payment tables. Public users have read-only access; catalogue and payment status changes remain server-side only.

The PWA includes Supabase email/password authentication and calls the existing authenticated support API. Supabase email confirmation and redirect settings still need the public website URL added in **Authentication → URL Configuration**:
`https://flousy-egypt.vercel.app/**`

## Important: not yet a live payment store

The PWA is deployed and the database catalogue is live, but **no customer payment or supplier fulfillment is active**. The service cards explain the services and show their integration state. No checkout is exposed, no fake prices are shown, and no payment is marked successful.

Before real sales:
1. Sign reseller/service-provider agreements for each game, telecom, utility, bill, voucher, and installment service.
2. Obtain the correct provider API credentials and technical specifications.
3. Open and verify the merchant account for Egyptian payments (for example, Paymob, FawryPay, or Meeza acceptance through a bank/acquirer).
4. Build signed payment webhooks, reconciliation, refunds, duplicate protection, and provider fulfillment.
5. Add Android NFC card support only with an approved meter-card SDK/provider integration.
6. Run end-to-end sandbox and live-low-value tests before enabling any service.
7. Publish terms, privacy, refund/cancellation and merchant details; review Egyptian regulatory and data-protection requirements.

Never put service-role, payment, supplier, or AI credentials in the frontend or this public repository. Never mark an order paid from a screenshot or customer-submitted receipt.

## Useful commands

Requires Node.js 22 or later:

```bash
node --check egypt/app.js
node --check egypt/sw.js
node scripts/egypt-smoke-test.mjs
```

Android debug package (requires JDK 17, Gradle 8.9, and Android SDK Platform 35):

```bash
gradle -p android assembleDebug --no-daemon
```

A debug APK is not a Play Store signed release. Android auth, browser/device compatibility, push notifications and NFC still require real-device testing.
