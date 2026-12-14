create table if not exists public.support_agent_seats (
  seat_number smallint primary key check (seat_number in (1, 2)),
  user_id uuid unique not null references auth.users(id) on delete cascade,
  display_name text not null,
  is_active boolean not null default true,
  assigned_at timestamptz not null default now()
);
alter table public.support_agent_seats enable row level security;
revoke all on public.support_agent_seats from public, anon, authenticated;
grant select, insert, update, delete on public.support_agent_seats to service_role;
