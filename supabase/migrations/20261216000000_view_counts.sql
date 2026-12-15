-- View counts for listings and adverts, so agents and advertisers can see
-- how many people have seen what they put on Landora.
--
--   * A view is one person (signed in) or one device (signed out) seeing a
--     published listing's page, or a live advert, on one day. Opening it
--     again the same day doesn't count twice.
--   * The owner's own visits don't count, and nor do admins'.
--   * Counts are private: an agent reads their own listings' counts, an
--     advertiser their own adverts'. Admins read all of them.
--   * Only record_listing_view and record_ad_view change them.

-- -----------------------------------------------------------------------------
-- 1. Counters
-- -----------------------------------------------------------------------------
create table public.listing_stats (
  property_id     uuid primary key references public.properties (id) on delete cascade,
  view_count      bigint not null default 0 check (view_count >= 0),
  last_viewed_at  timestamptz
);

alter table public.listing_stats enable row level security;

create policy "listing stats: agent reads own, admins read all" on public.listing_stats
  for select using (
    public.is_admin()
    or exists (
      select 1 from public.properties p
       where p.id = property_id and p.agent_id = auth.uid()
    )
  );
-- No write policies: only the functions below count views.

create table public.advert_stats (
  advertisement_id  uuid primary key references public.advertisements (id) on delete cascade,
  view_count        bigint not null default 0 check (view_count >= 0),
  last_viewed_at    timestamptz
);

alter table public.advert_stats enable row level security;

-- Applicants keep seeing their advert's count after it ends (when the
-- advertisement itself is no longer public).
create policy "advert stats: applicant reads own, admins read all" on public.advert_stats
  for select using (
    public.is_admin()
    or exists (
      select 1 from public.ad_applications a
       where a.advertisement_id = advert_stats.advertisement_id
         and a.applicant_id = auth.uid()
    )
  );

-- -----------------------------------------------------------------------------
-- 2. One view per viewer per day
-- -----------------------------------------------------------------------------
-- Private: no policies, so only the functions below read or write it.
create table public.view_receipts (
  target_id  uuid not null,
  viewer     text not null,
  viewed_on  date not null default current_date,
  primary key (target_id, viewer, viewed_on)
);

create index view_receipts_day_idx on public.view_receipts (viewed_on);

alter table public.view_receipts enable row level security;

-- Who is viewing: the signed-in user, or the device key a signed-out app
-- sends (a random id it keeps). Null when neither is usable.
create or replace function public.view_viewer(p_viewer_key text)
returns text language sql stable as $$
  select case
    when auth.uid() is not null then auth.uid()::text
    when p_viewer_key ~ '^[A-Za-z0-9-]{16,64}$' then 'device:' || p_viewer_key
  end
$$;

-- Records the receipt; true if this viewer hadn't been counted today.
create or replace function public.first_view_today(p_target uuid, p_viewer text)
returns boolean language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  insert into public.view_receipts (target_id, viewer)
  values (p_target, p_viewer)
  on conflict do nothing;
  get diagnostics n = row_count;
  return n > 0;
end $$;

revoke execute on function public.first_view_today(uuid, text) from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 3. Recording views
-- -----------------------------------------------------------------------------
create or replace function public.record_listing_view(
  p_property_id uuid, p_viewer_key text default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  viewer text := public.view_viewer(p_viewer_key);
begin
  if viewer is null or public.is_admin() then
    return;
  end if;
  if not exists (
    select 1 from public.properties p
     where p.id = p_property_id
       and p.status = 'published'
       and p.agent_id is distinct from auth.uid()
  ) then
    return;
  end if;
  if not public.first_view_today(p_property_id, viewer) then
    return;
  end if;
  insert into public.listing_stats (property_id, view_count, last_viewed_at)
  values (p_property_id, 1, now())
  on conflict (property_id) do update
    set view_count = public.listing_stats.view_count + 1,
        last_viewed_at = now();
end $$;

create or replace function public.record_ad_view(
  p_ad_id uuid, p_viewer_key text default null
) returns void
language plpgsql security definer set search_path = public as $$
declare
  viewer text := public.view_viewer(p_viewer_key);
begin
  if viewer is null or public.is_admin() then
    return;
  end if;
  if not exists (
    select 1 from public.advertisements a
     where a.id = p_ad_id
       and a.is_active
       and now() >= a.starts_at
       and now() < a.ends_at
  ) then
    return;
  end if;
  -- The advertiser's own impressions don't count.
  if exists (
    select 1 from public.ad_applications a
     where a.advertisement_id = p_ad_id and a.applicant_id = auth.uid()
  ) then
    return;
  end if;
  if not public.first_view_today(p_ad_id, viewer) then
    return;
  end if;
  insert into public.advert_stats (advertisement_id, view_count, last_viewed_at)
  values (p_ad_id, 1, now())
  on conflict (advertisement_id) do update
    set view_count = public.advert_stats.view_count + 1,
        last_viewed_at = now();
end $$;

revoke execute on function public.record_listing_view(uuid, text) from public;
grant execute on function public.record_listing_view(uuid, text) to anon, authenticated;
revoke execute on function public.record_ad_view(uuid, text) from public;
grant execute on function public.record_ad_view(uuid, text) to anon, authenticated;

-- -----------------------------------------------------------------------------
-- 4. Housekeeping
-- -----------------------------------------------------------------------------
-- Receipts only matter on the day they're made (UTC).
create or replace function public.prune_view_receipts()
returns integer language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  delete from public.view_receipts where viewed_on < current_date;
  get diagnostics n = row_count;
  return n;
end $$;

revoke execute on function public.prune_view_receipts() from public, anon, authenticated;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('landora-prune-view-receipts', '23 3 * * *',
      'select public.prune_view_receipts()');
  else
    raise notice 'pg_cron is not enabled: enable it, then schedule public.prune_view_receipts() daily (see README).';
  end if;
end $$;
