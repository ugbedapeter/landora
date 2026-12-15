-- 1. Agents pay for (and renew) their monthly subscription online.
--    A verified Paystack charge for purpose 'subscription' records a
--    subscription payment and activates or extends the plan by one month.
-- 2. Subscriptions whose paid month has run out expire (the verified badge
--    is then paused by `subscriptions_sync_badge`), with a reminder three
--    days before. Scheduled hourly with pg_cron when it is enabled.
-- 3. An index for ranking verified agents' listings first.

-- 1 ----------------------------------------------------------------------------
alter table public.subscriptions
  add column if not exists renewal_reminder_for timestamptz;

create or replace function public.activate_subscription_payment(p public.payments)
returns void language plpgsql security definer set search_path = public as $$
declare
  sub public.subscriptions;
  price numeric;
  starts timestamptz;
  ends timestamptz;
begin
  select * into sub from public.subscriptions where id = p.request_id for update;
  -- Cancelled plans are reopened by the Landora team, not by paying.
  if sub.id is null or sub.agent_id <> p.user_id
     or sub.status not in ('pending_payment', 'active', 'expired') then
    return;
  end if;
  -- Idempotent: each charge counts once.
  if exists (select 1 from public.subscription_payments where provider_reference = p.reference) then
    return;
  end if;
  select monthly_price into price from public.subscription_plans where id = sub.plan_id;
  if price is null or p.amount < price then
    raise exception 'Payment is less than the amount due.';
  end if;

  -- Renewing early adds a month to the end of the paid period.
  starts := case
    when sub.status = 'active' and sub.current_period_end > now() then sub.current_period_end
    else now() end;
  ends := starts + interval '1 month';

  insert into public.subscription_payments (
    subscription_id, provider, provider_reference, amount, currency, status,
    verified_at, period_start, period_end
  ) values (
    sub.id, 'paystack', p.reference, p.amount, p.currency, 'succeeded', now(), starts, ends
  );
  update public.subscriptions
     set status = 'active',
         current_period_start = case
           when sub.status = 'active' then coalesce(sub.current_period_start, starts)
           else starts end,
         current_period_end = ends,
         renewal_reminder_for = null
   where id = sub.id;

  if sub.status = 'active' then
    -- No status change, so the usual "subscription is active" notice
    -- doesn't fire; confirm the renewal instead.
    perform public.notify(sub.agent_id, 'subscription', 'Your subscription is renewed',
      'You’re paid up until ' || to_char(ends at time zone 'Africa/Lagos', 'FMDD Mon YYYY') || '.',
      '/agent/verification');
  end if;
end $$;

create or replace function public.after_payment()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'succeeded' and new.verified_at is not null
     and (tg_op = 'INSERT' or old.status is distinct from 'succeeded') then
    if new.purpose = 'subscription' then
      perform public.activate_subscription_payment(new);
    else
      perform public.activate_paid_request(new.purpose, new.request_id, new.amount);
    end if;
  end if;
  return new;
end $$;

revoke execute on function public.activate_subscription_payment(public.payments)
  from public, anon, authenticated;

-- 2 ----------------------------------------------------------------------------
create or replace function public.expire_due_subscriptions()
returns integer language plpgsql security definer set search_path = public as $$
declare
  r record;
  expired integer;
begin
  for r in
    update public.subscriptions
       set renewal_reminder_for = current_period_end
     where status = 'active'
       and current_period_end > now()
       and current_period_end <= now() + interval '3 days'
       and renewal_reminder_for is distinct from current_period_end
    returning agent_id, current_period_end
  loop
    perform public.notify(r.agent_id, 'subscription', 'Your subscription ends soon',
      'It ends on ' || to_char(r.current_period_end at time zone 'Africa/Lagos', 'FMDD Mon')
        || '. Renew to keep your verified badge.',
      '/agent/verification');
  end loop;

  update public.subscriptions
     set status = 'expired'
   where status = 'active'
     and current_period_end is not null
     and current_period_end <= now();
  get diagnostics expired = row_count;
  return expired;
end $$;

revoke execute on function public.expire_due_subscriptions() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('landora-expire-subscriptions', '7 * * * *',
      'select public.expire_due_subscriptions()');
  else
    raise notice 'pg_cron is not enabled: enable it, then schedule public.expire_due_subscriptions() hourly (see README).';
  end if;
end $$;

-- 3 ----------------------------------------------------------------------------
create index if not exists properties_verified_rank_idx
  on public.properties (agent_verified desc, published_at desc) where status = 'published';
