-- =============================================================================
-- Landora — marketplace, agents, verification (Part 2)
--
-- Security model
--   * Roles live in auth.users.raw_app_meta_data.role, which users cannot
--     edit. Sign-up may request 'customer' or 'agent' only; 'admin' is
--     assigned by staff (see the note at the end of this file).
--   * Row-level security is enabled on every table.
--   * Triggers enforce the business rules the app also checks, so a
--     modified client cannot bypass them:
--       - agents can never publish or reject listings;
--       - editing a published listing sends it back to review;
--       - agents can never mark themselves verified;
--       - submitting a verification application only queues it;
--         approval is an admin action and never automatic.
--   * The Flutter app uses the anon key only. Never ship a service-role key.
-- =============================================================================

create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- Enums (values match the app's @JsonValue annotations)
-- -----------------------------------------------------------------------------
create type public.user_role as enum ('customer', 'agent', 'admin');
create type public.property_category as enum (
  'house', 'apartment', 'land', 'commercial', 'office', 'shortlet', 'warehouse', 'other'
);
create type public.transaction_type as enum ('sale', 'rent', 'shortlet', 'lease');
create type public.listing_status as enum (
  'draft', 'pending_review', 'published', 'sold', 'rented', 'rejected', 'archived'
);
create type public.inspection_status as enum ('requested', 'confirmed', 'completed', 'cancelled');
create type public.verification_status as enum (
  'draft', 'submitted', 'under_review', 'approved', 'rejected'
);
create type public.subscription_status as enum (
  'none', 'pending_payment', 'active', 'expired', 'cancelled'
);
create type public.verification_document_type as enum (
  'government_id', 'proof_of_address', 'cac_certificate', 'professional_membership'
);
create type public.id_document_kind as enum ('nin', 'passport', 'drivers_licence', 'voters_card');

-- -----------------------------------------------------------------------------
-- Helpers
-- -----------------------------------------------------------------------------

-- Admin is read from the signed JWT's app_metadata, which only staff can set.
create or replace function public.is_admin()
returns boolean language sql stable as $$
  select coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') = 'admin'
$$;

-- True for admins and for trusted server contexts (service role, SQL editor,
-- and SECURITY DEFINER functions defined below). API requests from the app
-- run as 'anon' or 'authenticated' and are never privileged.
create or replace function public.is_privileged()
returns boolean language sql stable as $$
  select public.is_admin() or current_user not in ('anon', 'authenticated')
$$;

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- -----------------------------------------------------------------------------
-- Profiles
-- -----------------------------------------------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  email       text,
  full_name   text not null default '',
  phone       text,
  role        public.user_role not null default 'customer',
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create or replace function public.is_agent()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'agent')
$$;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

-- Users can edit their name and phone, never their role.
create or replace function public.protect_profile_role()
returns trigger language plpgsql as $$
begin
  if new.role is distinct from old.role and not public.is_privileged() then
    raise exception 'Your account type can’t be changed.';
  end if;
  new.id := old.id;
  return new;
end $$;

create trigger profiles_protect_role before update on public.profiles
  for each row execute function public.protect_profile_role();

alter table public.profiles enable row level security;

create policy "profiles: read own" on public.profiles
  for select using (id = auth.uid() or public.is_admin());
create policy "profiles: update own" on public.profiles
  for update using (id = auth.uid()) with check (id = auth.uid());

