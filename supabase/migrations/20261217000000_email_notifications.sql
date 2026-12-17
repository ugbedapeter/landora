-- Landora — email notifications (sent through Resend by the `emails` Edge Function)
--
-- 1. email_preferences: what each user wants by email, per category. A
--    missing row means "everything on". Users read and change their own.
-- 2. email_outbox: one row per email to send. Filled by triggers, never by
--    clients:
--      • a welcome email once a user's address is confirmed;
--      • an email for most in-app notifications (see email_category()).
--    Chat messages wait 10 minutes and are only emailed if still unread
--    (checked when sending), with one pending email per conversation and
--    at most one an hour.
-- 3. Service-role functions the Edge Function uses to claim due emails,
--    read what goes in them, and record the result.
-- 4. A pg_cron job that calls the Edge Function every minute when emails
--    are due (needs pg_cron, pg_net and two Vault secrets; see README).

-- ---------------------------------------------------------------------------
-- 1. Preferences
-- ---------------------------------------------------------------------------
create table public.email_preferences (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  messages     boolean not null default true,
  inspections  boolean not null default true,
  -- Listings and verification.
  listings     boolean not null default true,
  -- Subscriptions, promotions and adverts.
  billing      boolean not null default true,
  updated_at   timestamptz not null default now()
);

create trigger email_preferences_updated_at before update on public.email_preferences
  for each row execute function public.set_updated_at();

alter table public.email_preferences enable row level security;

create policy "email_preferences: read own" on public.email_preferences
  for select using (user_id = auth.uid());
create policy "email_preferences: insert own" on public.email_preferences
  for insert with check (user_id = auth.uid());
create policy "email_preferences: update own" on public.email_preferences
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

revoke all on public.email_preferences from anon;
grant select, insert, update on public.email_preferences to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Outbox
-- ---------------------------------------------------------------------------
create table public.email_outbox (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  kind             text not null check (kind in ('welcome', 'notification')),
  -- 'account' emails can't be turned off; the others follow
  -- email_preferences.
  category         text not null
                   check (category in ('account', 'messages', 'inspections', 'listings', 'billing')),
  notification_id  uuid references public.notifications (id) on delete cascade,
  -- Chat route ('/chat/<id>') for message emails: one pending per thread.
  thread           text,
  status           text not null default 'pending'
                   check (status in ('pending', 'sending', 'sent', 'skipped', 'failed')),
  attempts         integer not null default 0,
  send_after       timestamptz not null default now(),
  claimed_at       timestamptz,
  sent_at          timestamptz,
  -- Resend's email id, or why it was skipped.
  provider_id      text,
  last_error       text,
  created_at       timestamptz not null default now(),
  check ((kind = 'notification') = (notification_id is not null))
);

create index email_outbox_due_idx on public.email_outbox (send_after) where status = 'pending';
create index email_outbox_thread_idx on public.email_outbox (user_id, thread, sent_at)
  where thread is not null;
create unique index email_outbox_one_welcome on public.email_outbox (user_id) where kind = 'welcome';
create unique index email_outbox_one_pending_thread on public.email_outbox (user_id, thread)
  where thread is not null and status in ('pending', 'sending');

-- No policies: only the service role (the Edge Function) reads or writes it.
alter table public.email_outbox enable row level security;
revoke all on public.email_outbox from anon, authenticated;

-- Which email category a notification belongs to, or null for none.
-- Keep in step with the notify() calls in the earlier migrations.
create or replace function public.email_category(
  p_type public.notification_type, p_title text, p_route text
) returns text language sql immutable as $$
  select case
    when p_type = 'message' then 'messages'
    when p_type = 'inspection' then 'inspections'
    when p_type = 'listing' and p_route like '/agent/promotions%' then 'billing'
    when p_type in ('listing', 'verification') then 'listings'
    when p_type = 'subscription' then 'billing'
    when p_type = 'system' and p_route like '/account/adverts%' then 'billing'
    when p_type = 'system' and p_title in ('Your account has been suspended',
                                           'Your account has been restored') then 'account'
    -- "Thanks for your report" and anything new stay in-app only.
    else null
  end
$$;

create or replace function public.enqueue_notification_email()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_category text := public.email_category(new.type, new.title, new.route);
  v_last_sent timestamptz;
