-- =============================================================================
-- Landora — Part 3: messaging, inspections, notifications, admin, payments
--
-- Builds on 20261207000000_marketplace_and_agents.sql and
-- 20261208000000_part3_enums.sql.
--
-- Security model (unchanged principles)
--   * The app uses the anon key only. Roles come from the signed JWT's
--     app_metadata (is_admin()); nothing a client sends is trusted as a role.
--   * Row-level security on every table. Privileged changes go through
--     SECURITY DEFINER functions that check the caller, or through triggers
--     that enforce the business rules for every writer.
--   * Suspended users (profiles.suspended_at) can still read their data but
--     every write policy requires is_active_user(). The admin-users Edge
--     Function also bans them in Supabase Auth.
--   * Conversations, messages and inspections are visible to their two
--     participants only.
--   * A subscription can only become 'active' when a verified successful
--     payment exists. Payments are written by the service role only.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Helpers and suspension
-- -----------------------------------------------------------------------------

-- True only for trusted server contexts: the service role, the SQL editor and
-- SECURITY DEFINER functions. Never true for a request from the app, admins
-- included.
create or replace function public.is_server()
returns boolean language sql stable as $$
  select current_user not in ('anon', 'authenticated')
$$;

alter table public.profiles add column if not exists suspended_at timestamptz;
create index if not exists profiles_role_idx on public.profiles (role, created_at desc);

-- Signed in and not suspended.
create or replace function public.is_active_user()
returns boolean language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and exists (
    select 1 from public.profiles where id = auth.uid() and suspended_at is null
  )
$$;

-- Users may edit their name and phone; never their role or suspension.
create or replace function public.protect_profile_role()
returns trigger language plpgsql as $$
begin
  if new.role is distinct from old.role and not public.is_privileged() then
    raise exception 'Your account type can’t be changed.';
  end if;
  if not public.is_server() then
    new.suspended_at := old.suspended_at;
  end if;
  new.id := old.id;
  return new;
end $$;

-- Re-create write policies so suspended accounts can't write.
drop policy if exists "profiles: update own" on public.profiles;
create policy "profiles: update own" on public.profiles
  for update using (id = auth.uid()) with check (id = auth.uid() and public.is_active_user());

drop policy if exists "agent_profiles: agent creates own" on public.agent_profiles;
create policy "agent_profiles: agent creates own" on public.agent_profiles
  for insert with check (id = auth.uid() and public.is_agent() and public.is_active_user());
drop policy if exists "agent_profiles: agent updates own" on public.agent_profiles;
create policy "agent_profiles: agent updates own" on public.agent_profiles
  for update using (id = auth.uid()) with check (id = auth.uid() and public.is_active_user());

drop policy if exists "properties: agents create own" on public.properties;
create policy "properties: agents create own" on public.properties
  for insert with check (agent_id = auth.uid() and public.is_agent() and public.is_active_user());
drop policy if exists "properties: agents update own" on public.properties;
create policy "properties: agents update own" on public.properties
  for update using (agent_id = auth.uid())
  with check (agent_id = auth.uid() and public.is_active_user());

drop policy if exists "property_images: agents manage own" on public.property_images;
create policy "property_images: agents manage own" on public.property_images
  for all using (public.owns_property(property_id) and public.is_active_user())
  with check (public.owns_property(property_id) and public.is_active_user());

drop policy if exists "favourites: own" on public.favourites;
create policy "favourites: read own" on public.favourites
  for select using (user_id = auth.uid());
create policy "favourites: add own" on public.favourites
  for insert with check (user_id = auth.uid() and public.is_active_user());
create policy "favourites: remove own" on public.favourites
  for delete using (user_id = auth.uid());

drop policy if exists "verification: agent creates own" on public.verification_applications;
create policy "verification: agent creates own" on public.verification_applications
  for insert with check (agent_id = auth.uid() and public.is_agent() and public.is_active_user());
drop policy if exists "verification: agent edits own" on public.verification_applications;
create policy "verification: agent edits own" on public.verification_applications
  for update using (agent_id = auth.uid() and status in ('draft', 'rejected'))
  with check (agent_id = auth.uid() and public.is_active_user());

-- Listings that leave 'published' stop being featured. Named to run after
-- properties_rules (triggers fire in name order).
create or replace function public.unfeature_unpublished()
returns trigger language plpgsql as $$
begin
  if new.status <> 'published' then
    new.is_featured := false;
  end if;
  return new;
end $$;

create trigger properties_zz_unfeature before insert or update on public.properties
  for each row execute function public.unfeature_unpublished();

-- -----------------------------------------------------------------------------
-- 2. Notifications (created by triggers and trusted functions only)
-- -----------------------------------------------------------------------------
create table public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  type        public.notification_type not null,
  title       text not null check (char_length(title) between 1 and 200),
  body        text not null default '' check (char_length(body) <= 1000),
  -- Internal app path only, e.g. '/chat/<id>'. The app also refuses
  -- anything that isn't a relative path.
  route       text check (route is null or route ~ '^/[A-Za-z0-9/_?=&.-]*$'),
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);

create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index notifications_unread_idx on public.notifications (user_id) where read_at is null;

alter table public.notifications enable row level security;

create policy "notifications: read own" on public.notifications
  for select using (user_id = auth.uid());
-- No insert/update/delete policies: rows come from triggers, and marking
-- read goes through mark_notifications_read().

create or replace function public.notify(
  p_user uuid, p_type public.notification_type, p_title text,
  p_body text default '', p_route text default null
) returns void language plpgsql security definer set search_path = public as $$
begin
  if p_user is null then
    return;
  end if;
  insert into public.notifications (user_id, type, title, body, route)
  values (p_user, p_type, left(p_title, 200), left(coalesce(p_body, ''), 1000), p_route);
end $$;

