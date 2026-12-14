# KORAX Super Platform

KORAX Super Platform is an independent digital commerce platform project. It is separate from the older KORAX football application and must use its own backend/database.

The repository preserves the uploaded Arabic RTL, AMOLED/limestone-green PWA and adds an initial Android application shell, a Supabase database migration, security foundations, and automated build checks.

## Current project state

This is **not yet a production store**. The existing website interface is still a static PWA. Product names/prices and entertainment entries in the current interface are illustrative. Orders, profile, reminders, and support requests saved by the current interface are local browser data. Payment, game top-up, wallet funding, and real support are not enabled.

See [the implementation status](docs/IMPLEMENTATION-STATUS.md) for a feature-by-feature status.

## Repository layout

- `index.html`, `styles.css`, `app.js`: existing Arabic RTL responsive web interface.
- `manifest.webmanifest`, `sw.js`, `assets/`: PWA shell.
- `android/`: Android WebView shell that packages the current website assets at build time.
- `supabase/migrations/`: independent KORAX schema foundation. This source migration has **not** been applied to a hosted database.
- `docs/PRODUCTION-ROADMAP.md`: phased production plan.
- `docs/IMPLEMENTATION-STATUS.md`: verified current state and remaining blockers.
- `SECURITY.md`: security requirements and secret-handling rules.

## Web checks

Requires Node.js 22 or later:

```bash
node --check app.js
node --check sw.js
node scripts/smoke-test.mjs
```

## Android debug build

Requires JDK 17, Gradle 8.9, and Android SDK Platform 35 / Build Tools 35.0.0:

```bash
gradle -p android assembleDebug --no-daemon
```

GitHub Actions runs the web checks and attempts to build a debug APK. A successful debug build is not a signed Play Store release. The APK is a WebView shell around the existing PWA, not a replacement for the backend work that remains.

## Supabase setup

The SQL migration is designed for a **new, dedicated KORAX project only**. Do not link this repository or run migrations against the legacy football, VPN, or any unrelated Supabase project.

Before applying the migration:
1. Create and initialize a separate KORAX Supabase project in the intended organization.
2. Confirm its project reference is the new KORAX project.
3. Apply the migration and run database security checks.
4. Configure Auth redirect URLs and server-side Edge Function secrets.

The migration creates catalogue, profile, order, payment, supplier routing, support, notification, coupon, reward ledger, and wallet ledger structures. It enables RLS and grants browser access only where explicitly needed. Order/payment/wallet/reward writes remain server-side. Supplier credentials, payment secrets, AI keys, and service-role keys must never be put in this public repository or browser assets.

Note: Supabase projects created after the 2026 Data API exposure change require explicit grants for API access; the migration includes deliberate grants instead of relying on automatic exposure.

## What must happen before real sales

- Connect a dedicated Supabase project and verify Auth, RLS, role separation, and data isolation.
- Implement and test server-side order creation, payment webhooks, reconciliation, refunds, and idempotent supplier fulfillment.
- Obtain merchant contracts and API credentials for each payment method and launch country.
- Obtain lawful reseller/supplier agreements for each digital product/region.
- Replace the scripted assistant with a configured server-side AI provider.
- Connect a genuine entertainment metadata provider and validate artwork/watch-link licensing.
- Complete accessibility, browser, Android-device, security, privacy, terms, and regional compliance testing.

Do not accept customer funds or promise fulfilment from this repository state.
