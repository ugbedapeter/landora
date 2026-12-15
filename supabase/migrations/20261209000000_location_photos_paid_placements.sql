-- =============================================================================
-- Landora — Part 4: user location, chat photos, paid placements
-- =============================================================================
--
--   1. Profiles carry the location chosen at sign-up (Explore opens on it).
--   2. Chat messages can carry a photo in the private `chat-attachments`
--      bucket, readable only by the conversation's two participants.
--   3. Paid placements, all reviewed before payment:
--        * agents request that a live listing be Featured (home page) or
--          Promoted (first in Explore results) for 1, 2 or 4 weeks;
--        * any user applies for an advert (home banner or Explore).
--      Flow: pending_review → (admin) approved | rejected → (verified
--      payment) active. Prices come from platform_settings, never from the
--      client. Nothing becomes active without a verified payment, which only
--      the `payments` Edge Function (service role) can record.
--   4. `property_listings` view: listings with `featured_now` and
--      `promoted_now`, so Explore can rank live promotions first and paid
--      placements end on time without a scheduled job.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Profile location
-- -----------------------------------------------------------------------------
alter table public.profiles
  add column if not exists state text check (state is null or char_length(state) <= 60),
  add column if not exists city  text check (city is null or char_length(city) <= 80);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  user_role public.user_role := coalesce(new.raw_app_meta_data ->> 'role', 'customer')::public.user_role;
  name  text := coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), '');
  phone text := nullif(trim(new.raw_user_meta_data ->> 'phone'), '');
  st    text := left(nullif(trim(new.raw_user_meta_data ->> 'state'), ''), 60);
  ct    text := left(nullif(trim(new.raw_user_meta_data ->> 'city'), ''), 80);
begin
  insert into public.profiles (id, email, full_name, phone, role, state, city)
  values (new.id, new.email, name, phone, user_role, st, ct)
  on conflict (id) do nothing;

  if user_role = 'agent' then
    insert into public.agent_profiles (id, full_name, email, phone, state, city)
    values (
      new.id,
      case when char_length(name) >= 2 then name else 'Landora agent' end,
      new.email, phone, st, ct
    )
    on conflict (id) do nothing;
  end if;
  return new;
end $$;

-- -----------------------------------------------------------------------------
-- 2. Chat photos
-- -----------------------------------------------------------------------------
alter table public.messages add column if not exists image_path text;

-- A message needs text unless it carries a photo.
alter table public.messages drop constraint if exists messages_body_check;
alter table public.messages add constraint messages_body_or_photo check (
  char_length(body) <= 2000
  and (char_length(btrim(body)) >= 1 or image_path is not null)
);
-- '<conversation id>/<sender id>/<file>'
alter table public.messages add constraint messages_image_path_format check (
  image_path is null
  or image_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/[A-Za-z0-9._-]{1,120}$'
);

create or replace function public.prepare_message()
returns trigger language plpgsql as $$
begin
  new.body := btrim(coalesce(new.body, ''));
  new.created_at := now();
  new.read_at := null;
  -- A photo must sit in this conversation's folder, under the sender.
  if new.image_path is not null and (
    split_part(new.image_path, '/', 1) <> new.conversation_id::text
    or split_part(new.image_path, '/', 2) <> new.sender_id::text
  ) then
    raise exception 'That photo doesn’t belong to this conversation.' using errcode = '42501';
  end if;
  return new;
end $$;

create or replace function public.after_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  c public.conversations;
  recipient uuid;
  sender_name text;
  preview text := case when new.body = '' then '📷 Photo' else new.body end;
begin
  update public.conversations
     set last_message = left(preview, 200),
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
    left(preview, 140), '/chat/' || new.conversation_id
  );
  return new;
end $$;

-- Folder-name check that never fails on a malformed id.
create or replace function public.is_conversation_participant_folder(p_folder text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.conversations
     where id::text = p_folder and auth.uid() in (customer_id, agent_id)
  )
$$;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-attachments', 'chat-attachments', false, 10485760,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

create policy "chat-attachments: participants read" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-attachments'
    and public.is_conversation_participant_folder((storage.foldername(name))[1])
  );