-- -----------------------------------------------------------------------------
-- Agent public profiles
-- -----------------------------------------------------------------------------
create table public.agent_profiles (
  id           uuid primary key references public.profiles (id) on delete cascade,
  full_name    text not null check (char_length(full_name) between 2 and 120),
  agency_name  text check (char_length(agency_name) <= 120),
  bio          text check (char_length(bio) <= 1200),
  avatar_url   text,
  phone        text,
  whatsapp     text,
  email        text,
  city         text,
  state        text,
  is_verified  boolean not null default false,
  verified_at  timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index agent_profiles_verified_idx on public.agent_profiles (is_verified, verified_at desc);

create trigger agent_profiles_updated_at before update on public.agent_profiles
  for each row execute function public.set_updated_at();

-- Verification is granted only through an approved application.
create or replace function public.protect_agent_verification()
returns trigger language plpgsql as $$
begin
  if public.is_privileged() then
    return new;
  end if;
  if tg_op = 'INSERT' then
    new.is_verified := false;
    new.verified_at := null;
  else
    new.id := old.id;
    new.is_verified := old.is_verified;
    new.verified_at := old.verified_at;
    new.created_at := old.created_at;
  end if;
  return new;
end $$;

create trigger agent_profiles_protect before insert or update on public.agent_profiles
  for each row execute function public.protect_agent_verification();

alter table public.agent_profiles enable row level security;

-- Public: agent profiles appear on listings and their own page.
create policy "agent_profiles: public read" on public.agent_profiles
  for select using (true);
create policy "agent_profiles: agent creates own" on public.agent_profiles
  for insert with check (id = auth.uid() and public.is_agent());
create policy "agent_profiles: agent updates own" on public.agent_profiles
  for update using (id = auth.uid()) with check (id = auth.uid());

-- -----------------------------------------------------------------------------
-- New users: role assignment and profile rows
-- -----------------------------------------------------------------------------

-- Runs before the auth row is written. The requested role comes from
-- user_metadata (set at sign-up) and is narrowed to customer or agent.
-- app_metadata is not settable by users, so an 'admin' there can only have
-- come from staff using the admin API, and is kept.
create or replace function public.assign_signup_role()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  requested text := lower(coalesce(new.raw_user_meta_data ->> 'role', 'customer'));
begin
  if coalesce(new.raw_app_meta_data ->> 'role', '') = 'admin' then
    return new;
  end if;
  new.raw_app_meta_data := coalesce(new.raw_app_meta_data, '{}'::jsonb)
    || jsonb_build_object('role', case when requested = 'agent' then 'agent' else 'customer' end);
  return new;
end $$;

create trigger on_auth_user_assign_role before insert on auth.users
  for each row execute function public.assign_signup_role();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  user_role public.user_role := coalesce(new.raw_app_meta_data ->> 'role', 'customer')::public.user_role;
  name text := coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), '');
begin
  insert into public.profiles (id, email, full_name, phone, role)
  values (new.id, new.email, name, nullif(trim(new.raw_user_meta_data ->> 'phone'), ''), user_role)
  on conflict (id) do nothing;

  if user_role = 'agent' then
    insert into public.agent_profiles (id, full_name, email, phone)
    values (
      new.id,
      case when char_length(name) >= 2 then name else 'Landora agent' end,
      new.email,
      nullif(trim(new.raw_user_meta_data ->> 'phone'), '')
    )
    on conflict (id) do nothing;
  end if;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Keep profiles.role in step when staff change app_metadata.role.
create or replace function public.sync_profile_role()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (new.raw_app_meta_data ->> 'role') is distinct from (old.raw_app_meta_data ->> 'role')
     and (new.raw_app_meta_data ->> 'role') in ('customer', 'agent', 'admin') then
    update public.profiles
       set role = (new.raw_app_meta_data ->> 'role')::public.user_role
     where id = new.id;
  end if;
  return new;
end $$;

create trigger on_auth_user_role_changed after update of raw_app_meta_data on auth.users
  for each row execute function public.sync_profile_role();

-- -----------------------------------------------------------------------------
-- Properties
-- -----------------------------------------------------------------------------
create table public.properties (
  id                uuid primary key default gen_random_uuid(),
  agent_id          uuid not null references public.agent_profiles (id) on delete cascade,
  title             text not null check (char_length(title) between 3 and 120),
  description       text not null default '' check (char_length(description) <= 5000),
  category          public.property_category not null,
  transaction_type  public.transaction_type not null,
  price             numeric(15, 2) not null default 0 check (price >= 0 and price < 1e13),
  currency          text not null default 'NGN' check (currency in ('NGN', 'USD')),
  negotiable        boolean not null default false,
  state             text not null default '',
  city              text not null default '',
  lga               text,
  address           text not null default '',
  bedrooms          integer check (bedrooms between 0 and 100),
  bathrooms         integer check (bathrooms between 0 and 100),
  toilets           integer check (toilets between 0 and 100),
  parking_spaces    integer check (parking_spaces between 0 and 100),
  size_sqm          numeric(12, 2) check (size_sqm > 0),
  land_size_sqm     numeric(12, 2) check (land_size_sqm > 0),
  amenities         text[] not null default '{}',
  status            public.listing_status not null default 'draft',
  -- Denormalised from agent_profiles.is_verified for filtering; kept in
  -- sync by trigger, never written by clients.
  agent_verified    boolean not null default false,
  is_featured       boolean not null default false,
  rejection_reason  text,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  published_at      timestamptz,
  constraint shortlet_category_uses_shortlet
    check (category <> 'shortlet' or transaction_type = 'shortlet')
);

