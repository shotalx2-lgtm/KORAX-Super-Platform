-- FLOUSY support workflow indexes and safe ticket status timestamps.
create index if not exists support_tickets_queue_idx
  on public.support_tickets (status, priority, created_at);
create index if not exists support_messages_ticket_timeline_idx
  on public.support_messages (ticket_id, created_at asc);
create or replace function private.touch_support_ticket_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
revoke all on function private.touch_support_ticket_updated_at() from public, anon, authenticated;
drop trigger if exists support_ticket_touch_updated_at on public.support_tickets;
create trigger support_ticket_touch_updated_at
before update on public.support_tickets
for each row execute function private.touch_support_ticket_updated_at();
