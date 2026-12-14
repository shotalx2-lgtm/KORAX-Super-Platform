create table if not exists public.support_ai_usage (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
create index if not exists support_ai_usage_user_created_idx
  on public.support_ai_usage (user_id, created_at desc);
alter table public.support_ai_usage enable row level security;
revoke all on public.support_ai_usage from public, anon, authenticated;
grant select, insert on public.support_ai_usage to service_role;
