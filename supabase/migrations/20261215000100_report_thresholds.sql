-- Repeated reports: when five different people report the same listing,
-- agent or customer, it is taken down automatically and labelled high risk
-- until an admin reviews it.
--
--   * Listing: hidden (rejected) with a reason the agent can see. The agent
--     can archive it but can't edit it back into review.
--   * Agent or customer: the account is suspended and banned from signing
--     in. A banned agent's live listings are hidden too.
--   * Dismissed reports don't count, and nor do reports filed before an
--     admin last cleared the label.
--   * Only admins clear the label (admin_clear_high_risk, audited). Clearing
--     restores what the takedown hid and closes the open reports.
--
-- Agents may now also report customers they've dealt with (a conversation
-- or an inspection).

-- -----------------------------------------------------------------------------
-- 1. Customer reports
-- -----------------------------------------------------------------------------
alter table public.content_reports alter column agent_id drop not null;
alter table public.content_reports
  add column customer_id uuid references public.profiles (id) on delete cascade;

alter table public.content_reports drop constraint content_reports_target_shape;
alter table public.content_reports add constraint content_reports_target_shape check (
  case target
    when 'listing'  then property_id is not null and agent_id is not null and customer_id is null
    when 'agent'    then property_id is null and agent_id is not null and customer_id is null
    when 'customer' then property_id is null and agent_id is null and customer_id is not null
  end
);

drop index public.content_reports_one_open_idx;
create unique index content_reports_one_open_idx
  on public.content_reports (reporter_id, target, coalesce(property_id, agent_id, customer_id))
  where status = 'open';
create index content_reports_property_idx on public.content_reports (property_id)
  where property_id is not null;
create index content_reports_customer_idx on public.content_reports (customer_id)
  where customer_id is not null;

create or replace function public.prepare_content_report()
returns trigger language plpgsql set search_path = public as $$
begin
  if public.is_privileged() then
    return new;
  end if;
  new.reporter_id := auth.uid();
  new.status := 'open';
  new.resolution_note := null;
  new.resolved_by := null;
  new.resolved_at := null;
  new.created_at := now();
  new.details := btrim(coalesce(new.details, ''));

  if new.target = 'listing' then
    new.customer_id := null;
    -- The listing's agent, whatever the client sent. Only listings the
    -- public can see may be reported.
    select agent_id into new.agent_id
      from public.properties
     where id = new.property_id and status = 'published';
    if new.agent_id is null then
      raise exception 'This listing can’t be reported.' using errcode = 'P0002';
    end if;
  elsif new.target = 'agent' then
    new.property_id := null;
    new.customer_id := null;
  else
    new.property_id := null;
    new.agent_id := null;
    -- Only an agent who has dealt with the customer may report them.
    if new.customer_id is distinct from auth.uid()
       and not exists (select 1 from public.conversations
                        where customer_id = new.customer_id and agent_id = auth.uid())
       and not exists (select 1 from public.inspections
                        where customer_id = new.customer_id and agent_id = auth.uid()) then
      raise exception 'You can only report customers you’ve dealt with.' using errcode = 'P0001';
    end if;
  end if;

  if coalesce(new.agent_id, new.customer_id) = new.reporter_id then
    raise exception 'You can’t report yourself or your own listings.' using errcode = 'P0001';
  end if;

  if (select count(*) from public.content_reports
       where reporter_id = new.reporter_id
         and created_at > now() - interval '1 day') >= 10 then
    raise exception 'You’ve sent a lot of reports today. Please try again tomorrow.'
      using errcode = 'P0001';
  end if;
  return new;
end $$;

-- -----------------------------------------------------------------------------
-- 2. The high-risk label
-- -----------------------------------------------------------------------------
alter table public.properties
  add column high_risk_at timestamptz,
  add column reports_cleared_at timestamptz;
alter table public.profiles
  add column high_risk_at timestamptz,
  add column reports_cleared_at timestamptz;

create index properties_high_risk_idx on public.properties (high_risk_at desc)
  where high_risk_at is not null;
create index profiles_high_risk_idx on public.profiles (high_risk_at desc)
  where high_risk_at is not null;

-- Only the server (the functions below) sets or clears the label; admins
-- go through admin_clear_high_risk so it is audited.
create or replace function public.protect_risk_flags()
returns trigger language plpgsql as $$
begin
  if not public.is_server() then
    if tg_op = 'INSERT' then
      new.high_risk_at := null;
      new.reports_cleared_at := null;
    else
      new.high_risk_at := old.high_risk_at;
      new.reports_cleared_at := old.reports_cleared_at;
    end if;
  end if;
  return new;
