-- FLOUSY account activity, inbox, monthly spend insights, and pricing policy.
-- Sensitive writes are server-side only. No financial balances are stored as mutable fields.

create table public.spend_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  order_id uuid references public.orders(id) on delete restrict,
  event_kind text not null check (event_kind in ('purchase','refund','reversal','fee_adjustment')),
  category_slug text not null,
  provider_code text,
  currency_code char(3) not null references public.currencies(code),
  amount numeric(14,2) not null check (amount > 0),
  occurred_at timestamptz not null default now(),
  idempotency_key text not null unique,
  created_at timestamptz not null default now()
);
create index spend_events_user_date_idx on public.spend_events(user_id, occurred_at desc);
alter table public.spend_events enable row level security;
create policy "spend_events_read_own_or_admin" on public.spend_events
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));
grant select on public.spend_events to authenticated;
grant all privileges on public.spend_events to service_role;

create or replace function private.reject_spend_event_mutation()
returns trigger language plpgsql set search_path = ''
as $$
begin
  raise exception 'Spend events are append-only; add a refund or reversal event.'
    using errcode = '55000';
end;
$$;
revoke all on function private.reject_spend_event_mutation() from public, anon, authenticated;
create trigger spend_events_append_only
before update or delete on public.spend_events
for each row execute function private.reject_spend_event_mutation();

create table public.inbox_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  message_type text not null check (message_type in (
    'transaction','monthly_report','security','support','promotion','service_notice','general'
  )),
  title text not null check (length(trim(title)) between 1 and 160),
  body text not null check (length(trim(body)) between 1 and 6000),
  related_order_id uuid references public.orders(id) on delete set null,
  action_label text,
  action_path text,
  sent_at timestamptz not null default now(),
  read_at timestamptz,
  archived_at timestamptz,
  created_at timestamptz not null default now()
);
create index inbox_messages_user_date_idx on public.inbox_messages(user_id, sent_at desc);
alter table public.inbox_messages enable row level security;
create policy "inbox_messages_read_own_or_admin" on public.inbox_messages
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy "inbox_messages_update_own_read_state" on public.inbox_messages
for update to authenticated
using (user_id = (select auth.uid()))
with check (
  user_id = (select auth.uid())
  and message_type = (select message_type from public.inbox_messages old where old.id = id)
);
grant select on public.inbox_messages to authenticated;
grant update (read_at, archived_at) on public.inbox_messages to authenticated;
grant all privileges on public.inbox_messages to service_role;

create table public.notification_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  in_app_enabled boolean not null default true,
  push_enabled boolean not null default true,
  monthly_report_enabled boolean not null default true,
  transaction_alerts_enabled boolean not null default true,
  security_alerts_enabled boolean not null default true,
  marketing_enabled boolean not null default false,
  monthly_report_day smallint not null default 1 check (monthly_report_day between 1 and 28),
  updated_at timestamptz not null default now()
);
alter table public.notification_preferences enable row level security;
create policy "notification_preferences_own_read" on public.notification_preferences
for select to authenticated using (user_id = (select auth.uid()));
create policy "notification_preferences_own_insert" on public.notification_preferences
for insert to authenticated with check (user_id = (select auth.uid()));
create policy "notification_preferences_own_update" on public.notification_preferences
for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
grant select, insert, update on public.notification_preferences to authenticated;
grant all privileges on public.notification_preferences to service_role;

create table public.monthly_spend_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  period_start date not null,
  period_end date not null,
  currency_code char(3) not null references public.currencies(code),
  gross_spend numeric(14,2) not null default 0 check (gross_spend >= 0),
  refunds numeric(14,2) not null default 0 check (refunds >= 0),
  net_spend numeric(14,2) not null default 0,
  successful_transactions integer not null default 0 check (successful_transactions >= 0),
  category_totals jsonb not null default '{}'::jsonb,
  comparison_previous_period numeric(14,2),
  generated_at timestamptz not null default now(),
  unique (user_id, period_start, period_end, currency_code),
  constraint monthly_report_period check (period_end >= period_start),
  constraint monthly_report_category_object check (jsonb_typeof(category_totals) = 'object')
);
create index monthly_reports_user_period_idx on public.monthly_spend_reports(user_id, period_start desc);
alter table public.monthly_spend_reports enable row level security;
create policy "monthly_reports_read_own_or_admin" on public.monthly_spend_reports
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));
grant select on public.monthly_spend_reports to authenticated;
grant all privileges on public.monthly_spend_reports to service_role;

create table public.fx_rates (
  id uuid primary key default gen_random_uuid(),
  base_currency char(3) not null references public.currencies(code),
  quote_currency char(3) not null references public.currencies(code),
  rate numeric(20,10) not null check (rate > 0),
  source text not null,
  observed_at timestamptz not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint fx_rate_pair_unique unique(base_currency, quote_currency, observed_at),
  constraint fx_rate_expiry check (expires_at > observed_at)
);
alter table public.fx_rates enable row level security;
create policy "fx_rates_read_authenticated" on public.fx_rates
for select to authenticated using (expires_at > now());
grant select on public.fx_rates to authenticated;
grant all privileges on public.fx_rates to service_role;

-- The target is a transparent one-EGP-equivalent platform markup, not a promise
-- that total provider costs can always fit inside one EGP. Server logic must
-- decline/disable a price if the provider's fees/taxes/costs exceed the approved
-- floor or if a fresh FX quote is unavailable.
create table public.pricing_policies (
  id uuid primary key default gen_random_uuid(),
  policy_code text not null unique,
  base_currency char(3) not null references public.currencies(code),
  target_markup numeric(14,4) not null check (target_markup >= 0),
  target_markup_basis text not null check (target_markup_basis in ('per_order','per_item')),
  include_provider_fees boolean not null default true,
  include_taxes boolean not null default true,
  allow_below_cost boolean not null default false,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.pricing_policies enable row level security;
create policy "pricing_policies_admin_only" on public.pricing_policies
for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));
grant select on public.pricing_policies to authenticated;
grant all privileges on public.pricing_policies to service_role;

-- Seed the intended markup target only. No product prices or provider integrations
-- are enabled by this policy seed.
insert into public.pricing_policies
  (policy_code, base_currency, target_markup, target_markup_basis, include_provider_fees, include_taxes, allow_below_cost, is_active)
values
  ('EGYPT_ONE_EGP_TARGET','EGP',1.00,'per_order',true,true,false,false)
on conflict (policy_code) do nothing;

-- Keep the role assignment locked down: clients cannot update profile.role.
-- The first administrator must be assigned by a trusted operator after identity verification.
