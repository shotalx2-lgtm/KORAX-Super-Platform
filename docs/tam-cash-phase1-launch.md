# TAM CASH — Phase 1: Arabic Gaming & Digital Top-ups

## Product decisions approved
- Launch focus: Arabic-speaking countries first; expand internationally after the regional launch is stable.
- Country and currency: detect a suggested country automatically, but always allow the customer to change it manually. Currency and final payable amount must be resolved server-side at checkout.
- TikTok: include TikTok Coins as a planned digital product, subject to official/provider-supported availability and regional restrictions. Add other digital services in later phases.
- Preserve the existing TAM CASH PWA, Supabase project, authentication, support functions, Android wrapper, and Vercel deployment. Do not rebuild the application or replace working infrastructure.

## Phase 1 product catalogue (candidate products)
The following are catalogue candidates, not a claim that live fulfillment is available in every country:
- Free Fire — Diamonds
- PUBG Mobile — UC
- Call of Duty: Mobile — CP
- Mobile Legends: Bang Bang — Diamonds
- EA SPORTS FC Mobile — FC Points
- eFootball — eFootball Coins
- Roblox — Robux / supported gift-card route
- Clash of Clans — Gems
- Clash Royale — Gems / Pass where supported
- Brawl Stars — Gems
- Blood Strike — Gold
- Genshin Impact — Genesis Crystals
- TikTok — Coins (regional eligibility and official top-up rules apply)

Product availability must be scoped by country, currency, region/server, denomination, and supplier. A product must remain hidden or visibly marked “coming soon / provider setup pending” until its exact country + SKU + supplier route has been tested. Never invent prices, stock, discounts, or delivery times.

## Country and currency behaviour
1. Suggest the customer's country from a privacy-conscious country lookup or device locale; never make IP/locale detection the only choice.
2. Provide a visible country selector and remember the customer's explicit selection.
3. Resolve currency using a maintained ISO 3166-1 country / ISO 4217 currency mapping.
4. Store all order amounts as integer minor units with an explicit ISO currency code. Never use floating-point arithmetic for money.
5. Display localized amounts using Intl.NumberFormat, but calculate the payable total and exchange-rate snapshot on the trusted server.
6. Do not silently convert an order after checkout starts. Show the currency, rate/fees where applicable, and final amount before payment.
7. Add a country only after local payment availability, supplier coverage, consumer terms, and support/refund process are reviewed.

## Payment and fulfillment rules
- Payment gateway and digital-goods supplier are separate integrations. Both are required for a completed paid top-up.
- Payment methods are country-specific and must only be shown after merchant approval, technical integration, webhook verification, and end-to-end testing.
- Candidate methods to evaluate by market include cards (Visa/Mastercard), Egypt local methods, Saudi mada/STC Pay, UAE local card wallets, Kuwait KNET, and other locally supported methods. These are evaluation targets, not active partnerships.
- Verify payment status only from signed server-to-server gateway webhooks or trusted API confirmation. Never accept screenshots or client-side success flags.
- Fulfill only after verified payment. Use idempotency keys, provider transaction references, reconciliation, retry-safe status transitions, and refund/dispute handling.
- Never ask for a game password, TikTok password, OTP, or full payment-card credentials. Collect only the player/account identifier and server/region fields required by the authorized supplier.
- Do not enable wallet deposits, transfers, or cash-out in this phase unless separately reviewed and approved.

## Rollout
### Step 1 — Safe catalogue and country foundation
- Add a country/currency registry and explicit customer country selection.
- Model products, country availability, SKU/denomination, supplier status, and payment method availability separately.
- Keep all new products in a non-sale state until verified.
- Add tests for country selection, currency formatting, region restrictions, and hidden/unavailable products.

### Step 2 — First supplier route
- Select the first game and country based on a real supplier contract/API.
- Implement server-side order creation and fulfillment with test credentials.
- Run sandbox and low-value live tests before enabling sale.

### Step 3 — Regional payments
- Integrate one approved gateway route at a time and verify signed webhooks and reconciliation.
- Add markets only after supplier + gateway + customer support/refund coverage are complete.

### Step 4 — TikTok Coins and additional products
- Add TikTok Coins only through an authorized route that supports the customer's country.
- Add further digital services based on demand, licensing, and verified supplier coverage.

## Non-goals for this phase
- No fake/live-looking prices or invented offers.
- No claiming that all Arab countries or payment methods are already supported.
- No direct-to-main changes; develop on `feature/tam-cash-arab-gaming-launch` and review before merging.
- No database migrations applied to production until they are reviewed and tested against the existing schema.
