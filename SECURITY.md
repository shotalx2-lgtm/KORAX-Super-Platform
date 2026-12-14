# Security Notes

This repository is a static PWA starter. It does not contain a production backend, authentication service, payment integration, supplier integration, or financial wallet.

## Never do these things

- Never ask users for game passwords. A game Player ID is sufficient for many legitimate top-up flows, subject to the supplier's documented requirements.
- Never collect, store, or process raw card details in this frontend.
- Never put payment secrets, supplier API keys, database service-role keys, or AI provider keys in `app.js`, HTML, or any public environment variable.
- Never trust a client-side order status, wallet balance, reward points, role, or payment screenshot as proof of payment.
- Never grant admin access because a browser says the user is an admin. Enforce identity and permissions on the server.
- Never advertise a payment method, country, product, or supplier as live until a successful end-to-end test and reconciliation have passed.

## Required before production

1. Add server-side authentication and authorization.
2. Add row-level access control for all user-owned data.
3. Verify payment events server-to-server and make processing idempotent.
4. Keep append-only audit trails for admin, payment, wallet, refund, and supplier actions.
5. Rate-limit sensitive endpoints and add abuse/fraud monitoring.
6. Review applicable payment, consumer protection, tax, privacy, and digital-content obligations in every launch country.
