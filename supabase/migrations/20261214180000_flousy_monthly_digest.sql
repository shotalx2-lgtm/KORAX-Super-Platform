-- Monthly spending digest: generated from immutable, server-written spend events.
create extension if not exists pg_cron with schema pg_catalog;

alter table public.profiles
  add column if not exists timezone text not null default 'Africa/Cairo';
grant update (timezone) on public.profiles to authenticated;
grant update (timezone) on public.profiles to authenticated;

create or replace function private.create_default_notification_preferences()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.notification_preferences(user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;
revoke all on function private.create_default_notification_preferences() from public, anon, authenticated;

drop trigger if exists create_default_notification_preferences on public.profiles;
create trigger create_default_notification_preferences
after insert on public.profiles
for each row execute function private.create_default_notification_preferences();

create unique index if not exists inbox_monthly_report_dedupe_idx
on public.inbox_messages(user_id, action_path)
where message_type = 'monthly_report' and action_path is not null;

create or replace function private.generate_monthly_spend_reports()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  u record;
  v record;
  v_period_start date;
  v_period_end date;
  v_gross numeric(14,2);
  v_refunds numeric(14,2);
  v_net numeric(14,2);
  v_previous_net numeric(14,2);
  v_count integer;
  v_categories jsonb;
  v_report_id uuid;
  v_month_key text;
  v_created integer := 0;
begin
  for u in
    select p.id as user_id, coalesce(nullif(p.timezone,''),'Africa/Cairo') as tz
    from public.profiles p
    join public.notification_preferences np on np.user_id = p.id
    where np.monthly_report_enabled = true
  loop
    v_period_start := (date_trunc('month', now() at time zone u.tz)::date - interval '1 month')::date;
    v_period_end := (date_trunc('month', now() at time zone u.tz)::date - interval '1 day')::date;
    v_month_key := to_char(v_period_start, 'YYYY-MM');

    for v in
      select distinct se.currency_code
      from public.spend_events se
      where se.user_id = u.user_id
        and se.occurred_at >= (v_period_start::timestamp at time zone u.tz)
        and se.occurred_at < ((v_period_end + 1)::timestamp at time zone u.tz)
    loop
      select
        coalesce(sum(se.amount) filter (where se.event_kind in ('purchase','fee_adjustment')),0),
        coalesce(sum(se.amount) filter (where se.event_kind in ('refund','reversal')),0),
        count(*) filter (where se.event_kind = 'purchase'),
        coalesce((
          select jsonb_object_agg(c.category_slug, c.total)
          from (
            select category_slug, sum(amount)::numeric(14,2) as total
            from public.spend_events
            where user_id = u.user_id
              and currency_code = v.currency_code
              and event_kind = 'purchase'
              and occurred_at >= (v_period_start::timestamp at time zone u.tz)
              and occurred_at < ((v_period_end + 1)::timestamp at time zone u.tz)
            group by category_slug
          ) c
        ), '{}'::jsonb)
      into v_gross, v_refunds, v_count, v_categories
      from public.spend_events se
      where se.user_id = u.user_id
        and se.currency_code = v.currency_code
        and se.occurred_at >= (v_period_start::timestamp at time zone u.tz)
        and se.occurred_at < ((v_period_end + 1)::timestamp at time zone u.tz);

      v_net := v_gross - v_refunds;

      select coalesce(
        sum(case when event_kind in ('purchase','fee_adjustment') then amount
                 when event_kind in ('refund','reversal') then -amount else 0 end),0)
      into v_previous_net
      from public.spend_events
      where user_id = u.user_id
        and currency_code = v.currency_code
        and occurred_at >= ((v_period_start - interval '1 month')::date::timestamp at time zone u.tz)
        and occurred_at < (v_period_start::timestamp at time zone u.tz);

      insert into public.monthly_spend_reports(
        user_id, period_start, period_end, currency_code, gross_spend, refunds,
        net_spend, successful_transactions, category_totals, comparison_previous_period
      ) values (
        u.user_id, v_period_start, v_period_end, v.currency_code, v_gross, v_refunds,
        v_net, v_count, v_categories, v_net - v_previous_net
      )
      on conflict (user_id, period_start, period_end, currency_code)
      do update set
        gross_spend = excluded.gross_spend,
        refunds = excluded.refunds,
        net_spend = excluded.net_spend,
        successful_transactions = excluded.successful_transactions,
        category_totals = excluded.category_totals,
        comparison_previous_period = excluded.comparison_previous_period,
        generated_at = now()
      returning id into v_report_id;

      insert into public.inbox_messages(user_id, message_type, title, body, action_label, action_path)
      values (
        u.user_id,
        'monthly_report',
        'ملخص مصروفاتك لشهر ' || v_month_key,
        'إجمالي المشتريات: ' || to_char(v_gross,'FM999,999,990.00') || ' ' || v.currency_code ||
        '، المسترد: ' || to_char(v_refunds,'FM999,999,990.00') || ' ' || v.currency_code ||
        '، صافي الإنفاق: ' || to_char(v_net,'FM999,999,990.00') || ' ' || v.currency_code ||
        '، عدد العمليات الناجحة: ' || v_count || '. افتح التقرير لمعرفة تفاصيل مصروفاتك.',
        'عرض التقرير',
        '/reports/monthly/' || v_month_key
      )
      on conflict do nothing;

      v_created := v_created + 1;
    end loop;
  end loop;
  return v_created;
end;
$$;

revoke all on function private.generate_monthly_spend_reports() from public, anon, authenticated;
grant execute on function private.generate_monthly_spend_reports() to service_role;

-- Runs on the first UTC day of each month; each user's local timezone determines
-- their report period. This creates in-app inbox messages. Push/email delivery
-- requires a separately configured, consent-aware delivery provider.
select cron.schedule(
  'flousy-monthly-spend-report',
  '10 0 1 * *',
  $$select private.generate_monthly_spend_reports();$$
);
