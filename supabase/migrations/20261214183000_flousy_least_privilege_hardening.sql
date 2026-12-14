-- Close permissive default grants inherited from a Supabase project template.
-- RLS is not a substitute for least-privilege SQL grants.
revoke all privileges on all tables in schema public from public, anon, authenticated;
revoke all privileges on all sequences in schema public from public, anon, authenticated;
revoke all privileges on all functions in schema public from public, anon, authenticated;
revoke all privileges on all tables in schema private from public, anon, authenticated;
revoke all privileges on all sequences in schema private from public, anon, authenticated;

-- Public catalogue/reference data is read-only for visitors and signed-in users.
grant select on public.countries, public.currencies, public.categories, public.products,
  public.product_variants, public.product_prices, public.payment_methods,
  public.entertainment_titles to anon, authenticated;

-- Only admins can mutate catalogue data; RLS policy checks private.is_admin().
grant insert, update, delete on public.countries, public.currencies, public.categories,
  public.products, public.product_variants, public.product_prices, public.payment_methods,
  public.coupons, public.entertainment_titles to authenticated;

grant select on public.coupons to authenticated;

-- Customer-owned records are read-only from the browser.
grant select on public.wallet_balances to authenticated;
grant select on public.profiles, public.orders, public.order_items,
  public.payment_transactions, public.wallet_ledger, public.reward_ledger,
  public.coupon_redemptions, public.support_tickets, public.support_messages,
  public.notifications, public.order_status_events, public.admin_audit_logs,
  public.spend_events, public.monthly_spend_reports, public.fx_rates,
  public.pricing_policies to authenticated;

-- A customer may edit only non-privileged profile fields. Role is never client-editable.
revoke update on public.profiles from authenticated;
revoke update (role) on public.profiles from public, anon, authenticated;
grant update (display_name, avatar_url, country_code, locale, timezone)
  on public.profiles to authenticated;

-- Preferences are owned by the caller and may be changed by that caller only.
grant select, insert, update on public.notification_preferences to authenticated;

-- Inbox content is server-authored; customers may only mark it read/archive it.
grant update (read_at, archived_at) on public.inbox_messages to authenticated;

-- Admin-only control plane: RLS still gates every operation by the trusted role.
grant select, insert, update, delete on public.suppliers, public.supplier_offers,
  public.order_fulfillments, public.pricing_policies to authenticated;

-- Server-side service role retains its explicit access, never exposed to the client.
grant all privileges on all tables in schema public to service_role;
grant all privileges on all sequences in schema public to service_role;
grant usage on schema private to service_role;
grant execute on function private.generate_monthly_spend_reports() to service_role;

-- Guard against accidental future default grants for browser roles.
alter default privileges in schema public revoke all on tables from public, anon, authenticated;
alter default privileges in schema public revoke all on sequences from public, anon, authenticated;
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
