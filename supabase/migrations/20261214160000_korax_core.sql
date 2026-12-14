-- KORAX Super Platform — isolated commerce foundation.
-- Secrets must live in Supabase Edge Function secrets / an approved secret store.
-- This migration deliberately does not make orders, payments, balances, supplier
-- configuration, or support writes available to browser clients.

create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated, service_role;

create type public.account_role as enum ('customer', 'support', 'admin');
create type public.product_kind as enum ('game_topup', 'gift_card', 'subscription', 'social_service', 'digital_service');
create type public.order_status as enum (
  'created', 'pending_payment', 'paid', 'fulfilling', 'completed',
  'failed', 'cancelled', 'refunded', 'disputed'
);
create type public.payment_status as enum (
  'created', 'pending', 'authorized', 'captured', 'failed', 'refunded', 'disputed'
);
create type public.fulfillment_status as enum (
  'queued', 'processing', 'succeeded', 'failed', 'unknown', 'cancelled'
);
create type public.ledger_entry_kind as enum ('deposit', 'purchase', 'refund', 'adjustment', 'reward', 'redemption', 'reversal');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_url text,
  country_code char(2),
  locale text not null default 'ar',
  role public.account_role not null default 'customer',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_locale_check check (locale in ('ar', 'en'))
);

-- Role is intentionally absent from this function's user-controlled metadata mapping.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, avatar_url)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
             nullif(split_part(coalesce(new.email, ''), '@', 1), '')),
    nullif(new.raw_user_meta_data ->> 'avatar_url', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke all on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- This helper is kept outside the exposed public schema. It only answers for the
-- caller's own JWT identity; a client cannot ask whether another user is an admin.
create or replace function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'admin'::public.account_role
  );
$$;
revoke all on function private.is_admin() from public, anon;
grant execute on function private.is_admin() to authenticated;

create table public.countries (
  code char(2) primary key,
  name_ar text not null,
  name_en text not null,
  currency_code char(3) not null,
  is_active boolean not null default true
);

create table public.currencies (
  code char(3) primary key,
  name text not null,
  symbol text not null,
  decimal_places smallint not null default 2 check (decimal_places between 0 and 4),
  is_active boolean not null default true
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name_ar text not null,
  name_en text not null,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid references public.categories(id) on delete set null,
  slug text not null unique,
  name_ar text not null,
  name_en text not null,
  description_ar text,
  description_en text,
  kind public.product_kind not null,
  image_url text,
  is_active boolean not null default false,
  requires_player_id boolean not null default false,
  player_fields jsonb not null default '[]'::jsonb,
  terms_ar text,
  terms_en text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint products_player_fields_array check (jsonb_typeof(player_fields) = 'array')
);

create table public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete restrict,
  sku text not null unique,
  name_ar text not null,
  name_en text not null,
  region_code char(2) references public.countries(code),
  currency_code char(3) not null references public.currencies(code),
  face_value numeric(14,2),
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  constraint variant_face_value_nonnegative check (face_value is null or face_value >= 0)
);

create table public.product_prices (
  id uuid primary key default gen_random_uuid(),
  variant_id uuid not null references public.product_variants(id) on delete cascade,
  country_code char(2) not null references public.countries(code),
  currency_code char(3) not null references public.currencies(code),
  amount numeric(14,2) not null check (amount >= 0),
  compare_at_amount numeric(14,2) check (compare_at_amount is null or compare_at_amount >= amount),
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  constraint product_prices_window check (ends_at is null or ends_at > starts_at)
);
create index product_prices_lookup_idx on public.product_prices (variant_id, country_code, currency_code, is_active, starts_at desc);

create table public.payment_methods (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  display_name text not null,
  supported_countries char(2)[] not null default '{}',
  supported_currencies char(3)[] not null default '{}',
  is_active boolean not null default false,
  requires_external_contract boolean not null default true,
  created_at timestamptz not null default now()
);

-- Supplier metadata is non-secret. Actual credentials belong in Edge Function secrets.
create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  display_name text not null,
  status text not null default 'disabled' check (status in ('disabled','testing','active','degraded')),
  base_url text,
  credential_secret_name text,
  supported_countries char(2)[] not null default '{}',
  last_health_check_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.supplier_offers (
  id uuid primary key default gen_random_uuid(),
  supplier_id uuid not null references public.suppliers(id) on delete restrict,
  variant_id uuid not null references public.product_variants(id) on delete restrict,
  supplier_product_code text not null,
  currency_code char(3) not null references public.currencies(code),
  supplier_cost numeric(14,2) not null check (supplier_cost >= 0),
  priority integer not null default 100,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  unique (supplier_id, supplier_product_code),
  unique (supplier_id, variant_id)
);