begin
  if v_category is null then
    return new;
  end if;

  if v_category = 'messages' and new.route like '/chat/%' then
    -- An email for this conversation is already waiting: it will cover
    -- this message too.
    if exists (select 1 from public.email_outbox
                where user_id = new.user_id and thread = new.route
                  and status in ('pending', 'sending')) then
      return new;
    end if;
    select max(sent_at) into v_last_sent from public.email_outbox
     where user_id = new.user_id and thread = new.route and status = 'sent';
    insert into public.email_outbox (user_id, kind, category, notification_id, thread, send_after)
    values (new.user_id, 'notification', v_category, new.id, new.route,
            greatest(now() + interval '10 minutes',
                     coalesce(v_last_sent + interval '1 hour', now())))
    on conflict do nothing;
    return new;
  end if;

  insert into public.email_outbox (user_id, kind, category, notification_id)
  values (new.user_id, 'notification', v_category, new.id);
  return new;
end $$;

create trigger notifications_enqueue_email after insert on public.notifications
  for each row execute function public.enqueue_notification_email();

-- Welcome email, once, when the address is confirmed (or at sign-up when
-- it is confirmed already).
create or replace function public.enqueue_welcome_email()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.email is not null and new.email_confirmed_at is not null
     and (tg_op = 'INSERT' or old.email_confirmed_at is null) then
    insert into public.email_outbox (user_id, kind, category)
    values (new.id, 'welcome', 'account')
    on conflict do nothing;
  end if;
  return new;
end $$;

create trigger on_auth_user_confirmed_welcome
  after insert or update of email_confirmed_at on auth.users
  for each row execute function public.enqueue_welcome_email();

-- ---------------------------------------------------------------------------
-- 3. Functions for the Edge Function (service role only)
-- ---------------------------------------------------------------------------

-- Claims up to p_limit due emails, marking them 'sending'. Emails stuck in
-- 'sending' for 10 minutes (a crashed run) are claimed again. Each email
-- gets at most 5 attempts.
create or replace function public.claim_due_emails(p_limit integer default 25)
returns setof public.email_outbox language plpgsql security definer set search_path = public as $$
begin
  -- A run that crashed on an email's last attempt leaves it 'sending'.
  update public.email_outbox
     set status = 'failed', claimed_at = null,
         last_error = coalesce(last_error, 'No result after 5 attempts')
   where status = 'sending' and attempts >= 5 and claimed_at < now() - interval '10 minutes';

  return query
  update public.email_outbox o
     set status = 'sending', attempts = o.attempts + 1, claimed_at = now()
   where o.id in (
     select id from public.email_outbox
      where attempts < 5
        and ((status = 'pending' and send_after <= now())
          or (status = 'sending' and claimed_at < now() - interval '10 minutes'))
      order by send_after
      limit greatest(1, least(coalesce(p_limit, 25), 100))
      for update skip locked)
  returning o.*;
end $$;

-- Everything the email needs, or null if the email no longer exists.
create or replace function public.email_context(p_id uuid)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare
  o public.email_outbox;
  v_conversation uuid;
  v_chat jsonb;
  v_result jsonb;
begin
  select * into o from public.email_outbox where id = p_id;
  if o.id is null then
    return null;
  end if;

  if o.thread is not null then
    v_conversation := substring(o.thread from '^/chat/([0-9a-fA-F-]{36})$')::uuid;
    select jsonb_build_object(
             'unread', count(m.id),
             'latest', (array_agg(m.body order by m.created_at desc))[1],
             'from', case when c.customer_id = o.user_id then c.agent_name else c.customer_name end,
             'property_title', c.property_title)
      into v_chat
      from public.conversations c
      left join public.messages m
        on m.conversation_id = c.id and m.sender_id <> o.user_id and m.read_at is null
     where c.id = v_conversation
     group by c.id;
  end if;

  select jsonb_build_object(
    'id', o.id,
    'user_id', o.user_id,
    'kind', o.kind,
    'category', o.category,
    'email', u.email,
    'suspended', p.suspended_at is not null or coalesce(u.banned_until > now(), false),
    'name', coalesce(p.full_name, ''),
    'role', coalesce(p.role::text, 'customer'),
    'enabled', case o.category
                 when 'messages' then coalesce(ep.messages, true)
                 when 'inspections' then coalesce(ep.inspections, true)
                 when 'listings' then coalesce(ep.listings, true)
                 when 'billing' then coalesce(ep.billing, true)
                 else true
               end,
    'notification', case when n.id is null then null else jsonb_build_object(
                      'type', n.type, 'title', n.title, 'body', n.body, 'route', n.route) end,
    'chat', v_chat)
    into v_result
    from auth.users u
    left join public.profiles p on p.id = u.id
    left join public.email_preferences ep on ep.user_id = u.id
    left join public.notifications n on n.id = o.notification_id
   where u.id = o.user_id;
  return v_result;