create policy "chat-attachments: participants upload own" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-attachments'
    and public.is_conversation_participant_folder((storage.foldername(name))[1])
    and (storage.foldername(name))[2] = auth.uid()::text
    and public.is_active_user()
  );
-- No update/delete: photos, like messages, are immutable.

-- -----------------------------------------------------------------------------
-- 3. Paid placements
-- -----------------------------------------------------------------------------
create type public.promotion_kind as enum ('featured', 'promoted');
create type public.paid_request_status as enum (
  'pending_review', 'approved', 'rejected', 'active', 'cancelled'
);
create type public.payment_purpose as enum ('listing_promotion', 'advertisement');

-- Weekly prices (₦), set by admins.
alter table public.platform_settings
  add column if not exists featured_price_per_week numeric(12, 2) not null default 5000
    check (featured_price_per_week > 0),
  add column if not exists promoted_price_per_week numeric(12, 2) not null default 10000
    check (promoted_price_per_week > 0),
  add column if not exists ad_price_per_week numeric(12, 2) not null default 15000
    check (ad_price_per_week > 0);

-- Paid placement windows on listings. Agents never set these.
alter table public.properties
  add column if not exists featured_until timestamptz,
  add column if not exists promoted_until timestamptz;

create or replace function public.protect_paid_placement()
returns trigger language plpgsql as $$
begin
  if public.is_privileged() then
    return new;
  end if;
  if tg_op = 'INSERT' then
    new.featured_until := null;
    new.promoted_until := null;
  else
    new.featured_until := old.featured_until;
    new.promoted_until := old.promoted_until;
  end if;
  return new;
end $$;

create trigger properties_paid_placement before insert or update on public.properties
  for each row execute function public.protect_paid_placement();

-- Listings with their live placement flags. Runs with the caller's
-- permissions, so the public still only sees published listings.
create view public.property_listings with (security_invoker = true) as
select p.*,
       (p.is_featured and (p.featured_until is null or p.featured_until > now())) as featured_now,
       (p.promoted_until is not null and p.promoted_until > now()) as promoted_now
  from public.properties p;

grant select on public.property_listings to anon, authenticated;

create index if not exists properties_promoted_idx
  on public.properties (promoted_until desc nulls last) where status = 'published';