create table public.coupons (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  description text,
  discount_kind text not null check (discount_kind in ('fixed','percent')),
  discount_value numeric(14,2) not null check (discount_value > 0),
  currency_code char(3) references public.currencies(code),
  max_redemptions integer check (max_redemptions is null or max_redemptions > 0),
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  is_active boolean not null default false,
  constraint coupon_percent_limit check (discount_kind <> 'percent' or discount_value <= 100),
  constraint coupon_window check (ends_at is null or ends_at > starts_at)
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  user_id uuid not null references public.profiles(id) on delete restrict,
  idempotency_key text not null,
  status public.order_status not null default 'created',
  country_code char(2) not null references public.countries(code),
  currency_code char(3) not null references public.currencies(code),
  subtotal numeric(14,2) not null check (subtotal >= 0),
  discount_total numeric(14,2) not null default 0 check (discount_total >= 0),
  tax_total numeric(14,2) not null default 0 check (tax_total >= 0),
  fee_total numeric(14,2) not null default 0 check (fee_total >= 0),
  total numeric(14,2) not null check (total >= 0),
  coupon_id uuid references public.coupons(id) on delete set null,
  customer_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);
create index orders_user_created_idx on public.orders (user_id, created_at desc);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  variant_id uuid references public.product_variants(id) on delete set null,
  product_slug_snapshot text not null,
  product_name_snapshot text not null,
  variant_name_snapshot text not null,
  quantity integer not null check (quantity between 1 and 100),
  unit_price numeric(14,2) not null check (unit_price >= 0),
  line_total numeric(14,2) not null check (line_total >= 0),
  player_reference text,
  region_code char(2),
  created_at timestamptz not null default now()
);
create index order_items_order_idx on public.order_items (order_id);

create table public.payment_transactions (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete restrict,
  provider_code text not null,
  payment_method_code text not null,
  provider_transaction_id text,
  idempotency_key text not null unique,
  status public.payment_status not null default 'created',
  amount numeric(14,2) not null check (amount >= 0),
  currency_code char(3) not null references public.currencies(code),
  provider_payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index payment_provider_transaction_unique
  on public.payment_transactions (provider_code, provider_transaction_id)
  where provider_transaction_id is not null;
create index payment_transactions_user_idx on public.payment_transactions (user_id, created_at desc);

create table public.order_fulfillments (
  id uuid primary key default gen_random_uuid(),
  order_item_id uuid not null references public.order_items(id) on delete restrict,
  supplier_id uuid not null references public.suppliers(id) on delete restrict,
  idempotency_key text not null unique,
  supplier_order_id text,
  status public.fulfillment_status not null default 'queued',
  attempt_count integer not null default 0 check (attempt_count >= 0),
  safe_response jsonb not null default '{}'::jsonb,
  last_error_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index supplier_order_unique
  on public.order_fulfillments (supplier_id, supplier_order_id)
  where supplier_order_id is not null;

create table public.wallet_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  currency_code char(3) not null references public.currencies(code),
  entry_kind public.ledger_entry_kind not null,
  amount_delta numeric(14,2) not null check (amount_delta <> 0),
  reference_type text not null,
  reference_id uuid,
  idempotency_key text not null unique,
  description text,
  created_at timestamptz not null default now()
);
create index wallet_ledger_user_idx on public.wallet_ledger (user_id, currency_code, created_at desc);

create table public.reward_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  points_delta integer not null check (points_delta <> 0),
  reference_type text not null,
  reference_id uuid,
  idempotency_key text not null unique,
  description text,
  created_at timestamptz not null default now()
);
create index reward_ledger_user_idx on public.reward_ledger (user_id, created_at desc);

create table public.coupon_redemptions (
  id uuid primary key default gen_random_uuid(),
  coupon_id uuid not null references public.coupons(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete restrict,
  order_id uuid not null references public.orders(id) on delete restrict,
  redeemed_at timestamptz not null default now(),
  unique (coupon_id, user_id, order_id)
);

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  ticket_number text not null unique,
  user_id uuid not null references public.profiles(id) on delete restrict,
  subject text not null check (length(trim(subject)) between 3 and 120),
  category text not null,
  status text not null default 'open' check (status in ('open','in_progress','waiting_customer','resolved','closed')),
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  assigned_admin_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index support_tickets_user_idx on public.support_tickets (user_id, created_at desc);

create table public.support_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets(id) on delete restrict,
  author_id uuid references public.profiles(id) on delete set null,
  is_staff_reply boolean not null default false,
  body text not null check (length(trim(body)) between 1 and 5000),
  created_at timestamptz not null default now()
);
create index support_messages_ticket_idx on public.support_messages (ticket_id, created_at);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  title text not null,
  body text not null,
  kind text not null default 'general',
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