end $$;

-- Records how a claimed email went: 'sent', 'skipped' (nothing to send,
-- e.g. turned off or already read) or 'retry' (try again later, up to 5
-- attempts, then 'failed').
create or replace function public.finish_email(
  p_id uuid, p_result text, p_provider_id text default null, p_error text default null
) returns void language plpgsql security definer set search_path = public as $$
begin
  if p_result not in ('sent', 'skipped', 'retry') then
    raise exception 'Unknown result %', p_result using errcode = '22023';
  end if;
  update public.email_outbox
     set status = case
                    when p_result <> 'retry' then p_result
                    when attempts >= 5 then 'failed'
                    else 'pending'
                  end,
         send_after = case when p_result = 'retry'
                        then now() + attempts * interval '5 minutes' else send_after end,
         sent_at = case when p_result = 'sent' then now() else sent_at end,
         provider_id = coalesce(p_provider_id, provider_id),
         last_error = left(p_error, 500),
         claimed_at = null
   where id = p_id and status = 'sending';
end $$;

-- Finished emails are kept 30 days (for support questions), then deleted.
create or replace function public.prune_email_outbox()
returns integer language plpgsql security definer set search_path = public as $$
declare
  removed integer;
begin
  delete from public.email_outbox
   where status in ('sent', 'skipped', 'failed') and created_at < now() - interval '30 days';
  get diagnostics removed = row_count;
  return removed;
end $$;

-- Wakes the Edge Function when emails are due. Reads its URL and shared
-- secret from Vault ('landora_email_function_url' and
-- 'landora_email_dispatch_secret'); does nothing until both are set.
create or replace function public.dispatch_due_emails()
returns void language plpgsql security definer set search_path = public as $$
declare
  v_url text;
  v_secret text;
begin
  if not exists (select 1 from public.email_outbox
                  where attempts < 5
                    and ((status = 'pending' and send_after <= now())
                      or (status = 'sending' and claimed_at < now() - interval '10 minutes'))) then
    return;
  end if;
  select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'landora_email_function_url';
  select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'landora_email_dispatch_secret';
  if v_url is null or v_secret is null then
    raise notice 'Emails are due but the Vault secrets for the emails function are not set (see README).';
    return;
  end if;
  perform net.http_post(
    url := v_url,
    body := '{}'::jsonb,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_secret),
    timeout_milliseconds := 60000);
end $$;

revoke execute on function public.claim_due_emails(integer) from public, anon, authenticated;
revoke execute on function public.email_context(uuid) from public, anon, authenticated;
revoke execute on function public.finish_email(uuid, text, text, text) from public, anon, authenticated;
revoke execute on function public.prune_email_outbox() from public, anon, authenticated;
revoke execute on function public.dispatch_due_emails() from public, anon, authenticated;
revoke execute on function public.enqueue_notification_email() from public, anon, authenticated;
revoke execute on function public.enqueue_welcome_email() from public, anon, authenticated;
grant execute on function public.claim_due_emails(integer) to service_role;
grant execute on function public.email_context(uuid) to service_role;
grant execute on function public.finish_email(uuid, text, text, text) to service_role;

-- ---------------------------------------------------------------------------
-- 4. Schedules
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('landora-prune-email-outbox', '41 3 * * *',
      'select public.prune_email_outbox()');
    if exists (select 1 from pg_extension where extname = 'pg_net') then
      perform cron.schedule('landora-send-emails', '* * * * *',
        'select public.dispatch_due_emails()');
    else
      raise notice 'pg_net is not enabled: enable it, then schedule public.dispatch_due_emails() every minute (see README).';
    end if;
  else
    raise notice 'pg_cron is not enabled: enable it and pg_net, then schedule the email jobs (see README).';
  end if;
end $$;
