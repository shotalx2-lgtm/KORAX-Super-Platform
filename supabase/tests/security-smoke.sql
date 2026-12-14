-- Run after the core migration in an isolated disposable PostgreSQL database.
\set ON_ERROR_STOP on

do $$
declare
  public_table_count integer;
  unprotected_count integer;
begin
  select count(*) into public_table_count
  from pg_tables where schemaname = 'public';
  select count(*) into unprotected_count
  from pg_tables where schemaname = 'public' and not rowsecurity;

  if public_table_count < 25 then
    raise exception 'Expected core commerce tables; found %', public_table_count;
  end if;
  if unprotected_count <> 0 then
    raise exception 'Found % public tables without RLS', unprotected_count;
  end if;
  if not (select rowsecurity from pg_tables where schemaname='public' and tablename='inbox_messages') then
    raise exception 'Inbox messages must have RLS enabled';
  end if;
  if not (select rowsecurity from pg_tables where schemaname='public' and tablename='user_consents') then
    raise exception 'Consent history must have RLS enabled';
  end if;
  if has_table_privilege('authenticated', 'public.user_consents', 'INSERT') then
    raise exception 'Customers must record consent through the trusted server';
  end if;
  if not (select rowsecurity from pg_tables where schemaname='public' and tablename='security_events') then
    raise exception 'Security events must have RLS enabled';
  end if;
  if has_table_privilege('authenticated', 'public.security_events', 'INSERT') then
    raise exception 'Customers must not forge security events';
  end if;
  if has_table_privilege('authenticated', 'public.support_tickets', 'INSERT') then
    raise exception 'Customers must create support tickets through the server';
  end if;
  if not (select rowsecurity from pg_tables where schemaname='public' and tablename='monthly_spend_reports') then
    raise exception 'Monthly spend reports must have RLS enabled';
  end if;
  if has_table_privilege('anon', 'public.spend_events', 'SELECT') then
    raise exception 'Anonymous role must not read spend events';
  end if;
  if has_table_privilege('authenticated', 'public.spend_events', 'INSERT') then
    raise exception 'Customer role must not create spend events';
  end if;
  if has_table_privilege('authenticated', 'public.monthly_spend_reports', 'INSERT') then
    raise exception 'Customer role must not forge monthly reports';
  end if;
  if has_table_privilege('authenticated', 'public.inbox_messages', 'INSERT') then
    raise exception 'Customer role must not forge system inbox messages';
  end if;
  if has_column_privilege('authenticated', 'public.profiles', 'role', 'UPDATE') then
    raise exception 'Customer role must not edit account role';
  end if;
  if has_table_privilege('anon', 'public.wallet_ledger', 'SELECT') then
    raise exception 'Anonymous role must not read wallet ledger';
  end if;
  if has_table_privilege('authenticated', 'public.wallet_ledger', 'INSERT') then
    raise exception 'Customer role must not write wallet ledger';
  end if;
  if has_table_privilege('authenticated', 'public.wallet_ledger', 'UPDATE') then
    raise exception 'Customer role must not update wallet ledger';
  end if;
  if has_table_privilege('authenticated', 'public.orders', 'INSERT') then
    raise exception 'Customer role must not directly create financial orders';
  end if;
  if has_table_privilege('authenticated', 'public.payment_transactions', 'UPDATE') then
    raise exception 'Customer role must not change payment status';
  end if;
  if has_column_privilege('authenticated', 'public.profiles', 'role', 'UPDATE') then
    raise exception 'Customer role must not edit account role';
  end if;
  if not (select rolbypassrls from pg_roles where rolname = 'service_role') then
    raise exception 'Test service_role must bypass RLS like Supabase service_role';
  end if;
end;
$$;

-- The auth trigger creates a customer profile and ignores any user-supplied role.
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-4000-8000-000000000001', 'one@example.test',
   '{"display_name":"Customer One","role":"admin"}'),
  ('00000000-0000-4000-8000-000000000002', 'two@example.test',
   '{"display_name":"Customer Two","role":"admin"}');

do $$
declare
  created_role public.account_role;
  created_name text;
begin
  select role, display_name into created_role, created_name
  from public.profiles
  where id = '00000000-0000-4000-8000-000000000001';
  if created_role <> 'customer' then
    raise exception 'New account was not assigned customer role';
  end if;
  if created_name <> 'Customer One' then
    raise exception 'Profile trigger did not preserve display name';
  end if;
end;
$$;

insert into public.wallet_ledger (
  user_id, currency_code, entry_kind, amount_delta,
  reference_type, idempotency_key
) values
  ('00000000-0000-4000-8000-000000000001','EGP','deposit',100,'test','test-wallet-one'),
  ('00000000-0000-4000-8000-000000000002','EGP','deposit',250,'test','test-wallet-two');

-- Simulate a signed-in customer request: a user must never see another wallet.
begin;
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000001';
do $$
declare
  own_rows integer;
  other_rows integer;
begin
  select count(*) into own_rows from public.wallet_ledger;
  select count(*) into other_rows from public.wallet_ledger
    where user_id = '00000000-0000-4000-8000-000000000002';
  if own_rows <> 1 or other_rows <> 0 then
    raise exception 'Wallet RLS isolation failed (own %, other %)', own_rows, other_rows;
  end if;
end;
$$;
rollback;

-- Append-only trigger must reject even privileged UPDATE attempts.
do $$
begin
  begin
    update public.wallet_ledger
      set amount_delta = 999
      where idempotency_key = 'test-wallet-one';
    raise exception 'Wallet ledger UPDATE unexpectedly succeeded';
  exception
    when sqlstate '55000' then
      null;
  end;
end;
$$;

do $$
begin
  raise notice 'KORAX database security smoke tests passed';
end;
$$;