create table public.order_status_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  old_status public.order_status,
  new_status public.order_status not null,
  actor_id uuid references public.profiles(id) on delete set null,
  source text not null,
  reason_code text,
  created_at timestamptz not null default now()
);
create index order_status_events_order_idx on public.order_status_events (order_id, created_at);

create table public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  target_type text not null,
  target_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index admin_audit_logs_created_idx on public.admin_audit_logs (created_at desc);

create table public.entertainment_titles (
  id uuid primary key default gen_random_uuid(),
  external_source text not null,
  external_id text not null,
  title text not null,
  original_title text,
  description text,
  poster_url text,
  media_type text not null check (media_type in ('movie','series','anime')),
  release_year smallint check (release_year between 1888 and 2200),
  genres text[] not null default '{}',
  rating numeric(3,1) check (rating between 0 and 10),
  official_watch_links jsonb not null default '[]'::jsonb,
  is_active boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (external_source, external_id),
  constraint watch_links_array check (jsonb_typeof(official_watch_links) = 'array')
);

-- Only a caller's own rows can be read by the customer-facing app.
alter table public.profiles enable row level security;
alter table public.countries enable row level security;
alter table public.currencies enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_variants enable row level security;
alter table public.product_prices enable row level security;
alter table public.payment_methods enable row level security;
alter table public.suppliers enable row level security;
alter table public.supplier_offers enable row level security;
alter table public.coupons enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payment_transactions enable row level security;
alter table public.order_fulfillments enable row level security;
alter table public.wallet_ledger enable row level security;
alter table public.reward_ledger enable row level security;
alter table public.coupon_redemptions enable row level security;
alter table public.support_tickets enable row level security;
alter table public.support_messages enable row level security;
alter table public.notifications enable row level security;
alter table public.order_status_events enable row level security;
alter table public.admin_audit_logs enable row level security;
alter table public.entertainment_titles enable row level security;

create policy "profiles_read_own_or_admin" on public.profiles
for select to authenticated
using ((select auth.uid()) = id or (select private.is_admin()));
create policy "profiles_update_own" on public.profiles
for update to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

create policy "countries_active_read" on public.countries for select to anon, authenticated using (is_active);
create policy "currencies_active_read" on public.currencies for select to anon, authenticated using (is_active);
create policy "categories_active_read" on public.categories for select to anon, authenticated using (is_active);
create policy "products_active_read" on public.products for select to anon, authenticated using (is_active);
create policy "variants_active_read" on public.product_variants
for select to anon, authenticated using (is_active and exists (
  select 1 from public.products p where p.id = product_id and p.is_active
));
create policy "prices_active_read" on public.product_prices
for select to anon, authenticated using (
  is_active and starts_at <= now() and (ends_at is null or ends_at > now())
);
create policy "payment_methods_active_read" on public.payment_methods
for select to anon, authenticated using (is_active);
create policy "coupons_active_read" on public.coupons
for select to authenticated using (is_active and starts_at <= now() and (ends_at is null or ends_at > now()));
create policy "entertainment_active_read" on public.entertainment_titles
for select to anon, authenticated using (is_active);

-- Catalog changes are allowed only to an authenticated account whose role
-- was granted by a trusted server/database administrator.
create policy "countries_admin_manage" on public.countries
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "currencies_admin_manage" on public.currencies
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "categories_admin_manage" on public.categories
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "products_admin_manage" on public.products
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "variants_admin_manage" on public.product_variants
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "prices_admin_manage" on public.product_prices
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "payment_methods_admin_manage" on public.payment_methods
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "coupons_admin_manage" on public.coupons
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "entertainment_admin_manage" on public.entertainment_titles
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "suppliers_admin_only" on public.suppliers
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "supplier_offers_admin_only" on public.supplier_offers
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "orders_read_own_or_admin" on public.orders
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "order_items_read_owner_or_admin" on public.order_items
for select to authenticated using (
  exists (select 1 from public.orders o where o.id = order_id
          and (o.user_id = (select auth.uid()) or (select private.is_admin())))
);
create policy "payments_read_own_or_admin" on public.payment_transactions
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "fulfillment_admin_only" on public.order_fulfillments
for all to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "wallet_ledger_read_own_or_admin" on public.wallet_ledger
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "reward_ledger_read_own_or_admin" on public.reward_ledger
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "redemptions_read_own_or_admin" on public.coupon_redemptions
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));

create policy "support_tickets_read_owner_or_admin" on public.support_tickets
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "support_messages_read_owner_or_admin" on public.support_messages
for select to authenticated using (
  exists (select 1 from public.support_tickets t where t.id = ticket_id
          and (t.user_id = (select auth.uid()) or (select private.is_admin())))
);
create policy "notifications_read_own_or_admin" on public.notifications
for select to authenticated using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "order_events_read_owner_or_admin" on public.order_status_events
for select to authenticated using (
  exists (select 1 from public.orders o where o.id = order_id
          and (o.user_id = (select auth.uid()) or (select private.is_admin())))
);
create policy "audit_logs_admin_read" on public.admin_audit_logs
for select to authenticated using ((select private.is_admin()));