create index properties_public_idx on public.properties (status, published_at desc);
create index properties_agent_idx on public.properties (agent_id, updated_at desc);
create index properties_location_idx on public.properties (state, city);
create index properties_type_idx on public.properties (category, transaction_type);
create index properties_price_idx on public.properties (price);

create table public.property_images (
  id            uuid primary key default gen_random_uuid(),
  property_id   uuid not null references public.properties (id) on delete cascade,
  url           text not null,
  storage_path  text,
  position      integer not null default 0,
  is_cover      boolean not null default false,
  created_at    timestamptz not null default now()
);

create index property_images_property_idx on public.property_images (property_id, position);

create or replace function public.owns_property(p_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.properties where id = p_id and agent_id = auth.uid())
$$;

-- Agent status transitions (mirrors ListingStatusPolicy in the app).
create or replace function public.agent_can_move_listing(
  from_status public.listing_status, to_status public.listing_status
) returns boolean language sql immutable as $$
  select (from_status::text, to_status::text) in (
    ('draft', 'pending_review'), ('draft', 'archived'),
    ('rejected', 'draft'), ('rejected', 'pending_review'), ('rejected', 'archived'),
    ('pending_review', 'draft'), ('pending_review', 'archived'),
    ('published', 'sold'), ('published', 'rented'), ('published', 'archived'),
    ('published', 'pending_review'),
    ('sold', 'archived'),
    ('rented', 'archived'), ('rented', 'draft'),
    ('archived', 'draft')
  )
$$;

create or replace function public.enforce_listing_rules()
returns trigger language plpgsql as $$
declare
  privileged boolean := public.is_privileged();
  image_count integer;
begin
  if tg_op = 'INSERT' then
    if not privileged then
      new.status := 'draft';
      new.is_featured := false;
      new.rejection_reason := null;
      new.published_at := null;
    end if;
    new.agent_verified := coalesce(
      (select is_verified from public.agent_profiles where id = new.agent_id), false);
    return new;
  end if;

  if not privileged then
    -- Columns agents never control.
    new.id := old.id;
    new.agent_id := old.agent_id;
    new.agent_verified := old.agent_verified;
    new.is_featured := old.is_featured;
    new.published_at := old.published_at;
    new.created_at := old.created_at;
    new.rejection_reason := old.rejection_reason;

    if old.status in ('sold') and new.status = old.status then
      raise exception 'Sold listings can’t be edited.';
    end if;

    -- Content edits to a live listing go back to review.
    if old.status = 'published' and new.status = 'published' and (
      new.title, new.description, new.category, new.transaction_type, new.price,
      new.currency, new.negotiable, new.state, new.city, new.lga, new.address,
      new.bedrooms, new.bathrooms, new.toilets, new.parking_spaces, new.size_sqm,
      new.land_size_sqm, new.amenities
    ) is distinct from (
      old.title, old.description, old.category, old.transaction_type, old.price,
      old.currency, old.negotiable, old.state, old.city, old.lga, old.address,
      old.bedrooms, old.bathrooms, old.toilets, old.parking_spaces, old.size_sqm,
      old.land_size_sqm, old.amenities
    ) then
      new.status := 'pending_review';
    end if;

    if new.status is distinct from old.status
       and not public.agent_can_move_listing(old.status, new.status) then
      if new.status in ('published', 'rejected') then
        raise exception 'Listings are published or rejected by the Landora review team.';
      end if;
      raise exception 'This listing can’t be moved from % to %.', old.status, new.status;
    end if;
  elsif new.status is distinct from old.status and public.is_admin() then
    -- Admin review outcomes.
    if not (
      (old.status = 'pending_review' and new.status in ('published', 'rejected'))
      or (old.status = 'published' and new.status in ('rejected', 'archived'))
      or public.agent_can_move_listing(old.status, new.status)
    ) then
      raise exception 'This listing can’t be moved from % to %.', old.status, new.status;
    end if;
    if new.status = 'rejected' and coalesce(trim(new.rejection_reason), '') = '' then
      raise exception 'Give the agent a reason when rejecting a listing.';
    end if;
  end if;

  -- Entering review: the listing must be complete.
  if new.status = 'pending_review' and old.status is distinct from 'pending_review' then
    select count(*) into image_count from public.property_images where property_id = new.id;
    if char_length(trim(new.title)) < 10
       or char_length(trim(new.description)) < 50
       or new.price <= 0
       or new.state = '' or new.city = '' or new.lga is null
       or char_length(trim(new.address)) < 5
       or image_count < 3 then
      raise exception 'Complete the listing (details, price, location and at least 3 photos) before submitting it for review.';
    end if;
    new.rejection_reason := null;
  end if;

  if new.status = 'published' and old.status is distinct from 'published' then
    new.published_at := now();
  end if;

  new.updated_at := now();
  return new;