end $$;

create trigger properties_protect_risk before insert or update on public.properties
  for each row execute function public.protect_risk_flags();
create trigger profiles_protect_risk before insert or update on public.profiles
  for each row execute function public.protect_risk_flags();

-- An agent can archive a high-risk listing but not move it anywhere else
-- (back to draft or review) until an admin clears it. Runs with the
-- caller's rights, so is_privileged() sees who is really updating.
create or replace function public.guard_high_risk_listing()
returns trigger language plpgsql as $$
begin
  if old.high_risk_at is not null
     and new.status is distinct from old.status
     and new.status <> 'archived'
     and not public.is_privileged() then
    raise exception 'This listing was taken down after repeated reports. Contact Landora support to have it reviewed.'
      using errcode = 'P0001';
  end if;
  return new;
end $$;

create trigger properties_guard_high_risk before update on public.properties
  for each row execute function public.guard_high_risk_listing();

-- Reasons shown to the agent; also how admin_clear_high_risk recognises
-- listings the takedown hid.
create or replace function public.report_takedown_reason(p_kind text)
returns text language sql immutable as $$
  select case p_kind
    when 'listing' then 'Taken down after repeated reports. The Landora team is reviewing it.'
    else 'Hidden while your account is reviewed after repeated reports.'
  end
$$;

-- -----------------------------------------------------------------------------
-- 3. The threshold
-- -----------------------------------------------------------------------------
create or replace function public.report_threshold()
returns integer language sql immutable as $$ select 5 $$;

-- Distinct people whose reports about a listing or person still count.
create or replace function public.count_live_reports(
  p_target public.report_target, p_subject uuid, p_since timestamptz
) returns integer language sql stable security definer set search_path = public as $$
  select count(distinct reporter_id)::integer
    from public.content_reports
   where status <> 'dismissed'
     and created_at > coalesce(p_since, '-infinity'::timestamptz)
     and case p_target
           when 'listing' then target = 'listing' and property_id = p_subject
           else (target = 'agent' and agent_id = p_subject)
             or (target = 'customer' and customer_id = p_subject)
         end
$$;
revoke execute on function public.count_live_reports(public.report_target, uuid, timestamptz)
  from public, anon, authenticated;

-- After each report: once enough different people have reported the same
-- thing, take it down. Runs as the owner because reporters can't see each
-- other's reports or change the listing / account.
create or replace function public.apply_report_threshold()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_subject uuid := coalesce(new.property_id, new.agent_id, new.customer_id);
  v_cleared timestamptz;
  v_reporters integer;