-- Only triggers and other trusted functions may create notifications.
revoke execute on function public.notify(uuid, public.notification_type, text, text, text)
  from public, anon, authenticated;

create or replace function public.mark_notifications_read(p_ids uuid[] default null)
returns integer language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  if auth.uid() is null then
    raise exception 'Sign in first.' using errcode = '42501';
  end if;
  update public.notifications
     set read_at = now()
   where user_id = auth.uid()
     and read_at is null
     and (p_ids is null or id = any (p_ids));
  get diagnostics n = row_count;
  return n;
end $$;

revoke execute on function public.mark_notifications_read(uuid[]) from public, anon;
grant execute on function public.mark_notifications_read(uuid[]) to authenticated;

-- Device tokens for push notifications (FCM/APNs). Clients register their
-- own tokens; a server-side sender (Edge Function, service role) reads them.
create table public.device_tokens (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  token       text not null unique check (char_length(token) between 10 and 4096),
  platform    text not null check (platform in ('android', 'ios', 'web')),
  created_at  timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);

create index device_tokens_user_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

create policy "device_tokens: own" on public.device_tokens
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- -----------------------------------------------------------------------------
-- 3. Conversations and messages (replace enquiries)
-- -----------------------------------------------------------------------------
create table public.conversations (
  id                  uuid primary key default gen_random_uuid(),
  property_id         uuid references public.properties (id) on delete set null,
  customer_id         uuid not null references auth.users (id) on delete cascade,
  agent_id            uuid not null references public.agent_profiles (id) on delete cascade,
  -- Display snapshot, filled by start_conversation().
  customer_name       text not null default '',
  agent_name          text not null default '',
  agent_avatar_url    text,
  property_title      text,
  property_image_url  text,
  -- Maintained by the messages trigger.
  last_message        text,
  last_message_at     timestamptz,
  last_sender_id      uuid,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  constraint conversations_two_people check (customer_id <> agent_id),
  constraint conversations_thread_key unique nulls not distinct (customer_id, agent_id, property_id)
);

create index conversations_customer_idx on public.conversations (customer_id, last_message_at desc nulls last);
create index conversations_agent_idx on public.conversations (agent_id, last_message_at desc nulls last);

create table public.messages (
  id               uuid primary key default gen_random_uuid(),
  conversation_id  uuid not null references public.conversations (id) on delete cascade,
  sender_id        uuid not null references auth.users (id) on delete cascade,
  body             text not null check (char_length(btrim(body)) between 1 and 2000),
  created_at       timestamptz not null default now(),
  read_at          timestamptz
);

create index messages_conversation_idx on public.messages (conversation_id, created_at);
create index messages_unread_idx on public.messages (conversation_id, sender_id) where read_at is null;

create or replace function public.is_conversation_participant(c_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.conversations
     where id = c_id and auth.uid() in (customer_id, agent_id)
  )
$$;

alter table public.conversations enable row level security;
alter table public.messages enable row level security;

-- Participants only — not even admins read private conversations.
create policy "conversations: participants read" on public.conversations
  for select using (auth.uid() in (customer_id, agent_id));
-- No insert/update/delete policies: start_conversation() creates them and
-- the messages trigger keeps the summary fields current.

create policy "messages: participants read" on public.messages
  for select using (public.is_conversation_participant(conversation_id));
create policy "messages: participants send" on public.messages
  for insert with check (
    sender_id = auth.uid()
    and public.is_conversation_participant(conversation_id)
    and public.is_active_user()
  );
-- No update/delete policies: messages are immutable; read receipts go
-- through mark_conversation_read().

-- Move existing enquiries into conversations, keeping their timestamps.
-- (Runs before the message triggers exist, so nobody is re-notified.)
insert into public.conversations (property_id, customer_id, agent_id, customer_name, agent_name,
                                  agent_avatar_url, property_title, created_at)
select e.property_id, e.customer_id, e.agent_id,
       max(e.customer_name), coalesce(max(a.full_name), ''), max(a.avatar_url),
       max(e.property_title), min(e.created_at)
  from public.enquiries e
  left join public.agent_profiles a on a.id = e.agent_id
 where e.customer_id <> e.agent_id
 group by e.property_id, e.customer_id, e.agent_id
on conflict on constraint conversations_thread_key do nothing;

insert into public.messages (conversation_id, sender_id, body, created_at)
select c.id, e.customer_id, left(btrim(e.message), 2000), e.created_at
  from public.enquiries e
  join public.conversations c
    on c.customer_id = e.customer_id and c.agent_id = e.agent_id
   and c.property_id is not distinct from e.property_id;

update public.conversations c
   set last_message = left(m.body, 200), last_message_at = m.created_at, last_sender_id = m.sender_id
  from (
    select distinct on (conversation_id) conversation_id, body, created_at, sender_id
      from public.messages
     order by conversation_id, created_at desc
  ) m
 where m.conversation_id = c.id;

drop table public.enquiries;

-- New messages: server time, trimmed, unread.
create or replace function public.prepare_message()
returns trigger language plpgsql as $$
begin
  new.body := btrim(new.body);
  new.created_at := now();
  new.read_at := null;
  return new;
end $$;

create trigger messages_prepare before insert on public.messages
  for each row execute function public.prepare_message();

-- After a message: update the conversation summary and notify the other side.
create or replace function public.after_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  c public.conversations;
  recipient uuid;
  sender_name text;
begin
  update public.conversations
     set last_message = left(new.body, 200),
         last_message_at = new.created_at,
         last_sender_id = new.sender_id,
         updated_at = now()
   where id = new.conversation_id
  returning * into c;

  if new.sender_id = c.agent_id then
    recipient := c.customer_id;
    sender_name := c.agent_name;
  else
    recipient := c.agent_id;
    sender_name := c.customer_name;
  end if;

  perform public.notify(
    recipient, 'message', 'New message from ' || coalesce(nullif(sender_name, ''), 'Landora user'),
    left(new.body, 140), '/chat/' || new.conversation_id
  );
  return new;
