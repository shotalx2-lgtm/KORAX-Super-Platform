-- Automatically assign the two explicitly reserved support emails after account creation/email confirmation.
-- Only these exact addresses can receive the two support seats.
create or replace function private.assign_reserved_support_seat()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_seat smallint;
  v_display_name text;
begin
  if lower(coalesce(new.email, '')) = 'shotalx2@gmail.com' then
    v_seat := 1;
  elsif lower(coalesce(new.email, '')) = 'maflhmaflh44@gmail.com' then
    v_seat := 2;
  else
    return new;
  end if;

  -- Never displace a previously assigned staff account from a reserved seat.
  if exists (
    select 1
    from public.support_agent_seats s
    where s.seat_number = v_seat
      and s.user_id <> new.id
  ) then
    return new;
  end if;

  v_display_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Support agent'
  );

  insert into public.profiles (id, display_name, role)
  values (new.id, v_display_name, 'support'::public.account_role)
  on conflict (id) do update
    set role = 'support'::public.account_role,
        display_name = coalesce(public.profiles.display_name, excluded.display_name),
        updated_at = now();

  insert into public.support_agent_seats (seat_number, user_id, display_name)
  values (v_seat, new.id, v_display_name)
  on conflict do nothing;

  return new;
end;
$$;

revoke all on function private.assign_reserved_support_seat() from public, anon, authenticated;

drop trigger if exists zz_flousy_assign_reserved_support_seat on auth.users;
create trigger zz_flousy_assign_reserved_support_seat
after insert or update of email on auth.users
for each row execute function private.assign_reserved_support_seat();
