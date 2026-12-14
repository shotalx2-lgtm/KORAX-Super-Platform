# FLOUSY — Product Blueprint & Competitive Feature Plan

> Working brand proposal: **فِلوسي | FLOUSY**. This is a product/UX working name, not a cleared trademark or confirmed domain. Keep the repository/project identity separate until legal, domain, and store-name checks are completed.

## Product promise

One Arabic-first, RTL-first place for everyday payments, digital top-ups, household utilities, transaction records, reminders, and customer support in Egypt first, with country-aware expansion later.

Design direction: premium AMOLED black, restrained lime-green accents, high contrast, accessible typography, clear fees, and calm motion. No fake success states, fake balances, fake provider logos, or payment buttons that imply an integration is live when it is not.

## Competitive research (official/public product pages checked 2026-12-14)

### myFawry / Fawry
Official pages describe 300+ payment services, telecom and internet, utilities, insurance, syndicates, education, donations, tickets, real-estate dues, financial installments, clubs, traffic services, recurring payments, multiple bank cards, offers, and gift cards.
- https://www.fawry.com/ar/consumer-2/myfawry-app/
- https://www.fawry.com/fawry-for-consumer/digital-payments/

### Sahl
Its service catalogue describes prepaid electricity card recharge via NFC, electricity bill payment across Egyptian distribution companies, water, gas, prepaid utility cards, home internet renewals/bundles, landline, mobile top-ups, and installment payments.
- https://sahlpay.app/Services

### InstaPay
The official Google Play listing describes bank/Meeza onboarding, instant transfers, bill payment, balance inquiry, and a mini-statement of recent transactions. It is a regulated instant-payment network product; this does not mean FLOUSY can directly initiate InstaPay payments without an approved commercial arrangement.
- https://play.google.com/store/apps/details?id=com.egyptianbanks.instapay

### WE Pay
The official service page describes wallet transfers, bill payments, telecom services, utility payments, QR purchases, and a catalogue of supported billers.
- https://www.te.eg/en/personal/we-pay

### Prepaid electricity/NFC context
The Egyptian Electricity Holding Company 2025 report names Sahl, El Kahraba Khalis, and myFawry among mobile apps used for prepaid meter charging through NFC. Compatibility depends on handset NFC, meter/card type, and the service provider's coverage.
- https://www.eehc.gov.eg/CMSEehc/media/yfufjn4w/report2025ar.pdf#page=64

## Product improvements to build into FLOUSY

### 1. Home and service discovery
- Personalized home shortcuts, search across providers/services, recently used services, favorites, and saved biller profiles.
- Service categories: mobile, home internet, landline, electricity, water, gas, installments, education, donations, insurance, transport/tickets, subscriptions, gift cards, gaming and digital products.
- Provider availability must be country-, account-, and integration-aware. Display "قريباً" or "غير متاح حالياً" when not connected.

### 2. Transaction center (first-class feature)
- Unified, searchable timeline for payments, top-ups, refunds, failed attempts, pending orders, reward events, and support-linked transactions.
- Filters: date range, service/provider, status, payment method, amount, and reference number.
- Every transaction has a stable reference, timestamp, amount/currency, fee breakdown, provider, masked destination, status timeline, and support link.
- Receipt detail with print/share and PDF export; receipts must be generated from verified server records.
- "Repeat" starts a new draft prefilled with safe fields; user rechecks destination, amount, fees, and confirms. Never silently repeat a payment.
- Refund and reversal tracking, partial refunds where supported, and clear pending/reconciliation explanations.
- CSV export for personal records, subject to privacy and safe access controls.

### 3. Inbox and messages
- In-app notification inbox with unread/read, archive, categories, priority, and search.
- Transactional messages: payment result, order fulfilment, refund, bill reminder, security alert, support reply, reward expiry, and service outage.
- Push notifications are optional and user-configurable; critical security notices cannot be silently disabled where required.
- Message detail links to the exact transaction/ticket. Avoid exposing full phone, card, account, or meter identifiers in notification previews.
- Delivery/read state and retry handling; no false "delivered" claim without provider confirmation.