end $$;

create trigger properties_rules before insert or update on public.properties
  for each row execute function public.enforce_listing_rules();

-- Photo changes on a live listing also send it back to review.
create or replace function public.review_after_image_change()
returns trigger language plpgsql as $$
declare
  pid uuid := coalesce(new.property_id, old.property_id);
begin
  if not public.is_privileged() then
    update public.properties set status = 'pending_review'
     where id = pid and status = 'published';
  end if;
  return coalesce(new, old);
end $$;

create trigger property_images_review after insert or update or delete on public.property_images
  for each row execute function public.review_after_image_change();

-- Keep properties.agent_verified in step with the agent's status.
create or replace function public.sync_agent_verified()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.is_verified is distinct from old.is_verified then
    update public.properties set agent_verified = new.is_verified where agent_id = new.id;
  end if;
  return new;
end $$;

create trigger agent_profiles_sync_verified after update of is_verified on public.agent_profiles
  for each row execute function public.sync_agent_verified();

alter table public.properties enable row level security;
alter table public.property_images enable row level security;

create policy "properties: public reads published" on public.properties
  for select using (status = 'published' or agent_id = auth.uid() or public.is_admin());
create policy "properties: agents create own" on public.properties
  for insert with check (agent_id = auth.uid() and public.is_agent());
create policy "properties: agents update own" on public.properties
  for update using (agent_id = auth.uid()) with check (agent_id = auth.uid());
create policy "properties: admins update" on public.properties
  for update using (public.is_admin()) with check (public.is_admin());

create policy "property_images: read with listing" on public.property_images
  for select using (
    exists (
      select 1 from public.properties p
       where p.id = property_id
         and (p.status = 'published' or p.agent_id = auth.uid() or public.is_admin())
    )
  );
create policy "property_images: agents manage own" on public.property_images
  for all using (public.owns_property(property_id)) with check (public.owns_property(property_id));

-- -----------------------------------------------------------------------------
-- Favourites
-- -----------------------------------------------------------------------------
create table public.favourites (
  user_id      uuid not null references auth.users (id) on delete cascade,
  property_id  uuid not null references public.properties (id) on delete cascade,
  created_at   timestamptz not null default now(),
  primary key (user_id, property_id)
);

alter table public.favourites enable row level security;

create policy "favourites: own" on public.favourites
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- -----------------------------------------------------------------------------
-- Enquiries and inspections
-- -----------------------------------------------------------------------------
create table public.enquiries (
  id              uuid primary key default gen_random_uuid(),
  property_id     uuid not null references public.properties (id) on delete cascade,
  agent_id        uuid not null references public.agent_profiles (id) on delete cascade,
  customer_id     uuid not null references auth.users (id) on delete cascade,
  customer_name   text not null,
  customer_phone  text,
  message         text not null check (char_length(trim(message)) between 10 and 1000),
  property_title  text,
  created_at      timestamptz not null default now()
);

create index enquiries_agent_idx on public.enquiries (agent_id, created_at desc);
create index enquiries_customer_idx on public.enquiries (customer_id, created_at desc);

