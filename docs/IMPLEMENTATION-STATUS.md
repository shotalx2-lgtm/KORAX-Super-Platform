# KORAX Super Platform — implementation status

Last checked: 2026-12-14

## Verified in the repository

- The uploaded ZIP was extracted to the repository root by a GitHub Actions run that completed successfully.
- The original ZIP is retained at `KORAX-Super-Digital-Platform.zip`.
- The existing Arabic RTL website/PWA source is retained: `index.html`, `styles.css`, `app.js`, `sw.js`, `manifest.webmanifest`, and `assets/korax-mark.svg`.
- The current website is a static frontend. Catalogue data, prices, profile, cart, test orders, reminders, and support tickets are local/demo data stored in the browser.
- Checkout explicitly says that payment and fulfillment are disabled. No customer money should be accepted through this build.
- The assistant is a local keyword guide, not a connected AI model.
- The admin page is a local preview and has no authentication or server authorization.
- A Supabase schema foundation is being added under `supabase/migrations`. It has not been applied to any hosted database.

## Not yet live

| Capability | Current state |
|---|---|
| Website/PWA | Static frontend present; deployment and browser-level QA still required |
| Android | Initial native WebView shell is being added; release APK/signing and device QA remain |
| Backend/database | Migration source only; no KORAX-specific hosted Supabase project is connected |
| Auth and roles | Not connected; browser profile is local only |
| Orders and order tracking | Local test records only |
| Wallet and rewards | No real balances; database design uses append-only ledgers |
| Payments | No merchant account/API/webhook integration |
| Game top-ups / gift cards | No live supplier integration or fulfillment |
| Admin | Unprotected preview only until backend auth/RLS/admin flows are deployed |
| Support | Local ticket capture only |
| AI assistant | Local scripted help only; no AI provider configured |
| Film/series data | Static text catalogue and legal search-out links; no licensed metadata feed |

## Security rules for production

- Never put service-role, payment, supplier, or AI secrets in browser code or the public GitHub repository.
- Customers must not be able to write order/payment states, wallet balances, rewards, supplier execution, or admin roles from the browser.
- Payment state must be verified from a provider webhook or server-to-server status request.
- Supplier calls must be idempotent and reconciled; ambiguous supplier responses must not trigger blind duplicate fulfillment.
- Activate each country/product/payment method only after contractual, regional, and end-to-end verification.
- No old Supabase project is used by this schema source.

## External setup still required

1. Choose the Supabase organization for a new, separate KORAX project and review the quoted cost.
2. Create and initialize the new project; only then apply and test the migration there.
3. Configure authentication providers and redirect URLs.
4. Add merchant accounts and credentials for payment collection after legal/provider verification.
5. Contract approved suppliers for each product, region, and fulfillment method.
6. Provide an approved AI provider key if a real AI assistant is required.
7. Set a production domain, terms, privacy, returns, and country-specific business/compliance information.

This status file is deliberately conservative: a file or UI control is not considered a working production feature until the backend integration and relevant tests have passed.
