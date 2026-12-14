# FLOUSY Egypt — Implementation status

Last checked: 2026-12-14

## Verified

- The Egypt-first Arabic RTL PWA is in `egypt/` with responsive mobile/desktop screens.
- A production Vercel deployment for the new PWA reported `READY`: https://flousy-egypt.vercel.app/
- The PWA uses the dedicated FLOUSY Supabase project `wgsbpgctdxuvyewochjp` and the public publishable key only.
- Supabase migration `20261214240000_flousy_egypt_services_catalog.sql` was applied successfully.
- The hosted database contains 5 visible categories, 33 visible services, and 4 visible payment method entries.
- All 33 service records have `sale_enabled=false`; all 4 payment methods have `is_enabled=false`.
- RLS is enabled on the three Egypt catalogue/payment tables. The `anon` role was tested and can read the 33 visible catalogue rows. The client has no insert/update/delete grants on these tables.
- The PWA client includes Supabase email/password authentication and uses the existing authenticated `support-api` Edge Function for customer tickets.
- Android application ID/namespace is `com.flousy.egypt`; the Android WebView opens the deployed HTTPS PWA origin so Auth and API calls use the website's origin.

## Not yet production-enabled

| Capability | State |
|---|---|
| PWA website | Deployed to Vercel; browser/device QA still required |
| Catalogue | Live read-only Egypt service catalogue (33 entries) |
| Customer Auth | Frontend wired to Supabase Auth; confirm public redirect URL allowlist and test email confirmation |
| Support tickets | Existing authenticated Edge Function is called from the PWA; verify account/email flow and staff UI |
| Game top-ups | No supplier contract or fulfillment credentials |
| Mobile recharge and bills | No telecom aggregator/provider API credentials |
| Home internet / Wi-Fi vouchers | No provider API or code inventory integration |
| Electricity / water / gas | No bill-payment provider integration |
| Prepaid electricity NFC | No approved meter-card SDK or native NFC read/write implementation |
| Payment methods | Catalogue only; no merchant account or enabled payment method |
| Orders / receipts / refund | No real checkout, transaction reconciliation or fulfillment flow |
| Android APK | FLOUSY package configured; CI build and on-device tests pending |
| Automatic deploys | Vercel source-file deployment is live but not linked to GitHub auto-deployment |

## Service coverage currently listed

Games: PUBG Mobile UC, Free Fire Diamonds, Mobile Legends, Roblox, PlayStation, Xbox, Steam, FC Points, Fortnite, Valorant.

Mobile: Vodafone Egypt, Orange Egypt, e& Egypt, WE Mobile, mobile bill payment.

Internet: WE Home Internet, Vodafone Home DSL, Orange Home Internet, e& Home Internet, Wi-Fi/internet recharge cards, WE landline.

Utilities: prepaid electricity NFC, electricity bills, prepaid water card, water bills, gas bills, gas NFC.

Other services: installments, education fees, insurance, TV subscriptions, donations, syndicates.

These are catalogue entries, not statements that the listed providers have approved a commercial integration with FLOUSY.

## Security / launch gates

- No secrets in browser JavaScript.
- Catalogue tables use RLS and public read-only policies.
- Service sale flags remain false until each provider and payment path is contractually and technically activated.
- Payment status must come from a signed provider webhook or server-to-server verification.
- Provider calls must use idempotency keys and a reconciliation process.
- No NFC card transaction can be claimed successful until the Android native/SDK flow and provider acknowledgment are complete.
- Complete Egyptian legal, consumer, data-protection, tax and merchant-account reviews before real customer funds are accepted.

## External work still required

1. Add `https://flousy-egypt.vercel.app/**` to Supabase Auth Redirect URLs and set the appropriate Site URL.
2. Contract game top-up and Egyptian bill-payment aggregators.
3. Open a merchant account with a payment gateway/acquirer for the selected domestic payment methods.
4. Obtain the supplier, utility, and NFC integration specifications/credentials.
5. Implement server-side price quote, order creation, payment initiation, webhook validation, fulfillment, reversals/refunds, and customer receipts.
6. Test with sandbox transactions and real supported Android devices.
7. Deploy future repository changes through an authenticated GitHub↔Vercel integration or explicit redeployment.

A user interface, database row, or debug build is not a production transaction. Do not accept funds or promise service fulfillment until the end-to-end provider tests pass.