create table public.inspections (
  id              uuid primary key default gen_random_uuid(),
  property_id     uuid not null references public.properties (id) on delete cascade,
  agent_id        uuid not null references public.agent_profiles (id) on delete cascade,
  customer_id     uuid not null references auth.users (id) on delete cascade,
  customer_name   text not null,
  customer_phone  text,
  scheduled_for   timestamptz not null,
  note            text check (char_length(note) <= 500),
  status          public.inspection_status not null default 'requested',
  property_title  text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index inspections_agent_idx on public.inspections (agent_id, scheduled_for);
create index inspections_customer_idx on public.inspections (customer_id, scheduled_for);

-- Engagement rows take the agent and title from the listing, not the client.
create or replace function public.prepare_engagement()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  p public.properties;
begin
  select * into p from public.properties where id = new.property_id;
  if p.id is null or p.status <> 'published' then
    raise exception 'This listing is no longer available.';
  end if;
  if p.agent_id = new.customer_id then
    raise exception 'You can’t contact yourself about your own listing.';
  end if;
  new.agent_id := p.agent_id;
  new.property_title := p.title;
  new.created_at := now();
  if tg_table_name = 'inspections' then
    if new.scheduled_for <= now() then
      raise exception 'Choose a time in the future.';
    end if;
    new.status := 'requested';
  end if;
  return new;
end $$;

create trigger enquiries_prepare before insert on public.enquiries
  for each row execute function public.prepare_engagement();
create trigger inspections_prepare before insert on public.inspections
  for each row execute function public.prepare_engagement();

-- After creation, only the status changes: the agent confirms, completes
-- or cancels; the customer may cancel.
create or replace function public.enforce_inspection_update()
returns trigger language plpgsql as $$
begin
  if public.is_privileged() then
    new.updated_at := now();
    return new;
  end if;
  if (new.property_id, new.agent_id, new.customer_id, new.customer_name, new.customer_phone,
      new.scheduled_for, new.note, new.property_title, new.created_at)
     is distinct from
     (old.property_id, old.agent_id, old.customer_id, old.customer_name, old.customer_phone,
      old.scheduled_for, old.note, old.property_title, old.created_at) then
    raise exception 'Only the inspection status can be changed.';
  end if;
  if new.status is distinct from old.status then
    if auth.uid() = old.agent_id then
      if not ((old.status::text, new.status::text) in (
        ('requested', 'confirmed'), ('requested', 'cancelled'),
        ('confirmed', 'completed'), ('confirmed', 'cancelled'))) then
        raise exception 'This inspection can’t be moved from % to %.', old.status, new.status;
      end if;
    elsif auth.uid() = old.customer_id then
      if not (new.status = 'cancelled' and old.status in ('requested', 'confirmed')) then
        raise exception 'You can only cancel an upcoming inspection.';
      end if;
    end if;
  end if;
  new.updated_at := now();
  return new;
end $$;

create trigger inspections_update before update on public.inspections
  for each row execute function public.enforce_inspection_update();

alter table public.enquiries enable row level security;
alter table public.inspections enable row level security;

create policy "enquiries: participants read" on public.enquiries
  for select using (customer_id = auth.uid() or agent_id = auth.uid() or public.is_admin());
create policy "enquiries: customers send" on public.enquiries
  for insert with check (customer_id = auth.uid());

create policy "inspections: participants read" on public.inspections
  for select using (customer_id = auth.uid() or agent_id = auth.uid() or public.is_admin());
create policy "inspections: customers request" on public.inspections
  for insert with check (customer_id = auth.uid());
create policy "inspections: participants update" on public.inspections
  for update using (customer_id = auth.uid() or agent_id = auth.uid())
  with check (customer_id = auth.uid() or agent_id = auth.uid());

-- -----------------------------------------------------------------------------
-- Subscription plans and agent subscriptions
-- -----------------------------------------------------------------------------
create table public.subscription_plans (
  id             text primary key,
  name           text not null,
  monthly_price  numeric(12, 2) not null check (monthly_price > 0),
  currency       text not null default 'NGN' check (currency in ('NGN', 'USD')),
  -- Plan benefits are published by Landora; null until then.
  description    text,
  is_active      boolean not null default true,
  sort_order     integer not null default 0,
  created_at     timestamptz not null default now()
);

insert into public.subscription_plans (id, name, monthly_price, currency, description, is_active, sort_order)
values
  ('plan-monthly-15000', 'Monthly plan', 15000, 'NGN', null, true, 1),
  ('plan-monthly-20000', 'Monthly plan', 20000, 'NGN', null, true, 2)
on conflict (id) do nothing;

create table public.agent_subscriptions (
  id                    uuid primary key default gen_random_uuid(),
  agent_id              uuid not null references public.agent_profiles (id) on delete cascade,
  plan_id               text not null references public.subscription_plans (id),
  status                public.subscription_status not null default 'pending_payment',
  current_period_start  timestamptz,
  current_period_end    timestamptz,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create index agent_subscriptions_agent_idx on public.agent_subscriptions (agent_id, created_at desc);

create trigger agent_subscriptions_updated_at before update on public.agent_subscriptions
  for each row execute function public.set_updated_at();

alter table public.subscription_plans enable row level security;
alter table public.agent_subscriptions enable row level security;

create policy "plans: public reads active" on public.subscription_plans
  for select using (is_active or public.is_admin());
create policy "plans: admins manage" on public.subscription_plans
  for all using (public.is_admin()) with check (public.is_admin());

-- Subscriptions are created on approval and activated by staff (or a
-- payment webhook running with the service role, once payments exist).
create policy "subscriptions: agent reads own" on public.agent_subscriptions
  for select using (agent_id = auth.uid() or public.is_admin());
create policy "subscriptions: admins manage" on public.agent_subscriptions
  for all using (public.is_admin()) with check (public.is_admin());

-- -----------------------------------------------------------------------------
-- Verification applications and documents
-- -----------------------------------------------------------------------------
create table public.verification_applications (
  id              uuid primary key default gen_random_uuid(),
  agent_id        uuid not null unique references public.agent_profiles (id) on delete cascade,
  status          public.verification_status not null default 'draft',
  plan_id         text references public.subscription_plans (id),
  legal_name      text not null default '',
  business_name   text,
  cac_number      text,
  id_kind         public.id_document_kind,
  id_number       text not null default '',
  phone           text not null default '',
  office_address  text not null default '',
  state           text,
  city            text,
  submitted_at    timestamptz,
  reviewed_at     timestamptz,
  reviewed_by     uuid references auth.users (id),
  review_note     text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index verification_queue_idx on public.verification_applications (status, submitted_at);

create table public.verification_documents (
  id              uuid primary key default gen_random_uuid(),
  application_id  uuid not null references public.verification_applications (id) on delete cascade,
  type            public.verification_document_type not null,
  file_name       text not null,
  storage_path    text not null,
  uploaded_at     timestamptz not null default now()
);

create index verification_documents_app_idx on public.verification_documents (application_id);

create or replace function public.owns_editable_application(app_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.verification_applications
     where id = app_id and agent_id = auth.uid() and status in ('draft', 'rejected')
  )
$$;

create or replace function public.enforce_verification_rules()
returns trigger language plpgsql as $$
declare
  missing_docs integer;
begin
  if tg_op = 'INSERT' then
    if not public.is_privileged() then
      new.status := 'draft';
      new.submitted_at := null;
      new.reviewed_at := null;
      new.reviewed_by := null;
      new.review_note := null;
    end if;
    return new;
  end if;

  if not public.is_privileged() then
    new.id := old.id;
    new.agent_id := old.agent_id;
    new.reviewed_at := old.reviewed_at;
    new.reviewed_by := old.reviewed_by;
    new.review_note := old.review_note;
    new.created_at := old.created_at;
    new.submitted_at := old.submitted_at;

    if old.status not in ('draft', 'rejected') then
      raise exception 'Your application is being reviewed and can’t be changed.';
    end if;
    -- The only status change an agent can make is submitting.
    if new.status is distinct from old.status then
      if new.status <> 'submitted' then
        raise exception 'Applications are approved or rejected by the Landora team.';
      end if;
    end if;
  elsif new.status is distinct from old.status and public.is_admin() then
    if not (
      (old.status = 'submitted' and new.status in ('under_review', 'approved', 'rejected'))
      or (old.status = 'under_review' and new.status in ('approved', 'rejected'))
    ) then
      raise exception 'This application can’t be moved from % to %.', old.status, new.status;
    end if;
    if new.status = 'rejected' and coalesce(trim(new.review_note), '') = '' then
      raise exception 'Tell the agent what to change when rejecting an application.';
    end if;
    if new.status in ('approved', 'rejected') then
      new.reviewed_at := now();
      new.reviewed_by := auth.uid();
    end if;
  end if;

  if new.status = 'submitted' and old.status is distinct from 'submitted' then
    select count(*) into missing_docs
      from unnest(array['government_id', 'proof_of_address']::public.verification_document_type[]) t(doc)
     where not exists (
       select 1 from public.verification_documents d
        where d.application_id = new.id and d.type = t.doc
     );
    if new.plan_id is null
       or char_length(trim(new.legal_name)) < 3
       or new.id_kind is null
       or char_length(trim(new.id_number)) < 5
       or (new.id_kind = 'nin' and new.id_number !~ '^\d{11}$')
       or char_length(trim(new.phone)) < 10
       or char_length(trim(new.office_address)) < 10
       or new.state is null
       or missing_docs > 0 then
      raise exception 'Complete your details and upload the required documents before submitting.';
    end if;
    new.submitted_at := now();
  end if;

  new.updated_at := now();
  return new;
end $$;

create trigger verification_rules before insert or update on public.verification_applications
  for each row execute function public.enforce_verification_rules();

-- Approval by an admin verifies the agent and opens a subscription that
-- awaits payment. Nothing here runs on submission.
create or replace function public.apply_verification_outcome()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'approved' and old.status is distinct from 'approved' then
    update public.agent_profiles
       set is_verified = true, verified_at = now()
     where id = new.agent_id;
    if new.plan_id is not null and not exists (
      select 1 from public.agent_subscriptions
       where agent_id = new.agent_id and status in ('pending_payment', 'active')
    ) then
      insert into public.agent_subscriptions (agent_id, plan_id, status)
      values (new.agent_id, new.plan_id, 'pending_payment');
    end if;
  end if;
  return new;
end $$;

create trigger verification_outcome after update of status on public.verification_applications
  for each row execute function public.apply_verification_outcome();

alter table public.verification_applications enable row level security;
alter table public.verification_documents enable row level security;

create policy "verification: agent reads own" on public.verification_applications
  for select using (agent_id = auth.uid() or public.is_admin());
create policy "verification: agent creates own" on public.verification_applications
  for insert with check (agent_id = auth.uid() and public.is_agent());
create policy "verification: agent edits own" on public.verification_applications
  for update using (agent_id = auth.uid() and status in ('draft', 'rejected'))
  with check (agent_id = auth.uid());
create policy "verification: admins review" on public.verification_applications
  for update using (public.is_admin()) with check (public.is_admin());

create policy "documents: owner and admins read" on public.verification_documents
  for select using (
    public.is_admin() or exists (
      select 1 from public.verification_applications a
       where a.id = application_id and a.agent_id = auth.uid()
    )
  );
create policy "documents: owner adds while editable" on public.verification_documents
  for insert with check (public.owns_editable_application(application_id));
create policy "documents: owner removes while editable" on public.verification_documents
  for delete using (public.owns_editable_application(application_id));

-- -----------------------------------------------------------------------------
-- Storage
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('property-images', 'property-images', true, 10485760,
    array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('avatars', 'avatars', true, 10485760,
    array['image/jpeg', 'image/png', 'image/webp', 'image/heic']),
  ('verification-documents', 'verification-documents', false, 10485760,
    array['application/pdf', 'image/jpeg', 'image/png'])
on conflict (id) do nothing;

-- Every object path starts with the owner's user id: '<uid>/...'.
create policy "property-images: agents write own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'property-images'
    and (storage.foldername(name))[1] = auth.uid()::text and public.is_agent());
create policy "property-images: agents delete own folder" on storage.objects
  for delete to authenticated
  using (bucket_id = 'property-images' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars: users write own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatars: users update own folder" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatars: users delete own folder" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- Private: only the agent and admins can read verification documents.
create policy "verification-documents: owner and admins read" on storage.objects
  for select to authenticated
  using (bucket_id = 'verification-documents'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));
create policy "verification-documents: owner uploads" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'verification-documents'
    and (storage.foldername(name))[1] = auth.uid()::text and public.is_agent());
create policy "verification-documents: owner deletes" on storage.objects
  for delete to authenticated
  using (bucket_id = 'verification-documents' and (storage.foldername(name))[1] = auth.uid()::text);

-- =============================================================================
-- Granting admin access (run by staff in the SQL editor, never from the app):
--
--   update auth.users
--      set raw_app_meta_data = raw_app_meta_data || '{"role": "admin"}'
--    where email = 'someone@landora.ng';
--
-- The profiles.role column follows automatically. The user must sign in
-- again for the new role to appear in their token.
-- =============================================================================
