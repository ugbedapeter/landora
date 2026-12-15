-- Plans can cover more than one month per payment.
--
-- `subscription_plans.period_months` is how long one payment lasts (1–12
-- months), and `monthly_price` is now the price of that whole period — a
-- ₦20,000 plan with period_months = 3 charges ₦20,000 once for 3 months.
-- The column keeps its name so existing clients and the `payments`
-- function (which charges `monthly_price` as-is) keep working.

alter table public.subscription_plans
  add column if not exists period_months smallint not null default 1
    check (period_months between 1 and 12);

comment on column public.subscription_plans.monthly_price is
  'Price of one billing period (period_months months), not per month.';
comment on column public.subscription_plans.period_months is
  'Months one payment covers.';

-- The ₦20,000 plan is the 3-month plan.
update public.subscription_plans
   set period_months = 3
 where monthly_price = 20000
   and period_months = 1
   and (id = 'plan-monthly-20000' or name ~* '^\s*3\s*-?\s*months?\b');

create or replace function public.activate_subscription_payment(p public.payments)
returns void language plpgsql security definer set search_path = public as $$
declare
  sub public.subscriptions;
  paid_plan text;
  price numeric;
  months smallint;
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
  select monthly_price, period_months into price, months
    from public.subscription_plans where id = paid_plan;
  if price is null or p.amount < price then
    raise exception 'Payment is less than the amount due.';
  end if;

  -- Renewing early adds the plan's period to the end of the paid time.
  starts := case
    when sub.status = 'active' and sub.current_period_end > now() then sub.current_period_end
    else now() end;
  ends := starts + make_interval(months => greatest(coalesce(months, 1), 1));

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
