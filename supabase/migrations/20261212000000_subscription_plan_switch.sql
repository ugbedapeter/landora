-- Agents choose which plan to renew on.
--
-- The `payments` function records the plan a subscription month was paid
-- on (payments.plan_id, priced from that plan, which must be on offer).
-- Once the charge is verified, `activate_subscription_payment` checks the
-- amount against that plan and switches the subscription to it. Payments
-- without a plan (older checkouts) keep the subscription's current plan.

alter table public.payments
  add column if not exists plan_id text references public.subscription_plans (id);

create or replace function public.activate_subscription_payment(p public.payments)
returns void language plpgsql security definer set search_path = public as $$
declare
  sub public.subscriptions;
  paid_plan text;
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
  paid_plan := coalesce(p.plan_id, sub.plan_id);
  select monthly_price into price from public.subscription_plans where id = paid_plan;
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
         plan_id = paid_plan,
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

revoke execute on function public.activate_subscription_payment(public.payments)
  from public, anon, authenticated;