end $$;

create trigger messages_after_insert after insert on public.messages
  for each row execute function public.after_message();

-- Open (or reuse) the caller's conversation about a published listing and
-- post the first/next message. The agent, names and listing details come
-- from the database, never from the client.
create or replace function public.start_conversation(p_property_id uuid, p_body text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  p public.properties;
  a public.agent_profiles;
  customer_name text;
  conv uuid;
  body text := btrim(coalesce(p_body, ''));
begin
  if uid is null then
    raise exception 'Sign in to message an agent.' using errcode = '42501';
  end if;
  if not public.is_active_user() then
    raise exception 'Your account is suspended.' using errcode = '42501';
  end if;
  if char_length(body) not between 1 and 2000 then
    raise exception 'Messages must be between 1 and 2000 characters.' using errcode = '22023';
  end if;

  select * into p from public.properties where id = p_property_id and status = 'published';
  if p.id is null then
    raise exception 'This listing is no longer available.' using errcode = 'P0002';
  end if;
  if p.agent_id = uid then
    raise exception 'You can’t message yourself about your own listing.' using errcode = '22023';
  end if;

  select * into a from public.agent_profiles where id = p.agent_id;
  select full_name into customer_name from public.profiles where id = uid;

  insert into public.conversations (
    property_id, customer_id, agent_id, customer_name, agent_name, agent_avatar_url,
    property_title, property_image_url
  ) values (
    p.id, uid, p.agent_id, coalesce(customer_name, ''), coalesce(a.full_name, ''), a.avatar_url,
    p.title,
    (select url from public.property_images where property_id = p.id
      order by is_cover desc, position limit 1)
  )
  on conflict on constraint conversations_thread_key
  do update set property_title = excluded.property_title,
                property_image_url = excluded.property_image_url,
                agent_name = excluded.agent_name,
                agent_avatar_url = excluded.agent_avatar_url,
                updated_at = now()
  returning id into conv;

  insert into public.messages (conversation_id, sender_id, body) values (conv, uid, body);
  return conv;
end $$;

revoke execute on function public.start_conversation(uuid, text) from public, anon;
grant execute on function public.start_conversation(uuid, text) to authenticated;

-- Marks the other participant's messages as read.
create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns integer language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  if not public.is_conversation_participant(p_conversation_id) then
    raise exception 'Conversation not found.' using errcode = 'P0002';
  end if;
  update public.messages
     set read_at = now()
   where conversation_id = p_conversation_id
     and sender_id <> auth.uid()
     and read_at is null;
  get diagnostics n = row_count;
  return n;
end $$;

revoke execute on function public.mark_conversation_read(uuid) from public, anon;
grant execute on function public.mark_conversation_read(uuid) to authenticated;

-- The inbox: the caller's conversations with their unread count. Runs with
-- the caller's permissions, so RLS limits it to their own conversations.
create view public.conversation_summaries with (security_invoker = true) as
select c.*,
       (select count(*)::integer
          from public.messages m
         where m.conversation_id = c.id
           and m.sender_id <> auth.uid()
           and m.read_at is null) as unread_count
  from public.conversations c;

grant select on public.conversation_summaries to authenticated;
revoke select on public.conversation_summaries from anon;

-- -----------------------------------------------------------------------------
-- 4. Platform settings (single row)
-- -----------------------------------------------------------------------------
create table public.platform_settings (
  id                   smallint primary key default 1 check (id = 1),
  support_email        text not null default '' check (char_length(support_email) <= 200),
  support_phone        text not null default '' check (char_length(support_phone) <= 40),
  announcement         text not null default '' check (char_length(announcement) <= 200),
  inspections_enabled  boolean not null default true,
  updated_at           timestamptz not null default now(),
  updated_by           uuid references auth.users (id) on delete set null
);

insert into public.platform_settings (id) values (1) on conflict (id) do nothing;

create or replace function public.stamp_settings()
returns trigger language plpgsql as $$
begin
  new.id := 1;
  new.updated_at := now();
  new.updated_by := auth.uid();
  return new;
end $$;

create trigger platform_settings_stamp before update on public.platform_settings
  for each row execute function public.stamp_settings();

alter table public.platform_settings enable row level security;

create policy "settings: public read" on public.platform_settings
  for select using (true);
create policy "settings: admins update" on public.platform_settings
  for update using (public.is_admin()) with check (public.is_admin());

-- -----------------------------------------------------------------------------
-- 5. Inspections
-- -----------------------------------------------------------------------------
alter table public.inspections
  add column proposed_for timestamptz,
  add column response_note text check (char_length(response_note) <= 500);
alter table public.inspections alter column status set default 'pending';

-- One active request per customer and listing.
create unique index inspections_one_active_per_customer
  on public.inspections (customer_id, property_id)
  where status in ('pending', 'accepted', 'rescheduled');
-- No two active bookings in the same slot.
create unique index inspections_one_booking_per_slot
  on public.inspections (property_id, scheduled_for)
  where status in ('pending', 'accepted');
create index inspections_property_slot_idx on public.inspections (property_id, scheduled_for);

-- Slot rules (mirror InspectionRules in the app): on the hour, 09:00–17:00
-- Lagos time, at least 2 hours ahead, at most 60 days ahead.
create or replace function public.inspection_slot_error(t timestamptz)
returns text language sql stable as $$
  select case
    when t is null then 'Choose a time.'
    when date_trunc('hour', t) <> t
      or extract(hour from t at time zone 'Africa/Lagos') not between 9 and 17
      then 'Choose one of the time slots between 9 AM and 5 PM.'
    when t < now() + interval '2 hours' then 'Choose a time at least 2 hours from now.'
    when t >= date_trunc('day', now() at time zone 'Africa/Lagos') at time zone 'Africa/Lagos'
              + interval '61 days'
      then 'Choose a date within the next 60 days.'
  end
$$;

-- Whether another active inspection for this listing holds slot t.
create or replace function public.inspection_slot_taken(p_property uuid, t timestamptz, p_except uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.inspections i
     where i.property_id = p_property
       and i.id is distinct from p_except
       and (
         (i.status in ('pending', 'accepted') and i.scheduled_for = t)
         or (i.status = 'rescheduled' and i.proposed_for = t)
       )
  )
$$;

-- Booked times for a published listing (no personal details).
create or replace function public.inspection_booked_slots(p_property_id uuid)
returns setof timestamptz language sql stable security definer set search_path = public as $$
  select case when i.status = 'rescheduled' then i.proposed_for else i.scheduled_for end
    from public.inspections i
    join public.properties p on p.id = i.property_id and p.status = 'published'
   where i.property_id = p_property_id
     and i.status in ('pending', 'accepted', 'rescheduled')
     and coalesce(case when i.status = 'rescheduled' then i.proposed_for end, i.scheduled_for) >= now()
$$;

revoke execute on function public.inspection_booked_slots(uuid) from public;
grant execute on function public.inspection_booked_slots(uuid) to anon, authenticated;

drop trigger if exists inspections_prepare on public.inspections;
drop function if exists public.prepare_engagement();

-- New requests: agent and title come from the listing; status is always
-- pending; the slot must be valid and free.
create or replace function public.prepare_inspection()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  p public.properties;
  err text;
begin
  if not coalesce((select inspections_enabled from public.platform_settings where id = 1), true) then
    raise exception 'Inspection bookings are paused at the moment.';
  end if;
  select * into p from public.properties where id = new.property_id;
  if p.id is null or p.status <> 'published' then
    raise exception 'This listing is no longer available.';
  end if;
  if p.agent_id = new.customer_id then
    raise exception 'You can’t book an inspection of your own listing.';
  end if;
  err := public.inspection_slot_error(new.scheduled_for);
  if err is not null then
    raise exception '%', err;
  end if;
  if public.inspection_slot_taken(p.id, new.scheduled_for, null) then
    raise exception 'That time has just been booked. Choose another slot.';
  end if;
  if char_length(btrim(coalesce(new.customer_phone, ''))) < 7 then
    raise exception 'Add a phone number so the agent can reach you.';
  end if;
  new.agent_id := p.agent_id;
  new.property_title := p.title;
  new.customer_name := coalesce(
    nullif(btrim(new.customer_name), ''),
    (select full_name from public.profiles where id = new.customer_id), '');
  new.status := 'pending';
  new.proposed_for := null;
  new.response_note := null;
  new.created_at := now();
  new.updated_at := now();
  return new;
end $$;

create trigger inspections_prepare before insert on public.inspections
  for each row execute function public.prepare_inspection();

-- Status changes by the agent or the customer (mirror InspectionRules).
create or replace function public.enforce_inspection_update()
returns trigger language plpgsql as $$
declare
  actor text;
  shown timestamptz := case when old.status = 'rescheduled' then old.proposed_for else old.scheduled_for end;
  err text;
begin
  if public.is_server() then
    new.updated_at := now();
    return new;
  end if;

  if auth.uid() = old.agent_id then
    actor := 'agent';
  elsif auth.uid() = old.customer_id then
    actor := 'customer';
  else
    raise exception 'Only the customer and the agent can change this inspection.';
  end if;

  if (new.property_id, new.agent_id, new.customer_id, new.customer_name, new.customer_phone,
      new.note, new.property_title, new.created_at)
     is distinct from
     (old.property_id, old.agent_id, old.customer_id, old.customer_name, old.customer_phone,
      old.note, old.property_title, old.created_at) then
    raise exception 'Only the inspection status can be changed.';
  end if;

  if new.status = old.status then
    raise exception 'Nothing to change.';
  end if;

  if actor = 'agent' and not ((old.status::text, new.status::text) in (
      ('pending', 'accepted'), ('pending', 'declined'), ('pending', 'rescheduled'),
      ('accepted', 'rescheduled'), ('accepted', 'completed'), ('accepted', 'cancelled'),
      ('rescheduled', 'cancelled'))) then
    raise exception 'This inspection can’t be moved from % to %.', old.status, new.status;
  end if;
  if actor = 'customer' and not ((old.status::text, new.status::text) in (
      ('pending', 'cancelled'), ('accepted', 'cancelled'),
      ('rescheduled', 'accepted'), ('rescheduled', 'cancelled'))) then
    raise exception 'This inspection can’t be moved from % to %.', old.status, new.status;
  end if;

  -- Time-based rules.
  if actor = 'agent' and new.status = 'completed' and shown > now() then
    raise exception 'You can mark an inspection completed once its time has passed.';
  end if;
  if actor = 'agent' and new.status = 'accepted' and shown <= now() then
    raise exception 'This time has already passed. Suggest a new time instead.';
  end if;
  if actor = 'customer' and new.status = 'cancelled' and shown <= now() then
    raise exception 'Past inspections can’t be cancelled.';
  end if;

  -- Rescheduling: the agent proposes a valid, free time.
  if new.status = 'rescheduled' then
    err := public.inspection_slot_error(new.proposed_for);
    if err is not null then
      raise exception '%', err;
    end if;
    if new.proposed_for = old.scheduled_for then
      raise exception 'Choose a different time from the current one.';
    end if;
    if public.inspection_slot_taken(old.property_id, new.proposed_for, old.id) then
      raise exception 'That time is already booked. Choose another slot.';
    end if;
    new.scheduled_for := old.scheduled_for;
  elsif old.status = 'rescheduled' and new.status = 'accepted' then
    -- The customer accepts the proposed time.
    if old.proposed_for is null or old.proposed_for <= now() then
      raise exception 'The proposed time has passed. Ask the agent for another time.';
    end if;
    if public.inspection_slot_taken(old.property_id, old.proposed_for, old.id) then
      raise exception 'That time has just been booked. Ask the agent for another time.';
    end if;
    new.scheduled_for := old.proposed_for;
    new.proposed_for := null;
  else
    new.scheduled_for := old.scheduled_for;
    new.proposed_for := null;
  end if;

  -- Only the agent writes a response note, and only with a status change.
  if actor = 'customer' then
    if new.status = 'cancelled' then
      new.response_note := coalesce(nullif(btrim(new.response_note), ''), old.response_note);
    else
      new.response_note := old.response_note;
    end if;
  end if;

  new.updated_at := now();
  return new;
end $$;

drop policy if exists "inspections: participants read" on public.inspections;
drop policy if exists "inspections: customers request" on public.inspections;
drop policy if exists "inspections: participants update" on public.inspections;

-- Participants only.
create policy "inspections: participants read" on public.inspections
  for select using (auth.uid() in (customer_id, agent_id));
create policy "inspections: customers request" on public.inspections
  for insert with check (customer_id = auth.uid() and public.is_active_user());
create policy "inspections: participants update" on public.inspections
  for update using (auth.uid() in (customer_id, agent_id))
  with check (auth.uid() in (customer_id, agent_id) and public.is_active_user());

create or replace function public.after_inspection_change()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  label text;
  title text := coalesce(new.property_title, 'a property');
begin
  if tg_op = 'INSERT' then
    perform public.notify(new.agent_id, 'inspection',
      new.customer_name || ' requested an inspection', title, '/agent/inspections');
    return new;
  end if;
  if new.status is not distinct from old.status then
    return new;
  end if;
  label := case new.status
    when 'accepted' then 'accepted'
    when 'declined' then 'declined'
    when 'rescheduled' then 'has a new proposed time'
    when 'completed' then 'was marked completed'
    when 'cancelled' then 'was cancelled'
    else new.status::text end;
  -- Tell whoever didn't make the change.
  if auth.uid() is distinct from new.customer_id then
    perform public.notify(new.customer_id, 'inspection',
      'Your inspection ' || label, title, '/account/inspections');
  end if;
  if auth.uid() is distinct from new.agent_id then
    perform public.notify(new.agent_id, 'inspection',
      'Inspection with ' || new.customer_name || ' ' || label, title, '/agent/inspections');
  end if;
  return new;
end $$;

create trigger inspections_notify after insert or update of status on public.inspections
  for each row execute function public.after_inspection_change();

-- -----------------------------------------------------------------------------
-- 6. Subscriptions and payments (no payment provider yet)
-- -----------------------------------------------------------------------------
alter table public.agent_subscriptions rename to subscriptions;
alter index public.agent_subscriptions_agent_idx rename to subscriptions_agent_idx;
alter trigger agent_subscriptions_updated_at on public.subscriptions rename to subscriptions_updated_at;

-- At most one open (awaiting payment or active) subscription per agent.
create unique index subscriptions_one_open_per_agent on public.subscriptions (agent_id)
  where status in ('pending_payment', 'active');

-- Verified payments, written only by the service role (the future Paystack
-- webhook, after verifying the transaction with Paystack's API).
create table public.subscription_payments (
  id                  uuid primary key default gen_random_uuid(),
  subscription_id     uuid not null references public.subscriptions (id) on delete cascade,
  provider            text not null default 'paystack' check (provider in ('paystack')),
  provider_reference  text not null unique,
  amount              numeric(12, 2) not null check (amount > 0),
  currency            text not null default 'NGN' check (currency in ('NGN', 'USD')),
  status              public.payment_status not null default 'pending',
  verified_at         timestamptz,
  period_start        timestamptz,
  period_end          timestamptz,
  raw                 jsonb,
  created_at          timestamptz not null default now(),
  constraint payments_verified_success check (status <> 'succeeded' or verified_at is not null)
);

create index subscription_payments_subscription_idx on public.subscription_payments (subscription_id, created_at desc);

alter table public.subscription_payments enable row level security;

create policy "payments: agent reads own" on public.subscription_payments
  for select using (
    public.is_admin() or exists (
      select 1 from public.subscriptions s where s.id = subscription_id and s.agent_id = auth.uid()
    )
  );
-- No insert/update/delete policies: service role only.

create or replace function public.enforce_subscription_rules()
returns trigger language plpgsql as $$
begin
  -- Nobody — admins and the service role included — can activate a
  -- subscription without a verified, successful payment.
  if new.status = 'active' and (tg_op = 'INSERT' or old.status is distinct from 'active') then
    if tg_op = 'INSERT' or not exists (
      select 1 from public.subscription_payments p
       where p.subscription_id = new.id and p.status = 'succeeded' and p.verified_at is not null
    ) then
      raise exception 'A subscription becomes active only after a verified payment.';
    end if;
  end if;

  if not public.is_server() then
    -- Admins may only change the status, and never to 'active'.
    if tg_op = 'INSERT' then
      if new.status not in ('pending_payment') then
        raise exception 'New subscriptions start awaiting payment.';
      end if;
      new.current_period_start := null;
      new.current_period_end := null;
    else
      new.id := old.id;
      new.agent_id := old.agent_id;
      new.plan_id := old.plan_id;
      new.current_period_start := old.current_period_start;
      new.current_period_end := old.current_period_end;
      new.created_at := old.created_at;
    end if;
  end if;
  return new;
end $$;

create trigger subscriptions_rules before insert or update on public.subscriptions
  for each row execute function public.enforce_subscription_rules();

drop policy if exists "subscriptions: agent reads own" on public.subscriptions;
drop policy if exists "subscriptions: admins manage" on public.subscriptions;
create policy "subscriptions: agent reads own" on public.subscriptions
  for select using (agent_id = auth.uid() or public.is_admin());
create policy "subscriptions: admins update" on public.subscriptions
  for update using (public.is_admin()) with check (public.is_admin());

-- Approval opens a subscription awaiting payment (renamed table).
create or replace function public.apply_verification_outcome()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'approved' and old.status is distinct from 'approved' then
    update public.agent_profiles
       set is_verified = true, verified_at = now()
     where id = new.agent_id;
    if new.plan_id is not null and not exists (
      select 1 from public.subscriptions
       where agent_id = new.agent_id and status in ('pending_payment', 'active')
    ) then
      insert into public.subscriptions (agent_id, plan_id, status)
      values (new.agent_id, new.plan_id, 'pending_payment');
    end if;
  end if;
  return new;
end $$;

create or replace function public.after_subscription_change()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' and new.status is not distinct from old.status then
    return new;
  end if;
  perform public.notify(new.agent_id, 'subscription',
    case new.status
      when 'pending_payment' then 'Your subscription is awaiting payment'
      when 'active' then 'Your subscription is active'
      when 'expired' then 'Your subscription has expired'
      when 'cancelled' then 'Your subscription was cancelled'
      else 'Your subscription was updated' end,
    '', '/agent/verification');
  return new;
end $$;

create trigger subscriptions_notify after insert or update of status on public.subscriptions
  for each row execute function public.after_subscription_change();

-- -----------------------------------------------------------------------------
-- 7. Listing and verification notifications
-- -----------------------------------------------------------------------------
create or replace function public.after_listing_status()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status is not distinct from old.status then
    return new;
  end if;
  if new.status = 'published' then
    perform public.notify(new.agent_id, 'listing', 'Your listing is live', new.title, '/agent/listings');
  elsif new.status = 'rejected' then
    perform public.notify(new.agent_id, 'listing', 'Changes needed on your listing',
      new.title || coalesce(': ' || new.rejection_reason, ''), '/agent/listings');
  elsif new.status = 'archived' and public.is_admin() then
    perform public.notify(new.agent_id, 'listing', 'Your listing was archived', new.title, '/agent/listings');
  end if;
  return new;
end $$;

create trigger properties_notify after update of status on public.properties
  for each row execute function public.after_listing_status();

create or replace function public.after_verification_status()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status is not distinct from old.status then
    return new;
  end if;
  if new.status = 'approved' then
    perform public.notify(new.agent_id, 'verification', 'You’re verified',
      'Your verified badge now shows on your profile and listings.', '/agent/verification');
  elsif new.status = 'rejected' then
    perform public.notify(new.agent_id, 'verification', 'Changes requested on your verification',
      coalesce(new.review_note, ''), '/agent/verification');
  elsif new.status = 'under_review' then
    perform public.notify(new.agent_id, 'verification', 'Your verification is being reviewed',
      '', '/agent/verification');
  end if;
  return new;
end $$;

create trigger verification_notify after update of status on public.verification_applications
  for each row execute function public.after_verification_status();

-- -----------------------------------------------------------------------------
-- 8. Amenities catalogue and property_amenities
-- -----------------------------------------------------------------------------
create table public.amenities (
  id          text primary key check (id ~ '^[a-z0-9_]{2,40}$'),
  label       text not null check (char_length(label) between 2 and 60),
  created_at  timestamptz not null default now()
);

-- Matches Amenities.all in the app (ids are stable once used).
insert into public.amenities (id, label) values
  ('power_247', '24/7 power'), ('generator', 'Backup generator'),
  ('inverter_solar', 'Inverter / solar'), ('borehole', 'Borehole / water supply'),
  ('prepaid_meter', 'Prepaid meter'), ('wifi', 'Wi-Fi'),
  ('air_conditioning', 'Air conditioning'), ('gated_estate', 'Gated estate'),
  ('security_247', '24/7 security'), ('cctv', 'CCTV'), ('fenced', 'Fenced'),
  ('fitted_kitchen', 'Fitted kitchen'), ('furnished', 'Furnished'), ('serviced', 'Serviced'),
  ('pool', 'Swimming pool'), ('gym', 'Gym'), ('balcony', 'Balcony'),
  ('boys_quarters', 'Boys’ quarters'), ('ensuite', 'All rooms en suite'),
  ('pet_friendly', 'Pet friendly'), ('parking', 'Dedicated parking'), ('elevator', 'Elevator'),
  ('tarred_road', 'Tarred road access'), ('drainage', 'Good drainage'),
  ('c_of_o', 'Certificate of Occupancy'), ('governors_consent', 'Governor’s consent'),
  ('dry_land', 'Dry land'), ('loading_bay', 'Loading bay'),
  ('conference_room', 'Conference room'), ('reception', 'Reception area'),
  ('high_ceiling', 'High ceiling')
on conflict (id) do nothing;

create table public.property_amenities (
  property_id  uuid not null references public.properties (id) on delete cascade,
  amenity_id   text not null references public.amenities (id),
  primary key (property_id, amenity_id)
);

create index property_amenities_amenity_idx on public.property_amenities (amenity_id);

alter table public.amenities enable row level security;
alter table public.property_amenities enable row level security;

create policy "amenities: public read" on public.amenities for select using (true);
create policy "amenities: admins manage" on public.amenities
  for all using (public.is_admin()) with check (public.is_admin());

create policy "property_amenities: read with listing" on public.property_amenities
  for select using (
    exists (
      select 1 from public.properties p
       where p.id = property_id
         and (p.status = 'published' or p.agent_id = auth.uid() or public.is_admin())
    )
  );
-- Written only by the sync trigger below.

-- properties.amenities (text[]) stays the app's source; this keeps the
-- relational table in step and rejects unknown amenity ids (foreign key).
create or replace function public.sync_property_amenities()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' and new.amenities is not distinct from old.amenities then
    return new;
  end if;
  delete from public.property_amenities
   where property_id = new.id and amenity_id <> all (new.amenities);
  insert into public.property_amenities (property_id, amenity_id)
  select new.id, a from unnest(new.amenities) a
  on conflict do nothing;
  return new;
end $$;

create trigger properties_sync_amenities after insert or update of amenities on public.properties
  for each row execute function public.sync_property_amenities();

-- Back-fill (unknown legacy ids are skipped rather than failing the migration).
insert into public.property_amenities (property_id, amenity_id)
select p.id, a
  from public.properties p, unnest(p.amenities) a
 where exists (select 1 from public.amenities x where x.id = a)
on conflict do nothing;

-- -----------------------------------------------------------------------------
-- 9. Advertisements
-- -----------------------------------------------------------------------------
create table public.advertisements (
  id          uuid primary key default gen_random_uuid(),
  title       text not null check (char_length(btrim(title)) between 3 and 80),
  body        text not null default '' check (char_length(body) <= 200),
  image_url   text check (image_url is null or image_url ~ '^https://[^\s]+$'),
  target_url  text check (target_url is null or target_url ~ '^https://[^\s]+$'),
  placement   public.ad_placement not null,
  starts_at   timestamptz not null,
  ends_at     timestamptz not null,
  is_active   boolean not null default false,
  created_by  uuid references auth.users (id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  constraint advertisements_dates check (ends_at > starts_at)
);

create index advertisements_live_idx on public.advertisements (placement, is_active, starts_at, ends_at);

create trigger advertisements_updated_at before update on public.advertisements
  for each row execute function public.set_updated_at();

alter table public.advertisements enable row level security;

-- Everyone sees live ads; admins see and manage all.
create policy "ads: public reads live" on public.advertisements
  for select using ((is_active and now() >= starts_at and now() < ends_at) or public.is_admin());
create policy "ads: admins insert" on public.advertisements
  for insert with check (public.is_admin());
create policy "ads: admins update" on public.advertisements
  for update using (public.is_admin()) with check (public.is_admin());
create policy "ads: admins delete" on public.advertisements
  for delete using (public.is_admin());

-- -----------------------------------------------------------------------------
-- 10. Admin audit log
-- -----------------------------------------------------------------------------
create table public.admin_audit_log (
  id            bigint generated always as identity primary key,
  actor_id      uuid references auth.users (id) on delete set null,
  action        text not null,
  target_table  text not null,
  target_id     text,
  details       jsonb not null default '{}',
  created_at    timestamptz not null default now()
);

create index admin_audit_log_created_idx on public.admin_audit_log (created_at desc);

alter table public.admin_audit_log enable row level security;

create policy "audit: admins read" on public.admin_audit_log
  for select using (public.is_admin());
-- Written by triggers and the admin-users Edge Function only.

create or replace function public.audit_admin_change()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  row_id text;
begin
  if not public.is_admin() then
    return coalesce(new, old);
  end if;
  row_id := coalesce(to_jsonb(new) ->> 'id', to_jsonb(old) ->> 'id', to_jsonb(new) ->> 'agent_id');
  insert into public.admin_audit_log (actor_id, action, target_table, target_id, details)
  values (
    auth.uid(), lower(tg_op), tg_table_name, row_id,
    jsonb_build_object(
      'status', to_jsonb(new) ->> 'status',
      'previous_status', to_jsonb(old) ->> 'status'
    )
  );
  return coalesce(new, old);
end $$;

create trigger properties_audit after update on public.properties
  for each row execute function public.audit_admin_change();
create trigger verification_audit after update on public.verification_applications
  for each row execute function public.audit_admin_change();
create trigger subscriptions_audit after insert or update on public.subscriptions
  for each row execute function public.audit_admin_change();
create trigger advertisements_audit after insert or update or delete on public.advertisements
  for each row execute function public.audit_admin_change();
create trigger plans_audit after insert or update or delete on public.subscription_plans
  for each row execute function public.audit_admin_change();
create trigger settings_audit after update on public.platform_settings
  for each row execute function public.audit_admin_change();

-- -----------------------------------------------------------------------------
-- 11. Admin functions (refuse non-admins)
-- -----------------------------------------------------------------------------
create or replace function public.require_admin()
returns void language plpgsql stable as $$
begin
  if not public.is_admin() then
    raise exception 'Only Landora administrators can do this.' using errcode = '42501';
  end if;
end $$;

create or replace function public.admin_dashboard()
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare
  result jsonb;
begin
  perform public.require_admin();
  select jsonb_build_object(
    'total_users', (select count(*) from public.profiles),
    'customers', (select count(*) from public.profiles where role = 'customer'),
    'agents', (select count(*) from public.profiles where role = 'agent'),
    'verified_agents', (select count(*) from public.agent_profiles where is_verified),
    'suspended_users', (select count(*) from public.profiles where suspended_at is not null),
    'total_properties', (select count(*) from public.properties),
    'published_properties', (select count(*) from public.properties where status = 'published'),
    'pending_properties', (select count(*) from public.properties where status = 'pending_review'),
    'pending_verifications', (select count(*) from public.verification_applications
                                where status in ('submitted', 'under_review')),
    'active_subscriptions', (select count(*) from public.subscriptions where status = 'active'),
    'awaiting_payment', (select count(*) from public.subscriptions where status = 'pending_payment'),
    'recent', coalesce((
      select jsonb_agg(jsonb_build_object(
               'kind', r.kind, 'at', r.occurred_at, 'title', r.title, 'subtitle', r.subtitle
             ) order by r.occurred_at desc)
        from (
          (select 'signup'::text as kind, created_at as occurred_at,
                  coalesce(nullif(full_name, ''), 'A new user') || ' joined as ' || role::text as title,
                  coalesce(email, '') as subtitle
             from public.profiles where role <> 'admin' order by created_at desc limit 10)
          union all
          (select 'listing', updated_at, 'Listing submitted for review', title
             from public.properties where status = 'pending_review' order by updated_at desc limit 10)
          union all
          (select 'verification', submitted_at, 'Verification application from ' || legal_name, status::text
             from public.verification_applications where submitted_at is not null
            order by submitted_at desc limit 10)
          union all
          (select 'subscription', s.created_at, 'Subscription opened for ' || coalesce(a.full_name, 'an agent'),
                  s.status::text
             from public.subscriptions s left join public.agent_profiles a on a.id = s.agent_id
            order by s.created_at desc limit 10)
          order by occurred_at desc
          limit 10
        ) r
    ), '[]'::jsonb)
  ) into result;
  return result;
end $$;

create or replace function public.admin_reports()
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare
  result jsonb;
begin
  perform public.require_admin();
  select jsonb_build_object(
    'growth', (
      select jsonb_agg(jsonb_build_object(
               'month', to_char(m, 'YYYY-MM-DD'),
               'customers', (select count(*) from public.profiles p
                              where p.role = 'customer' and date_trunc('month', p.created_at) = m),
               'agents', (select count(*) from public.profiles p
                           where p.role = 'agent' and date_trunc('month', p.created_at) = m),
               'listings', (select count(*) from public.properties x
                             where date_trunc('month', x.created_at) = m)
             ) order by m)
        from generate_series(date_trunc('month', now()) - interval '5 months',
                             date_trunc('month', now()), interval '1 month') m
    ),
    'listings_by_status', (
      select coalesce(jsonb_object_agg(status, n), '{}'::jsonb)
        from (select status::text, count(*) n from public.properties group by status) s
    ),
    'listings_by_state', (
      select coalesce(jsonb_agg(jsonb_build_object('state', state, 'count', n) order by n desc), '[]'::jsonb)
        from (select state, count(*) n from public.properties
               where status = 'published' group by state order by count(*) desc limit 10) s
    ),
    'top_agents', (
      select coalesce(jsonb_agg(to_jsonb(t) order by t.score desc), '[]'::jsonb)
        from (
          select a.id as agent_id, a.full_name as name, a.is_verified,
                 (select count(*) from public.properties p where p.agent_id = a.id) as listings,
                 (select count(*) from public.properties p where p.agent_id = a.id and p.status = 'published') as published,
                 (select count(*) from public.conversations c where c.agent_id = a.id) as conversations,
                 (select count(*) from public.inspections i where i.agent_id = a.id) as inspections,
                 (select count(*) from public.properties p where p.agent_id = a.id)
                   + (select count(*) from public.conversations c where c.agent_id = a.id)
                   + (select count(*) from public.inspections i where i.agent_id = a.id) as score
            from public.agent_profiles a
           order by score desc
           limit 10
        ) t
    ),
    'total_conversations', (select count(*) from public.conversations),
    'total_inspections', (select count(*) from public.inspections)
  ) into result;
  return result;
end $$;

-- Removes an agent's verified badge. Granting it only happens through an
-- approved verification application.
create or replace function public.admin_revoke_verification(p_agent_id uuid, p_reason text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public.require_admin();
  if char_length(btrim(coalesce(p_reason, ''))) < 5 then
    raise exception 'Give a reason (at least 5 characters).' using errcode = '22023';
  end if;
  update public.agent_profiles
     set is_verified = false, verified_at = null
   where id = p_agent_id and is_verified;
  if not found then
    raise exception 'This agent isn’t verified.' using errcode = 'P0002';
  end if;
  insert into public.admin_audit_log (actor_id, action, target_table, target_id, details)
  values (auth.uid(), 'revoke_verification', 'agent_profiles', p_agent_id::text,
          jsonb_build_object('reason', btrim(p_reason)));
  perform public.notify(p_agent_id, 'verification', 'Your verified badge was removed',
    btrim(p_reason), '/agent/verification');
end $$;

revoke execute on function public.admin_dashboard() from public, anon;
revoke execute on function public.admin_reports() from public, anon;
revoke execute on function public.admin_revoke_verification(uuid, text) from public, anon;
grant execute on function public.admin_dashboard() to authenticated;
grant execute on function public.admin_reports() to authenticated;
grant execute on function public.admin_revoke_verification(uuid, text) to authenticated;

-- -----------------------------------------------------------------------------
-- 12. Storage
-- -----------------------------------------------------------------------------
-- Listing photos and avatars: JPEG, PNG and WebP only, 10 MB.
update storage.buckets
   set allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'],
       file_size_limit = 10485760
 where id in ('property-images', 'avatars');

-- '<agent id>/<listing id>/<file>': the listing must belong to the caller.
create or replace function public.owns_property_path(p_folder text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.properties where id::text = p_folder and agent_id = auth.uid()
  )
$$;

drop policy if exists "property-images: agents write own folder" on storage.objects;
create policy "property-images: agents write own listing folder" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'property-images'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.owns_property_path((storage.foldername(name))[2])
    and public.is_agent()
    and public.is_active_user()
  );
-- (Delete stays limited to the agent's own folder; there is no update
-- policy, so files can't be overwritten.)

-- Avatars are never overwritten either: each upload gets a new name.
drop policy if exists "avatars: users update own folder" on storage.objects;
drop policy if exists "avatars: users write own folder" on storage.objects;
create policy "avatars: users write own folder" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.is_active_user()
  );

drop policy if exists "verification-documents: owner uploads" on storage.objects;
create policy "verification-documents: owner uploads" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'verification-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.is_agent()
    and public.is_active_user()
  );

-- -----------------------------------------------------------------------------
-- 13. Realtime
-- -----------------------------------------------------------------------------
-- Realtime applies the same RLS policies before delivering changes.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table
      public.conversations, public.messages, public.notifications, public.inspections;
  end if;
end $$;
