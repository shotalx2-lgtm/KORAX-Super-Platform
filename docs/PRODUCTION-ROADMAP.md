# FLOUSY Egypt — Production Roadmap

## 1. Product scope

Egypt-only, Arabic-first, EGP-first platform for:
- Game credits and gift cards.
- Mobile balance, bundles and bill payment.
- Home internet, landline and Wi-Fi recharge cards.
- Electricity/water/gas prepaid cards and bills.
- Installments, education fees, insurance, TV subscriptions, donations and syndicate payments where contracted.

The catalogue and service onboarding should be based on provider-approved availability, not copied prices or assumed API access.

## 2. Egyptian payment collection

Evaluate merchant integrations with:
- **Paymob** for eligible Egyptian cards and mobile wallets, plus any other methods shown as enabled for the merchant account.
- **FawryPay** for supported Fawry reference-code and bill-payment paths.
- **Meeza** e-commerce or wallet acceptance through a bank/acquirer or authorized service provider.

Do not show a payment method as active until the merchant account, contract, technical onboarding, webhook signature, settlement and refund process have passed tests.

Do not advertise InstaPay as a generic e-commerce checkout unless an approved acquiring/payment provider supplies and authorizes a suitable merchant integration. Do not accept screenshots as payment evidence and do not use a personal wallet number.

## 3. Service-provider integration

Each service needs its own provider record, commercial agreement, technical integration and end-to-end test:
- Game top-ups and gift cards.
- Mobile top-up and bill payment.
- Home broadband/landline and Wi-Fi vouchers.
- Electricity, water and gas bills.
- Prepaid NFC meter-card recharge.
- Installments, education, insurance, TV, donations and syndicates.

Sahl's public service catalogue is a reference for categories and customer flows, not an API or reseller contract. Direct access to its services must be arranged with Sahl/Egypt Pay or another approved aggregator.

## 4. Order and transaction lifecycle

Implement server-side only:
1. Quote the product/service and total amount from the provider.
2. Validate the player/account/meter/service reference.
3. Create an idempotent order and a payment intent.
4. Initiate payment through the contracted payment gateway.
5. Validate the provider webhook or query the provider server-to-server.
6. Fulfill once only; store provider reference and safe response.
7. Reconcile pending/unknown outcomes before retries.
8. Issue a receipt, notify the user and provide a support/refund path.

Customer browsers must never write payment status, balances, supplier execution, refunds or order completion.

## 5. Prepaid meter NFC

A browser screen is not enough. Confirm:
- Meter and card models supported by the utility/provider.
- NFC reader/writer requirements and device compatibility.
- Approved Android SDK and commercial/operational agreement.
- Card protocol, secure key handling, receipt semantics and recovery flow.
- User-safe handling if NFC writes are interrupted.

Do not enable this service until a real compatible device test and provider certification pass.

## 6. Compliance and launch

Before collecting customer money, complete:
- Egyptian company/merchant and tax requirements.
- Provider/acquirer due diligence and contract review.
- Consumer terms, pricing/fees, refund and complaint policy.
- Privacy notice and data-minimization/retention rules.
- Required regulatory/legal review for the particular activity.
- Independent security review, sandbox tests, reconciliation tests and device QA.

Launch a small set of proven services first, then expand by evidence of provider reliability and real customer support capacity.
