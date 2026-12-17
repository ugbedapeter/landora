-- Landora — push notifications (sent through Firebase Cloud Messaging by the
-- `push` Edge Function)
--
-- 1. Device tokens: the app registers its FCM token after sign-in and
--    removes it at sign-out, through two functions (a token moves to
--    whoever signs in on the device).
-- 2. push_outbox: one row per in-app notification for a user with at least
--    one registered device. Filled by a trigger on notifications, which
--    also wakes the Edge Function at once, so pushes arrive within seconds.
--    A pg_cron job every minute retries anything left over.
-- 3. Service-role functions the Edge Function uses to claim due pushes,
--    read what goes in them, record the result and drop dead tokens.
-- 4. admin_send_announcement(): an admin sends a notification to everyone,
--    customers or agents. It lands in the bell and, through the outbox
--    above, on their phones. Announcements are not emailed.
--
-- Waking the Edge Function needs pg_net and two Vault secrets
-- ('landora_push_function_url', 'landora_push_dispatch_secret'; see README).
-- Until they are set, pushes simply wait in the outbox.

-- ---------------------------------------------------------------------------
-- 1. Device tokens
-- ---------------------------------------------------------------------------

-- Registers the caller's device. A token already held by another account
-- (someone else used this phone before) moves to the caller. Each account
-- keeps its 10 most recently seen devices.
create or replace function public.register_device_token(p_token text, p_platform text)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Sign in to turn on notifications.' using errcode = '42501';
  end if;
  if p_platform is null or p_platform not in ('android', 'ios', 'web') then
    raise exception 'Unknown platform %', p_platform using errcode = '22023';
  end if;
  if p_token is null or char_length(p_token) not between 10 and 4096 then
    raise exception 'That device token isn’t valid.' using errcode = '22023';
  end if;

  insert into public.device_tokens (user_id, token, platform)
  values (v_user, p_token, p_platform)
  on conflict (token) do update
     set user_id = excluded.user_id,
         platform = excluded.platform,
         last_seen_at = now();

  delete from public.device_tokens
   where user_id = v_user
     and id not in (select id from public.device_tokens
                     where user_id = v_user
                     order by last_seen_at desc
                     limit 10);
end $$;

-- Removes one of the caller's devices (at sign-out).
create or replace function public.unregister_device_token(p_token text)
returns void language plpgsql security definer set search_path = public as $$
begin
  delete from public.device_tokens where token = p_token and user_id = auth.uid();
end $$;

revoke execute on function public.register_device_token(text, text) from public, anon;
revoke execute on function public.unregister_device_token(text) from public, anon;
grant execute on function public.register_device_token(text, text) to authenticated;
grant execute on function public.unregister_device_token(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Outbox
-- ---------------------------------------------------------------------------
create table public.push_outbox (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references auth.users (id) on delete cascade,
  notification_id  uuid not null unique references public.notifications (id) on delete cascade,
  status           text not null default 'pending'
                   check (status in ('pending', 'sending', 'sent', 'skipped', 'failed')),
  attempts         integer not null default 0,
  send_after       timestamptz not null default now(),
  claimed_at       timestamptz,
  sent_at          timestamptz,
  -- How many of the user's devices accepted it.
  delivered        integer not null default 0,
  last_error       text,
  created_at       timestamptz not null default now()
);

create index push_outbox_due_idx on public.push_outbox (send_after) where status = 'pending';

-- No policies: only the service role (the Edge Function) reads or writes it.
alter table public.push_outbox enable row level security;
revoke all on public.push_outbox from anon, authenticated;

-- Calls the push Edge Function now. Never raises: a failure here must not
-- undo the notification (or the chat message) that caused it; the pg_cron
-- job picks the push up instead.
create or replace function public.wake_push_sender()
returns void language plpgsql security definer set search_path = public as $$
declare
  v_url text;
  v_secret text;
begin
  if to_regclass('vault.decrypted_secrets') is null
     or not exists (select 1 from pg_namespace where nspname = 'net') then
    return;
  end if;
  begin
    select decrypted_secret into v_url
      from vault.decrypted_secrets where name = 'landora_push_function_url';
    select decrypted_secret into v_secret
      from vault.decrypted_secrets where name = 'landora_push_dispatch_secret';
    if v_url is null or v_secret is null then
      return;
    end if;
    perform net.http_post(
      url := v_url,
      body := '{}'::jsonb,
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'Authorization', 'Bearer ' || v_secret),
      timeout_milliseconds := 60000);
  exception when others then
    raise warning 'Could not wake the push function: %', sqlerrm;
  end;
end $$;

