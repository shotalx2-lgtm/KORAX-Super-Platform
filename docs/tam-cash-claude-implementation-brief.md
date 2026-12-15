# TAM CASH — Claude Implementation Brief (Phase 1)

You are modifying an EXISTING application. Work in the existing GitHub repository and preserve all functioning infrastructure. Do not create a new project and do not replace the current application wholesale.

Repository: https://github.com/shotalx2-lgtm/KORAX-Super-Platform
Working branch: feature/tam-cash-arab-gaming-launch
Existing TAM CASH web app: inspect the current repository's `egypt/` application before editing.
Existing backend: Supabase project already configured in the repository. Inspect existing migrations, tables, RLS policies, Edge Functions, authentication, support, and deployment configuration before proposing schema changes.

## Non-negotiable working rules
1. Inspect the full repository tree and current implementation first. Read the actual files; do not assume a framework or architecture.
2. Preserve the existing TAM CASH identity, working UI structure, authentication, Supabase connection, support workflow, PWA/Android wrapper, Vercel deployment, and all working routes.
3. Do not change the visual design system, colors, typography, layout style, or branding. Improve functionality only, unless a change is strictly necessary and is consistent with the existing UI.
4. Do not delete, rename, or rewrite unrelated files. Avoid broad refactors.
5. Work only on `feature/tam-cash-arab-gaming-launch`; never push directly to `main`.
6. Before changing database schema, inspect all existing migrations and production schema. Add forward-only migrations; never edit an already-applied migration. Do not run migrations against production automatically.
7. Never expose service-role keys, gateway secrets, supplier secrets, webhook secrets, or private API credentials in browser code or Git.
8. Do not invent product prices, exchange rates, stock, supplier coverage, gateway activation, successful payments, or delivery confirmations.
9. If a credential, provider approval, merchant contract, or supplier API is missing, implement a safe adapter/configuration boundary and show the feature as unavailable/pending. Do not simulate live success.
10. Do not state the app is 100% live or production-ready until all required integration and security tests have passed with real provider accounts.

## Approved business scope
TAM CASH launches with digital gaming top-ups for Arabic-speaking countries first, then expands internationally. Country and currency should be suggested automatically but always manually selectable. TikTok Coins are in scope as a planned product; other digital services can be added later through the same catalogue model.

## Gaming catalogue candidates
Prepare a maintainable catalogue for:
- Free Fire — Diamonds
- PUBG Mobile — UC
- Call of Duty: Mobile — CP
- Mobile Legends: Bang Bang — Diamonds
- EA SPORTS FC Mobile — FC Points
- eFootball — eFootball Coins
- Roblox — Robux or an authorized gift-card route
- Clash of Clans — Gems
- Clash Royale — Gems / eligible passes
- Brawl Stars — Gems
- Blood Strike — Gold
- Genshin Impact — Genesis Crystals
- TikTok — Coins

These are candidates only. Each product must have explicit country/region/server availability, supported SKU/denominations, provider, fulfillment status, and sale-enabled flag. Keep it hidden or clearly marked “قريبًا / غير متاح حاليًا” until a genuine supplier route for that exact market and SKU is configured and tested. Do not imply every product is available in every country. Never ask for a player's game password, TikTok password, OTP, or payment card details.

## Country and localization
- Implement a country registry using ISO 3166-1 alpha-2 and ISO 4217 currency codes.
- Start with Arab markets, but do not claim a market is supported until supplier fulfillment, payment acceptance, settlement, customer service, refund/dispute handling, and legal/merchant requirements are reviewed.
- Suggest country using a suitable locale/IP-country service only as a default; always provide a visible country selector. Do not require geolocation permission.
- Allow user to change country at any time before checkout. Explain if changing country invalidates a selected SKU or price.
- Format amounts with `Intl.NumberFormat` and locale appropriate to the chosen country/language.
- Store monetary values as integer minor units plus ISO currency code. Never use floating point for financial calculations.
- Calculate final price, FX snapshot, provider fees, and payable amount on the trusted server. Never trust a client-calculated total.
- Freeze the currency and quoted amount for the lifetime of a checkout session. Display all fees and the final payable amount before redirecting to payment.
- Do not silently convert currencies. Record the exact rate/source/timestamp used for each quote/order where conversion is involved.
- Support Arabic RTL and English LTR without breaking the current app.

## Payment requirements: online card checkout
Implement a provider-neutral payment interface for secure hosted checkout or official provider SDK:
- Visa, Mastercard, and local card schemes only when the selected gateway account is approved and supports the customer's market.
- Prefer hosted/tokenized checkout so TAM CASH never handles or stores raw PAN, CVV, or PIN.
- Create payment sessions only server-side after validating user, product, country, SKU, quote, amount, and order.
- Verify payment only from signed server-to-server webhook or trusted gateway status API. Never accept a frontend success redirect or client flag as proof of payment.
- Verify webhook signatures, timestamps, event IDs, amount, currency, merchant/order references, and replay protection.
- Implement idempotency for payment creation, webhook handling, and order fulfillment.
- Handle pending, authorized, captured/paid, failed, cancelled, expired, refunded, partially refunded, and disputed states.
- Reconcile gateway events with orders and retain an auditable event log without storing sensitive card data.
- Never display “paid” until verified by the server.
- Do not store card number, CVV, PIN, or raw payment credentials. Use gateway tokens only where officially supported.
- Add rate limits, CSRF/origin protections where applicable, validation, safe error messages, and audit logging.
- Add a payment methods table/configuration by country, currency, provider, method, enabled state, and activation status. Only expose methods that are genuinely active for that customer and market.