### 4. Bills and household utilities
- Mobile recharge and bills for supported operators.
- Home internet: WE, Vodafone, Orange, and e&; query bill, renew plan, add bundle only where a contracted biller API supports it.
- Electricity bills and prepaid meter NFC recharge; show compatibility check before payment.
- Water and gas bills/cards where supported.
- Landline bills and due-date reminders.
- Save multiple household service profiles with labels (e.g. Home, Parents), masked identifiers, and explicit consent.

### 5. Payment methods and settlement
- Provider adapter architecture so multiple licensed payment aggregators can be added without coupling checkout to one vendor.
- Evaluate Fawry, Paymob, Aman, Masary, Bee, Khadamaty, Momkn, Damen, Sahl and card/wallet channels individually for commercial API access, contract, coverage, fees, settlement and refunds.
- Show only payment methods enabled for the current country and merchant account.
- Do not describe InstaPay as a direct checkout option unless an approved acquiring/collection partner explicitly supports it.
- Signed webhooks/server-to-server verification, idempotency keys, reconciliation, refund handling, and audit trail are mandatory.

### 6. Customer care and trust
- Ticketing with categories, priority, attachments, transaction linking, status timeline, human escalation, and searchable conversation history.
- Help center, service-status notices, FAQ, and clear refund/complaint policies.
- Report an incorrect charge, missing top-up, wrong destination, or suspicious activity.
- Support agents see only the minimum data needed and every privileged action is audited.

### 7. Rewards and personal finance utilities
- Coupons, points, tier progress, expiry reminders, referral rewards with anti-abuse rules, and transparent terms.
- Upcoming bills calendar and recurring-payment reminders; auto-pay only after explicit mandate and provider support.
- Spending summaries by category and month, downloadable statements, and budget alerts. These are informational, not a bank account.
- Family profiles with separate permissions; no shared credential or unrestricted access to another adult's financial data.

### 8. Security and privacy baseline
- Server-side order/payment/refund/wallet/reward state transitions only.
- Append-only ledger with balanced entries, immutable audit events, idempotent processing, and reconciliation.
- Row-level security and automated tests for cross-user isolation and role separation.
- Strong authentication, optional MFA/passkeys where supported, session/device management, login alerts, rate limits, and abuse detection.
- Encrypt sensitive provider identifiers at rest; mask them in UI/logs; define retention and deletion policies.
- Never store raw card data; use payment provider hosted/tokenized checkout and comply with applicable PCI requirements.
- Secrets remain in server-side secret storage, never in browser bundles or public repository.
- Backups, restore drills, incident response, dependency scanning, and independent penetration testing before production.

## Delivery phases

1. **Brand and UX foundation:** rename visible product branding to FLOUSY after owner approval; unify navigation, design tokens, home, service catalogue, transaction center, inbox, and support screens.
2. **Dedicated backend:** create a separate Supabase project; apply reviewed migrations; configure Auth, RLS, server functions, audit, backups, and security tests.
3. **Sandbox integrations:** integrate one payment aggregator and one low-risk service; test webhooks, duplicate requests, pending states, refunds, and reconciliation.
4. **Egypt household services:** internet bills, electricity NFC/bills, water/gas/landline, only with approved biller access and verified device compatibility.
5. **Expansion:** add more providers and payment institutions based on actual contracts, coverage, unit economics, and support readiness.
6. **Release readiness:** Android signing, production domain, privacy/terms/refund policies, monitoring, accessibility, device QA, independent security review, controlled pilot.

## Explicit non-goals until licensed/contracted

- No customer wallet balance that can be spent or withdrawn until legal classification, safeguarding, KYC/AML, and licensed partner requirements are settled.
- No claim that every Egyptian provider or meter works until tested against the actual provider catalogue and supported device/card combinations.
- No live payment or supplier fulfilment using demo data, screenshots, manual text, or client-side status.
- No unlicensed streaming or redistribution of copyrighted entertainment content.

## Definition of done for each service

A service is "Live" only after: a valid commercial agreement and credentials exist; provider catalogue/price/fees are current; sandbox and production test cases pass; payment and fulfilment callbacks are verified; retries are idempotent; refunds and reconciliation are documented; support staff have runbooks; monitoring and alerts are active. Otherwise label it "Planned", "Waiting for provider", or "Unavailable".