-- One statement-level trigger, so an announcement to thousands of people
-- queues its pushes in one insert and wakes the Edge Function once.
create or replace function public.enqueue_pushes()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  insert into public.push_outbox (user_id, notification_id)
  select i.user_id, i.id
    from inserted i
   where exists (select 1 from public.device_tokens d where d.user_id = i.user_id)
  on conflict (notification_id) do nothing;
  get diagnostics n = row_count;
  if n > 0 then
    perform public.wake_push_sender();
  end if;
  return null;
end $$;

create trigger notifications_enqueue_push after insert on public.notifications
  referencing new table as inserted
  for each statement execute function public.enqueue_pushes();

-- ---------------------------------------------------------------------------
-- 3. Functions for the Edge Function (service role only)
-- ---------------------------------------------------------------------------

-- Claims up to p_limit due pushes, marking them 'sending'. Pushes stuck in
-- 'sending' for 5 minutes (a crashed run) are claimed again. Each push gets
-- at most 5 attempts.
create or replace function public.claim_due_pushes(p_limit integer default 100)
returns setof public.push_outbox language plpgsql security definer set search_path = public as $$
begin
  update public.push_outbox
     set status = 'failed', claimed_at = null,
         last_error = coalesce(last_error, 'No result after 5 attempts')
   where status = 'sending' and attempts >= 5 and claimed_at < now() - interval '5 minutes';

  return query
  update public.push_outbox o
     set status = 'sending', attempts = o.attempts + 1, claimed_at = now()
   where o.id in (
     select id from public.push_outbox
      where attempts < 5
        and ((status = 'pending' and send_after <= now())
          or (status = 'sending' and claimed_at < now() - interval '5 minutes'))
      order by send_after
      limit greatest(1, least(coalesce(p_limit, 100), 500))
      for update skip locked)
  returning o.*;
end $$;

-- What each claimed push needs: the notification, the user's devices and
-- whether the account is suspended. Pushes whose notification is gone are
-- left out.
create or replace function public.push_contexts(p_ids uuid[])
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', o.id,
           'user_id', o.user_id,
           'notification', jsonb_build_object(
             'id', n.id, 'type', n.type, 'title', n.title, 'body', n.body, 'route', n.route),
           -- 'account' notices (suspension, restored) reach suspended users.
           'category', public.email_category(n.type, n.title, n.route),
           'suspended', p.suspended_at is not null or coalesce(u.banned_until > now(), false),
           'tokens', coalesce((select jsonb_agg(d.token order by d.last_seen_at desc)
                                 from public.device_tokens d where d.user_id = o.user_id),
                              '[]'::jsonb))), '[]'::jsonb)
    from public.push_outbox o
    join public.notifications n on n.id = o.notification_id
    join auth.users u on u.id = o.user_id
    left join public.profiles p on p.id = o.user_id
   where o.id = any(p_ids)
$$;

-- Records how claimed pushes went, in one call:
--   [{ "id", "result": "sent" | "skipped" | "retry", "delivered", "error" }]
-- 'retry' tries again later (up to 5 attempts, then 'failed').
create or replace function public.finish_pushes(p_results jsonb)
returns void language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from jsonb_array_elements(p_results) r
              where r ->> 'result' not in ('sent', 'skipped', 'retry')) then
    raise exception 'Unknown push result' using errcode = '22023';
  end if;
  update public.push_outbox o
     set status = case
                    when r.result <> 'retry' then r.result
                    when o.attempts >= 5 then 'failed'
                    else 'pending'
                  end,
         send_after = case when r.result = 'retry'
                        then now() + o.attempts * interval '1 minute' else o.send_after end,
         sent_at = case when r.result = 'sent' then now() else o.sent_at end,
         delivered = coalesce(r.delivered, 0),
         last_error = left(r.error, 500),
         claimed_at = null
    from jsonb_to_recordset(p_results) as r(id uuid, result text, delivered integer, error text)
   where o.id = r.id and o.status = 'sending';
end $$;

-- Tokens Firebase says are no longer valid (app uninstalled, data cleared).
create or replace function public.remove_device_tokens(p_tokens text[])
returns integer language plpgsql security definer set search_path = public as $$
declare
  removed integer;
begin
  delete from public.device_tokens where token = any(p_tokens);
  get diagnostics removed = row_count;
  return removed;
end $$;

-- Finished pushes are kept 7 days. Devices not seen for 270 days are
-- dropped (Firebase expires their tokens anyway).
create or replace function public.prune_push_outbox()
returns integer language plpgsql security definer set search_path = public as $$
declare
  removed integer;
begin
  delete from public.push_outbox
   where status in ('sent', 'skipped', 'failed') and created_at < now() - interval '7 days';
  get diagnostics removed = row_count;
  delete from public.device_tokens where last_seen_at < now() - interval '270 days';
  return removed;
end $$;