-- Explicit grants are required for Data API exposure on newly created Supabase projects.
-- Public data is read-only. Sensitive writes are server-side only.
grant select on public.countries, public.currencies, public.categories, public.products,
  public.product_variants, public.product_prices, public.payment_methods,
  public.entertainment_titles to anon, authenticated;
grant select on public.coupons to authenticated;
grant insert, update, delete on public.countries, public.currencies, public.categories,
  public.products, public.product_variants, public.product_prices, public.payment_methods,
  public.coupons, public.entertainment_titles to authenticated;

grant select on public.profiles, public.orders, public.order_items,
  public.payment_transactions, public.wallet_ledger, public.reward_ledger,
  public.coupon_redemptions, public.support_tickets, public.support_messages,
  public.notifications, public.order_status_events to authenticated;
grant update (display_name, avatar_url, country_code, locale)
  on public.profiles to authenticated;

grant select, insert, update, delete on public.suppliers, public.supplier_offers,
  public.order_fulfillments to authenticated;
grant select on public.admin_audit_logs to authenticated;

-- Deliberately no customer INSERT/UPDATE/DELETE grants on orders, payments,
-- wallet/reward ledgers, coupon redemptions, ticket messages, or notifications.
-- Edge Functions using server credentials validate the user and business rules.

grant all privileges on all tables in schema public to service_role;
grant all privileges on all sequences in schema public to service_role;
grant usage, select on all sequences in schema public to authenticated;

-- Immutable append-only histories: append a compensating entry instead of editing/deleting.
create or replace function private.reject_ledger_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'This record is append-only; add a compensating entry instead.'
    using errcode = '55000';
end;
$$;
revoke all on function private.reject_ledger_mutation() from public, anon, authenticated;

create trigger wallet_ledger_append_only
before update or delete on public.wallet_ledger
for each row execute function private.reject_ledger_mutation();
create trigger reward_ledger_append_only
before update or delete on public.reward_ledger
for each row execute function private.reject_ledger_mutation();
create trigger order_events_append_only
before update or delete on public.order_status_events
for each row execute function private.reject_ledger_mutation();
create trigger admin_audit_append_only
before update or delete on public.admin_audit_logs
for each row execute function private.reject_ledger_mutation();

create view public.wallet_balances
with (security_invoker = true)
as
select user_id, currency_code, sum(amount_delta)::numeric(14,2) as balance
from public.wallet_ledger
group by user_id, currency_code;
revoke all on public.wallet_balances from public, anon;
grant select on public.wallet_balances to authenticated;

-- Seed only country/currency reference data; no live products, suppliers, or prices
-- are enabled by this migration.
insert into public.currencies (code, name, symbol, decimal_places) values
  ('EGP','Egyptian Pound','ج.م',2),
  ('SAR','Saudi Riyal','ر.س',2),
  ('AED','UAE Dirham','د.إ',2),
  ('KWD','Kuwaiti Dinar','د.ك',3),
  ('QAR','Qatari Riyal','ر.ق',2),
  ('BHD','Bahraini Dinar','د.ب',3),
  ('OMR','Omani Rial','ر.ع',3),
  ('JOD','Jordanian Dinar','د.أ',3),
  ('IQD','Iraqi Dinar','د.ع',0),
  ('MAD','Moroccan Dirham','د.م',2),
  ('DZD','Algerian Dinar','د.ج',2),
  ('TND','Tunisian Dinar','د.ت',3),
  ('USD','US Dollar','$',2)
on conflict (code) do nothing;

insert into public.countries (code, name_ar, name_en, currency_code) values
  ('EG','مصر','Egypt','EGP'),
  ('SA','السعودية','Saudi Arabia','SAR'),
  ('AE','الإمارات','United Arab Emirates','AED'),
  ('KW','الكويت','Kuwait','KWD'),
  ('QA','قطر','Qatar','QAR'),
  ('BH','البحرين','Bahrain','BHD'),
  ('OM','عُمان','Oman','OMR'),
  ('JO','الأردن','Jordan','JOD'),
  ('IQ','العراق','Iraq','IQD'),
  ('MA','المغرب','Morocco','MAD'),
  ('DZ','الجزائر','Algeria','DZD'),
  ('TN','تونس','Tunisia','TND'),
  ('LB','لبنان','Lebanon','USD'),
  ('US','دولي / أخرى','International / Other','USD')
on conflict (code) do nothing;