begin
  if new.status <> 'open' then
    return null;
  end if;

  if new.target = 'listing' then
    select reports_cleared_at into v_cleared
      from public.properties where id = new.property_id and high_risk_at is null;
    if not found then
      return null;
    end if;
    v_reporters := public.count_live_reports('listing', new.property_id, v_cleared);
    if v_reporters < public.report_threshold() then
      return null;
    end if;
    -- The status change notifies the agent (after_listing_status).
    update public.properties
       set high_risk_at = now(),
           status = case when status in ('published', 'pending_review')
                         then 'rejected'::public.listing_status else status end,
           rejection_reason = case when status in ('published', 'pending_review')
                                   then public.report_takedown_reason('listing')
                                   else rejection_reason end
     where id = new.property_id;
  else
    v_subject := coalesce(new.agent_id, new.customer_id);
    select reports_cleared_at into v_cleared
      from public.profiles where id = v_subject and high_risk_at is null;
    if not found then
      return null;
    end if;
    v_reporters := public.count_live_reports(new.target, v_subject, v_cleared);
    if v_reporters < public.report_threshold() then
      return null;
    end if;
    update public.profiles
       set high_risk_at = now(),
           suspended_at = coalesce(suspended_at, now())
     where id = v_subject;
    -- Stops sign-in and token refresh, like the admin-users function's ban
    -- (a finite date: the auth server can't read 'infinity').
    update auth.users set banned_until = now() + interval '100 years' where id = v_subject;
    -- A banned agent's listings leave the marketplace with them.
    update public.properties
       set status = 'rejected',
           rejection_reason = public.report_takedown_reason('account')
     where agent_id = v_subject and status in ('published', 'pending_review');
    perform public.notify(v_subject, 'system', 'Your account has been suspended',
      'Several people reported your account, so it has been suspended while the Landora team reviews it. Contact support if you think this is a mistake.',
      null);
  end if;

  insert into public.admin_audit_log (actor_id, action, target_table, target_id, details)
  values (null, 'auto_high_risk',
          case when new.target = 'listing' then 'properties' else 'profiles' end,
          v_subject::text,
          jsonb_build_object('target', new.target, 'reporters', v_reporters));
  return null;
end $$;

create trigger content_reports_threshold
  after insert on public.content_reports
  for each row execute function public.apply_report_threshold();

-- Puts a listing the takedown hid back on the marketplace. Through review
-- (so the usual rules run); if it no longer passes them, back to draft.
create or replace function public.restore_taken_down_listing(p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  begin
    update public.properties set status = 'pending_review'
     where id = p_id and status = 'rejected';
    update public.properties set status = 'published'
     where id = p_id and status = 'pending_review';
  exception when others then
    update public.properties set status = 'draft', rejection_reason = null
     where id = p_id and status = 'rejected';
  end;
end $$;
revoke execute on function public.restore_taken_down_listing(uuid)
  from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 4. Admin review
-- -----------------------------------------------------------------------------

-- Everything labelled high risk, newest first.
create or replace function public.admin_high_risk()
returns table (
  target public.report_target, subject_id uuid, name text,
  flagged_at timestamptz, reports integer
) language plpgsql stable security definer set search_path = public as $$
begin
  perform public.require_admin();
  return query
    select 'listing'::public.report_target, p.id, p.title, p.high_risk_at,
           public.count_live_reports('listing', p.id, p.reports_cleared_at)
      from public.properties p
     where p.high_risk_at is not null
    union all
    select case when pr.role = 'agent' then 'agent' else 'customer' end::public.report_target,
           pr.id, pr.full_name, pr.high_risk_at,
           public.count_live_reports('agent', pr.id, pr.reports_cleared_at)
      from public.profiles pr
     where pr.high_risk_at is not null
     order by 4 desc;
end $$;

revoke execute on function public.admin_high_risk() from public, anon;
grant execute on function public.admin_high_risk() to authenticated;

-- Removes the label after review: restores what the takedown hid, lifts
-- the suspension and closes the open reports about it.
create or replace function public.admin_clear_high_risk(
  p_target public.report_target, p_subject uuid, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  v_note text := coalesce(nullif(btrim(coalesce(p_note, '')), ''),
                          'Reviewed after an automatic takedown.');
  v_listing record;
  v_owner uuid;
begin
  perform public.require_admin();

  if p_target = 'listing' then
    update public.properties
       set high_risk_at = null, reports_cleared_at = now()
     where id = p_subject and high_risk_at is not null
    returning agent_id into v_owner;
    if v_owner is null then
      raise exception 'This listing isn’t marked high risk.' using errcode = 'P0002';
    end if;
    if exists (select 1 from public.properties
                where id = p_subject and status = 'rejected'
                  and rejection_reason = public.report_takedown_reason('listing')) then
      perform public.restore_taken_down_listing(p_subject);
    end if;
    update public.content_reports
       set status = 'dismissed', resolution_note = v_note,
           resolved_by = auth.uid(), resolved_at = now()
     where status = 'open' and target = 'listing' and property_id = p_subject;
  else
    update public.profiles
       set high_risk_at = null, reports_cleared_at = now(), suspended_at = null
     where id = p_subject and high_risk_at is not null
    returning id into v_owner;
    if v_owner is null then
      raise exception 'This account isn’t marked high risk.' using errcode = 'P0002';
    end if;
    update auth.users set banned_until = null where id = p_subject;
    for v_listing in
      select id from public.properties
       where agent_id = p_subject and status = 'rejected' and high_risk_at is null
         and rejection_reason = public.report_takedown_reason('account')
    loop
      perform public.restore_taken_down_listing(v_listing.id);
    end loop;
    update public.content_reports
       set status = 'dismissed', resolution_note = v_note,
           resolved_by = auth.uid(), resolved_at = now()
     where status = 'open'
       and ((target = 'agent' and agent_id = p_subject)
         or (target = 'customer' and customer_id = p_subject));
    perform public.notify(p_subject, 'system', 'Your account has been restored',
      'The Landora team reviewed the reports about your account. You can use Landora again.',
      null);
  end if;

  insert into public.admin_audit_log (actor_id, action, target_table, target_id, details)
  values (auth.uid(), 'clear_high_risk',
          case when p_target = 'listing' then 'properties' else 'profiles' end,
          p_subject::text, jsonb_build_object('target', p_target, 'note', v_note));
end $$;

revoke execute on function public.admin_clear_high_risk(public.report_target, uuid, text)
  from public, anon;
grant execute on function public.admin_clear_high_risk(public.report_target, uuid, text)
  to authenticated;