-- Listing promotions -----------------------------------------------------------
create table public.listing_promotions (
  id                  uuid primary key default gen_random_uuid(),
  property_id         uuid not null references public.properties (id) on delete cascade,
  agent_id            uuid not null references auth.users (id) on delete cascade,
  kind                public.promotion_kind not null,
  weeks               smallint not null check (weeks in (1, 2, 4)),
  amount              numeric(12, 2) not null check (amount > 0),
  status              public.paid_request_status not null default 'pending_review',
  property_title      text not null default '',
  property_image_url  text,
  agent_name          text not null default '',
  review_note         text check (char_length(review_note) <= 500),
  reviewed_by         uuid references auth.users (id) on delete set null,
  reviewed_at         timestamptz,
  paid_at             timestamptz,
  starts_at           timestamptz,
  ends_at             timestamptz,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- One open request per listing and kind.
create unique index listing_promotions_one_open
  on public.listing_promotions (property_id, kind)
  where status in ('pending_review', 'approved');
create index listing_promotions_agent_idx on public.listing_promotions (agent_id, created_at desc);
create index listing_promotions_status_idx on public.listing_promotions (status, created_at desc);

create trigger listing_promotions_updated_at before update on public.listing_promotions
  for each row execute function public.set_updated_at();

alter table public.listing_promotions enable row level security;

create policy "promotions: agent reads own, admins read all" on public.listing_promotions
  for select using (agent_id = auth.uid() or public.is_admin());
-- No write policies: requests, reviews and activation go through the
-- functions below.

-- Advert applications -------------------------------------------------------
create table public.ad_applications (
  id                uuid primary key default gen_random_uuid(),
  applicant_id      uuid not null references auth.users (id) on delete cascade,
  applicant_name    text not null default '',
  title             text not null check (char_length(btrim(title)) between 3 and 80),
  body              text not null default '' check (char_length(body) <= 200),
  image_url         text check (image_url is null or image_url ~ '^https://[^\s]+$'),
  target_url        text check (target_url is null or target_url ~ '^https://[^\s]+$'),
  placement         public.ad_placement not null,
  weeks             smallint not null check (weeks in (1, 2, 4)),
  amount            numeric(12, 2) not null check (amount > 0),
  status            public.paid_request_status not null default 'pending_review',
  review_note       text check (char_length(review_note) <= 500),
  reviewed_by       uuid references auth.users (id) on delete set null,
  reviewed_at       timestamptz,
  paid_at           timestamptz,
  starts_at         timestamptz,
  ends_at           timestamptz,
  advertisement_id  uuid references public.advertisements (id) on delete set null,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

create index ad_applications_applicant_idx on public.ad_applications (applicant_id, created_at desc);
create index ad_applications_status_idx on public.ad_applications (status, created_at desc);

create trigger ad_applications_updated_at before update on public.ad_applications
  for each row execute function public.set_updated_at();

alter table public.ad_applications enable row level security;

create policy "ad applications: applicant reads own, admins read all" on public.ad_applications
  for select using (applicant_id = auth.uid() or public.is_admin());

-- Advert images: public, one folder per user.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('ad-images', 'ad-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "ad-images: users upload own folder" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'ad-images'
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.is_active_user()
  );

-- Requests -------------------------------------------------------------------
create or replace function public.request_listing_promotion(
  p_property_id uuid, p_kind public.promotion_kind, p_weeks integer
) returns public.listing_promotions
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  p public.properties;
  s public.platform_settings;
  price numeric;
  result public.listing_promotions;
begin
  if uid is null or not public.is_active_user() then
    raise exception 'Sign in to promote a listing.' using errcode = '42501';
  end if;
  if not public.is_agent() then
    raise exception 'Only agents can promote listings.' using errcode = '42501';
  end if;
  if p_weeks is null or p_weeks not in (1, 2, 4) then
    raise exception 'Choose 1, 2 or 4 weeks.' using errcode = '22023';
  end if;
  select * into p from public.properties where id = p_property_id;
  if p.id is null or p.agent_id <> uid then
    raise exception 'Listing not found.' using errcode = 'P0002';
  end if;
  if p.status <> 'published' then
    raise exception 'Only live listings can be promoted.' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.listing_promotions
     where property_id = p.id and kind = p_kind and status in ('pending_review', 'approved')
  ) then
    raise exception 'This listing already has an open % request.', p_kind using errcode = '22023';
  end if;

  select * into s from public.platform_settings where id = 1;
  price := case p_kind
    when 'featured' then s.featured_price_per_week
    else s.promoted_price_per_week
  end * p_weeks;

  insert into public.listing_promotions (
    property_id, agent_id, kind, weeks, amount, property_title, property_image_url, agent_name
  ) values (
    p.id, uid, p_kind, p_weeks, price, p.title,
    (select url from public.property_images where property_id = p.id
      order by is_cover desc, position limit 1),
    coalesce((select full_name from public.agent_profiles where id = uid), '')
  ) returning * into result;
  return result;
end $$;

create or replace function public.apply_for_advert(
  p_title text, p_body text, p_image_url text, p_target_url text,
  p_placement public.ad_placement, p_weeks integer
) returns public.ad_applications
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  result public.ad_applications;
begin
  if uid is null or not public.is_active_user() then
    raise exception 'Sign in to apply for an advert.' using errcode = '42501';
  end if;
  if p_weeks is null or p_weeks not in (1, 2, 4) then
    raise exception 'Choose 1, 2 or 4 weeks.' using errcode = '22023';
  end if;
  if (select count(*) from public.ad_applications
       where applicant_id = uid and status in ('pending_review', 'approved')) >= 3 then
    raise exception 'You have 3 open applications. Wait for a decision or cancel one.' using errcode = '22023';
  end if;

  insert into public.ad_applications (
    applicant_id, applicant_name, title, body, image_url, target_url, placement, weeks, amount
  ) values (
    uid,
    coalesce((select full_name from public.profiles where id = uid), ''),
    btrim(p_title), btrim(coalesce(p_body, '')),
    nullif(btrim(coalesce(p_image_url, '')), ''),
    nullif(btrim(coalesce(p_target_url, '')), ''),
    p_placement, p_weeks,
    (select ad_price_per_week from public.platform_settings where id = 1) * p_weeks
  ) returning * into result;
  return result;
end $$;

-- Withdraws a request before it is paid.
create or replace function public.cancel_paid_request(p_purpose public.payment_purpose, p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  if p_purpose = 'listing_promotion' then
    update public.listing_promotions set status = 'cancelled'
     where id = p_id and agent_id = auth.uid() and status in ('pending_review', 'approved');
  else
    update public.ad_applications set status = 'cancelled'
     where id = p_id and applicant_id = auth.uid() and status in ('pending_review', 'approved');
  end if;
  get diagnostics n = row_count;
  if n = 0 then
    raise exception 'This request can no longer be cancelled.' using errcode = '22023';
  end if;
end $$;

-- Review (admins) --------------------------------------------------------------
create or replace function public.admin_review_paid_request(
  p_purpose public.payment_purpose, p_id uuid, p_approve boolean, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  note text := nullif(btrim(coalesce(p_note, '')), '');
  new_status public.paid_request_status := case
    when p_approve then 'approved'::public.paid_request_status
    else 'rejected'::public.paid_request_status
  end;
  promo public.listing_promotions;
  app public.ad_applications;
begin
  if not public.is_admin() then
    raise exception 'Only Landora administrators can review requests.' using errcode = '42501';
  end if;
  if not p_approve and char_length(coalesce(note, '')) < 5 then
    raise exception 'Give a reason (at least 5 characters).' using errcode = '22023';
  end if;

  if p_purpose = 'listing_promotion' then
    update public.listing_promotions
       set status = new_status, review_note = note, reviewed_by = auth.uid(), reviewed_at = now()
     where id = p_id and status = 'pending_review'
    returning * into promo;
    if promo.id is null then
      raise exception 'This request has already been reviewed.' using errcode = '22023';
    end if;
    perform public.notify(
      promo.agent_id, 'listing',
      case when p_approve
        then 'Promotion approved: pay to go live'
        else 'Promotion request not approved' end,
      case when p_approve
        then '“' || promo.property_title || '” can be ' || promo.kind::text
             || ' for ' || promo.weeks || ' week(s) once you pay ₦' || to_char(promo.amount, 'FM999,999,999,990') || '.'
        else note end,
      '/agent/promotions'
    );
  else
    update public.ad_applications
       set status = new_status, review_note = note, reviewed_by = auth.uid(), reviewed_at = now()
     where id = p_id and status = 'pending_review'
    returning * into app;
    if app.id is null then
      raise exception 'This application has already been reviewed.' using errcode = '22023';
    end if;
    perform public.notify(
      app.applicant_id, 'system',
      case when p_approve
        then 'Advert approved: pay to go live'
        else 'Advert application not approved' end,
      case when p_approve
        then '“' || app.title || '” runs for ' || app.weeks || ' week(s) once you pay ₦'
             || to_char(app.amount, 'FM999,999,999,990') || '.'
        else note end,
      '/account/adverts'
    );
  end if;
end $$;

-- Payments ---------------------------------------------------------------------
-- Written only by the `payments` Edge Function (service role) after it has
-- verified the charge with Paystack.
create table public.payments (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null references auth.users (id) on delete cascade,
  purpose            public.payment_purpose not null,
  request_id         uuid not null,
  amount             numeric(12, 2) not null check (amount > 0),
  currency           text not null default 'NGN',
  provider           text not null default 'paystack',
  reference          text not null unique,
  authorization_url  text,
  status             public.payment_status not null default 'pending',
  verified_at        timestamptz,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  constraint payments_verified_success check (status <> 'succeeded' or verified_at is not null)
);

create index payments_request_idx on public.payments (purpose, request_id, created_at desc);

create trigger payments_updated_at before update on public.payments
  for each row execute function public.set_updated_at();

alter table public.payments enable row level security;

create policy "payments: users read own, admins read all" on public.payments
  for select using (user_id = auth.uid() or public.is_admin());

-- Starts the paid window. Idempotent: only an approved request activates.
create or replace function public.activate_paid_request(
  p_purpose public.payment_purpose, p_id uuid, p_paid numeric
) returns void language plpgsql security definer set search_path = public as $$
declare
  promo public.listing_promotions;
  app public.ad_applications;
  ad_id uuid;
  span interval;
begin
  if p_purpose = 'listing_promotion' then
    select * into promo from public.listing_promotions where id = p_id for update;
    if promo.id is null or promo.status <> 'approved' then
      return;
    end if;
    if p_paid < promo.amount then
      raise exception 'Payment is less than the amount due.';
    end if;
    span := make_interval(days => promo.weeks * 7);
    update public.listing_promotions
       set status = 'active', paid_at = now(), starts_at = now(), ends_at = now() + span
     where id = promo.id;
    if promo.kind = 'featured' then
      update public.properties
         set is_featured = true,
             featured_until = greatest(coalesce(featured_until, now()), now()) + span
       where id = promo.property_id;
    else
      update public.properties
         set promoted_until = greatest(coalesce(promoted_until, now()), now()) + span
       where id = promo.property_id;
    end if;
    perform public.notify(
      promo.agent_id, 'listing',
      '“' || promo.property_title || '” is now ' || promo.kind::text,
      'Payment received. It stays ' || promo.kind::text || ' for ' || promo.weeks || ' week(s).',
      '/agent/promotions'
    );
  else
    select * into app from public.ad_applications where id = p_id for update;
    if app.id is null or app.status <> 'approved' then
      return;
    end if;
    if p_paid < app.amount then
      raise exception 'Payment is less than the amount due.';
    end if;
    span := make_interval(days => app.weeks * 7);
    insert into public.advertisements (
      title, body, image_url, target_url, placement, starts_at, ends_at, is_active, created_by
    ) values (
      app.title, app.body, app.image_url, app.target_url, app.placement,
      now(), now() + span, true, app.applicant_id
    ) returning id into ad_id;
    update public.ad_applications
       set status = 'active', paid_at = now(), starts_at = now(), ends_at = now() + span,
           advertisement_id = ad_id
     where id = app.id;
    perform public.notify(
      app.applicant_id, 'system',
      'Your advert “' || app.title || '” is live',
      'Payment received. It runs for ' || app.weeks || ' week(s).',
      '/account/adverts'
    );
  end if;
end $$;

create or replace function public.after_payment()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'succeeded' and new.verified_at is not null
     and (tg_op = 'INSERT' or old.status is distinct from 'succeeded') then
    perform public.activate_paid_request(new.purpose, new.request_id, new.amount);
  end if;
  return new;
end $$;

create trigger payments_after_write after insert or update on public.payments
  for each row execute function public.after_payment();

-- Only the functions above (and the service role) may run these.
revoke execute on function public.activate_paid_request(public.payment_purpose, uuid, numeric)
  from public, anon, authenticated;
revoke execute on function public.request_listing_promotion(uuid, public.promotion_kind, integer) from public, anon;
grant execute on function public.request_listing_promotion(uuid, public.promotion_kind, integer) to authenticated;
revoke execute on function public.apply_for_advert(text, text, text, text, public.ad_placement, integer) from public, anon;
grant execute on function public.apply_for_advert(text, text, text, text, public.ad_placement, integer) to authenticated;
revoke execute on function public.cancel_paid_request(public.payment_purpose, uuid) from public, anon;
grant execute on function public.cancel_paid_request(public.payment_purpose, uuid) to authenticated;
revoke execute on function public.admin_review_paid_request(public.payment_purpose, uuid, boolean, text) from public, anon;
grant execute on function public.admin_review_paid_request(public.payment_purpose, uuid, boolean, text) to authenticated;

-- Admin audit trail for reviews.
create trigger listing_promotions_audit after update on public.listing_promotions
  for each row when (old.status is distinct from new.status)
  execute function public.audit_admin_change();
create trigger ad_applications_audit after update on public.ad_applications
  for each row when (old.status is distinct from new.status)
  execute function public.audit_admin_change();

-- Live updates for the agent's and applicant's request lists.
alter publication supabase_realtime add table public.listing_promotions, public.ad_applications;
