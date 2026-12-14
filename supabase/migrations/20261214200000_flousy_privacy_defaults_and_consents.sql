-- Privacy-first defaults and immutable consent audit.
alter table public.notification_preferences
  alter column push_enabled set default false,
  alter column monthly_report_enabled set default false;

create table public.user_consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  consent_type text not null check (consent_type in (
    'monthly_spend_report','push_notifications','marketing_messages',
    'data_processing_notice','cross_border_data_transfer'
  )),
  granted boolean not null,
  policy_version text not null,
  consent_method text not null check (consent_method in ('in_app_toggle','signup_checkbox','settings_screen','support_assisted')),
  recorded_at timestamptz not null default now(),
  ip_fingerprint text,
  user_agent_fingerprint text,
  details jsonb not null default '{}'::jsonb,
  constraint user_consents_details_object check (jsonb_typeof(details) = 'object')
);
create index user_consents_user_date_idx on public.user_consents(user_id, recorded_at desc);
alter table public.user_consents enable row level security;
create policy "user_consents_read_own_or_admin" on public.user_consents
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));
grant select on public.user_consents to authenticated;
grant all privileges on public.user_consents to service_role;

create or replace function private.reject_user_consent_mutation()
returns trigger language plpgsql set search_path = ''
as $$
begin
  raise exception 'Consent history is immutable; record a new consent decision.'
    using errcode = '55000';
end;
$$;
revoke all on function private.reject_user_consent_mutation() from public, anon, authenticated;
create trigger user_consents_append_only
before update or delete on public.user_consents
for each row execute function private.reject_user_consent_mutation();
