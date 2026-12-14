-- Staff support access and user-visible security activity history.
create or replace function private.is_support_or_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.role in ('support'::public.account_role, 'admin'::public.account_role)
  );
$$;
revoke all on function private.is_support_or_admin() from public, anon;
grant execute on function private.is_support_or_admin() to authenticated;

create policy "support_staff_read_all_tickets" on public.support_tickets
for select to authenticated
using ((select private.is_support_or_admin()));

create policy "support_staff_update_tickets" on public.support_tickets
for update to authenticated
using ((select private.is_support_or_admin()))
with check ((select private.is_support_or_admin()));
grant update (status, priority, assigned_admin_id) on public.support_tickets to authenticated;

create policy "support_staff_read_all_messages" on public.support_messages
for select to authenticated
using ((select private.is_support_or_admin()));

create table public.security_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  event_type text not null check (event_type in (
    'sign_in','sign_out','failed_sign_in','password_reset','mfa_enabled',
    'mfa_disabled','session_revoked','new_device','account_locked','profile_security_change'
  )),
  outcome text not null check (outcome in ('success','failure','blocked','pending')),
  device_label text,
  ip_fingerprint text,
  user_agent_fingerprint text,
  details jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now(),
  constraint security_event_details_object check (jsonb_typeof(details) = 'object')
);
create index security_events_user_date_idx on public.security_events(user_id, occurred_at desc);
alter table public.security_events enable row level security;
create policy "security_events_read_own_or_admin" on public.security_events
for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));
grant select on public.security_events to authenticated;
grant all privileges on public.security_events to service_role;

-- No browser role can forge, edit, or delete security events.
create or replace function private.reject_security_event_mutation()
returns trigger language plpgsql set search_path = ''
as $$
begin
  raise exception 'Security events are immutable.'
    using errcode = '55000';
end;
$$;
revoke all on function private.reject_security_event_mutation() from public, anon, authenticated;
create trigger security_events_append_only
before update or delete on public.security_events
for each row execute function private.reject_security_event_mutation();