-- pg_cron: wakes the Edge Function when pushes are due (retries, or ones
-- the trigger couldn't hand over).
create or replace function public.dispatch_due_pushes()
returns void language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.push_outbox
              where attempts < 5
                and ((status = 'pending' and send_after <= now())
                  or (status = 'sending' and claimed_at < now() - interval '5 minutes'))) then
    perform public.wake_push_sender();
  end if;
end $$;

revoke execute on function public.wake_push_sender() from public, anon, authenticated;
revoke execute on function public.enqueue_pushes() from public, anon, authenticated;
revoke execute on function public.claim_due_pushes(integer) from public, anon, authenticated;
revoke execute on function public.push_contexts(uuid[]) from public, anon, authenticated;
revoke execute on function public.finish_pushes(jsonb) from public, anon, authenticated;
revoke execute on function public.remove_device_tokens(text[]) from public, anon, authenticated;
revoke execute on function public.prune_push_outbox() from public, anon, authenticated;
revoke execute on function public.dispatch_due_pushes() from public, anon, authenticated;
grant execute on function public.claim_due_pushes(integer) to service_role;
grant execute on function public.push_contexts(uuid[]) to service_role;
grant execute on function public.finish_pushes(jsonb) to service_role;
grant execute on function public.remove_device_tokens(text[]) to service_role;

-- ---------------------------------------------------------------------------
-- 4. Announcements from the admin console
-- ---------------------------------------------------------------------------

-- Sends an in-app notification (and, through the outbox, a push) to every
-- active customer, agent, or both. Admins and suspended accounts are left
-- out. The same announcement can't go to the same audience twice within
-- 10 minutes, so a double click doesn't send it twice.
-- Returns { "recipients": <accounts>, "phones": <accounts with the app> }.
create or replace function public.admin_send_announcement(
  p_audience text, p_title text, p_body text, p_route text default null
) returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_title text := btrim(coalesce(p_title, ''));
  v_body text := btrim(coalesce(p_body, ''));
  v_route text := nullif(btrim(coalesce(p_route, '')), '');
  v_roles text[];
  v_recipients integer;
  v_phones integer;
begin
  perform public.require_admin();
  v_roles := case p_audience
               when 'everyone' then array['customer', 'agent']
               when 'customers' then array['customer']
               when 'agents' then array['agent']
             end;
  if v_roles is null then
    raise exception 'Choose who to send it to.' using errcode = '22023';
  end if;
  if char_length(v_title) not between 3 and 80 then
    raise exception 'Use 3–80 characters for the title.' using errcode = '22023';
  end if;
  if char_length(v_body) not between 1 and 300 then
    raise exception 'Write a message of up to 300 characters.' using errcode = '22023';
  end if;
  if v_route is not null and (v_route !~ '^/[A-Za-z0-9/_?=&.-]*$' or v_route like '//%') then
    raise exception 'That link isn’t a page in the app.' using errcode = '22023';
  end if;
  if exists (select 1 from public.admin_audit_log
              where action = 'send_announcement'
                and created_at > now() - interval '10 minutes'
                and details ->> 'audience' = p_audience
                and details ->> 'title' = v_title) then
    raise exception 'This announcement was sent to them a few minutes ago.' using errcode = '23505';
  end if;

  insert into public.notifications (user_id, type, title, body, route)
  select p.id, 'system', v_title, v_body, v_route
    from public.profiles p
    join auth.users u on u.id = p.id
   where p.role::text = any(v_roles)
     and p.suspended_at is null
     and not coalesce(u.banned_until > now(), false);
  get diagnostics v_recipients = row_count;

  select count(distinct d.user_id) into v_phones
    from public.device_tokens d
    join public.profiles p on p.id = d.user_id
    join auth.users u on u.id = p.id
   where p.role::text = any(v_roles)
     and p.suspended_at is null
     and not coalesce(u.banned_until > now(), false);

  insert into public.admin_audit_log (actor_id, action, target_table, target_id, details)
  values (auth.uid(), 'send_announcement', 'notifications', null,
          jsonb_build_object('audience', p_audience, 'title', v_title, 'body', v_body,
                             'route', v_route, 'recipients', v_recipients, 'phones', v_phones));

  return jsonb_build_object('recipients', v_recipients, 'phones', v_phones);
end $$;

revoke execute on function public.admin_send_announcement(text, text, text, text) from public, anon;
grant execute on function public.admin_send_announcement(text, text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Schedules
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('landora-prune-push-outbox', '47 3 * * *',
      'select public.prune_push_outbox()');
    if exists (select 1 from pg_extension where extname = 'pg_net') then
      perform cron.schedule('landora-send-pushes', '* * * * *',
        'select public.dispatch_due_pushes()');
    else
      raise notice 'pg_net is not enabled: enable it, then schedule public.dispatch_due_pushes() every minute (see README).';
    end if;
  else
    raise notice 'pg_cron is not enabled: enable it and pg_net, then schedule the push jobs (see README).';
  end if;
end $$;