## NFC / Tap to Pay distinction
Do not confuse online Visa/Mastercard checkout with NFC Tap to Pay:
- Online checkout means a customer pays TAM CASH inside the app/site using a card through a gateway.
- NFC Tap to Pay / SoftPOS means a TAM CASH merchant uses a compatible NFC Android device as a contactless POS terminal to collect an in-person payment. It is NOT a way for an ordinary customer to tap their card against their own phone to buy game credits online.
- If SoftPOS is included, build it as a separate optional merchant-acceptance capability, not as a homemade NFC card reader. Integrate only an officially approved SoftPOS SDK/app supplied by an acquirer/payment provider, after merchant onboarding and written activation.
- Never read raw NFC card data, emulate a terminal, collect PIN locally, or implement EMV acceptance yourself.
- Verify device compatibility and provider country coverage; the CBE announced contactless acceptance through SoftPOS on smart devices in Egypt. AFS Egypt publicly announced a licensed SoftPOS service. These facts do not mean TAM CASH has an account or activation. Treat AFS/other SoftPOS options as candidates to contact and verify.
- If no merchant SoftPOS credentials/SDK are supplied, show a disabled “تواصل لتفعيل Tap to Pay” setup entry for admin/merchant only, not a fake working NFC payment button for customers.
- Keep SoftPOS separate from the online checkout and separate from supplier fulfillment.

## Payment provider integration
Inspect current account status and credentials already available in secure deployment configuration. Do not assume an account is approved.
- Evaluate providers that support the legal entity, business type, target countries, settlement currency, cards, refunds, chargebacks, and the required API/webhooks.
- For Egypt, online card gateway candidates include providers such as Paymob and Kashier; verify current merchant eligibility and account approval. Kashier's published card page describes Visa/Mastercard/Meeza and international card acceptance with EGP settlement; that is provider capability, not TAM CASH activation.
- For SoftPOS in Egypt, AFS is a candidate publicly announcing a CBE-licensed solution. Verify onboarding, merchant eligibility, SDK/API, fees, Android device requirements, settlement, and support directly.
- Implement only after the user provides approved merchant credentials through secure deployment secrets. Never ask the user to paste secrets into source code or chat.
- Use sandbox first; production activation requires successful end-to-end tests and explicit approval.

## Supplier and fulfillment integration
A payment gateway collects money; a separate authorized digital-goods supplier fulfills the top-up. Both are required.
- Define a supplier adapter interface with product catalog, SKU lookup, price/availability quote, order submission, status lookup, cancellation/refund where supported.
- Credentials must stay server-side.
- Confirm player/account ID and game server/region before creating a paid order.
- Validate supplier response and prevent fulfillment if payment is not verified.
- Implement idempotent fulfillment, retries with bounded backoff, timeouts, reconciliation, and manual-review states.
- Do not mark an order completed until supplier confirms delivery.
- If supplier is unavailable after payment, show a clear pending/review state and support refund/escalation; never claim successful delivery.
- No supplier API credentials are assumed to exist.

## User experience and application features
Preserve the current interface and make its existing routes work:
1. Home and featured games.
2. Browse/search game catalogue.
3. Game details, region/server selection, package/denomination selection.
4. Player ID/account identifier validation and confirmation.
5. Country selection and localized currency.
6. Order summary with transparent price/fees.
7. Secure checkout methods actually available in the chosen country.
8. Order status and receipt.
9. User account and authentication.
10. Order history.
11. Support tickets and FAQ.
12. Terms, privacy, refund, cancellation, and complaint information.
13. Admin configuration for products, markets, SKUs, supplier status, payment methods, pricing rules, and orders, protected by server-verified admin roles.
14. Basic operational health/status view for gateway webhooks and supplier adapter, without exposing secrets.

Do not add a fake wallet, cash transfers, withdrawals, or stored-value balance in this phase. If any wallet-like UI already exists, inspect it and keep it disabled unless the legal and technical requirements are separately fulfilled.

## Data model and security
Inspect current schema before designing changes. Reuse existing compatible tables. If additions are needed, propose forward-only migrations for entities such as:
- countries/currencies
- products/game catalog
- product_regions or market availability
- product_skus/denominations
- supplier_providers and supplier_product_mappings
- payment_providers and country_payment_methods
- price_quotes with expiry and FX snapshot
- orders and order_items
- payment_attempts and verified webhook events
- fulfillment_attempts
- audit events

Use Supabase RLS with least privilege. Users may read only their own orders and support records. Users must never be able to set their own payment status, total, supplier status, admin role, or fulfillment result. All sensitive actions must occur in trusted Edge Functions/server routes using server-side secrets. Add tests for authorization and cross-user data isolation.

## Testing and delivery
- Add unit tests for country selection, currency mapping/formatting, quote expiry, totals, product market availability, and order state transitions.
- Add integration tests for gateway signature verification, duplicate webhooks, amount/currency mismatch, failed/expired payments, supplier timeout, duplicate fulfillment, and refund states.
- Add security checks for RLS, user privilege escalation, exposed secrets, and client tampering.
- Run existing tests/build/lint and fix regressions.
- Check PWA/service worker and Android wrapper compatibility.
- Provide a concise report: files changed, migrations added, tests run/results, features truly functional, features still blocked by missing accounts/credentials/approvals, and exact manual steps needed.
- Create a pull request from this feature branch to main only after implementation and checks. Do not merge automatically.
- Do not claim 100% production readiness unless real merchant gateway, supplier, webhook, refunds, legal documents, and end-to-end live test have all been verified.

## Definition of done
A feature is done only when implemented, tested, and honestly classified as one of:
- Working in production
- Working in sandbox only
- Implemented but awaiting provider credentials/approval
- Planned/not implemented
Never label a planned or sandbox-only feature as live.
