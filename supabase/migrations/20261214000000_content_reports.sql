-- Reports: signed-in users can flag a listing or an agent for the Landora
-- team to review.
--
--   * Anyone signed in and not suspended may report; never themselves or
--     their own listings.
--   * One open report per person per listing or agent, and at most 10 a day,
--     so the queue can't be flooded.
--   * Reporters see their own reports; only admins see everyone's, and only
--     admins close them (through admin_review_report, which is audited).

create type public.report_target as enum ('listing', 'agent');
create type public.report_status as enum ('open', 'resolved', 'dismissed');

create table public.content_reports (
  id               uuid primary key default gen_random_uuid(),
  reporter_id      uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  target           public.report_target not null,
  property_id      uuid references public.properties (id) on delete cascade,
  agent_id         uuid not null references public.agent_profiles (id) on delete cascade,
  reason           text not null check (reason in (
                     'scam', 'misleading', 'unavailable', 'duplicate', 'wrong_price',
                     'impersonation', 'abusive', 'unresponsive', 'inappropriate', 'other')),
  details          text not null default '' check (char_length(details) <= 1000),
  status           public.report_status not null default 'open',
  resolution_note  text check (char_length(resolution_note) <= 1000),
  resolved_by      uuid references auth.users (id) on delete set null,
  resolved_at      timestamptz,
  created_at       timestamptz not null default now(),
  -- A listing report names the listing; an agent report doesn't.
  constraint content_reports_target_shape
    check ((target = 'listing') = (property_id is not null)),
  -- "Something else" needs an explanation.
  constraint content_reports_other_explained
    check (reason <> 'other' or char_length(btrim(details)) >= 10)
);

-- One open report per person and listing / agent.
create unique index content_reports_one_open_idx
  on public.content_reports (reporter_id, target, coalesce(property_id, agent_id))
  where status = 'open';
create index content_reports_queue_idx on public.content_reports (status, created_at desc);
create index content_reports_agent_idx on public.content_reports (agent_id);

-- Fills in what the client must not choose, and refuses self-reports and
-- floods. Admins (and the service role) skip the checks. Runs with the
-- caller's rights, so is_privileged() sees who is really inserting.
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

  if new.property_id is not null then
    -- The listing's agent, whatever the client sent. Only listings the
    -- public can see may be reported.
    select agent_id into new.agent_id
      from public.properties
     where id = new.property_id and status = 'published';
    if new.agent_id is null then
      raise exception 'This listing can’t be reported.' using errcode = 'P0002';
    end if;
  end if;

  if new.agent_id = new.reporter_id then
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

create trigger content_reports_prepare
  before insert on public.content_reports
  for each row execute function public.prepare_content_report();

alter table public.content_reports enable row level security;

create policy "reports: read own or admin" on public.content_reports
  for select using (reporter_id = auth.uid() or public.is_admin());
create policy "reports: file own" on public.content_reports
  for insert with check (reporter_id = auth.uid() and public.is_active_user());
-- No update or delete policies: admins close reports through
-- admin_review_report below.

grant select, insert on public.content_reports to authenticated;

-- Closes an open report as resolved (action taken) or dismissed.
create or replace function public.admin_review_report(
  p_report_id uuid, p_status public.report_status, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  r public.content_reports;
begin
  perform public.require_admin();
  if p_status = 'open' then
    raise exception 'Choose resolved or dismissed.' using errcode = '22023';
  end if;
  update public.content_reports
     set status = p_status,
         resolution_note = nullif(btrim(coalesce(p_note, '')), ''),
         resolved_by = auth.uid(),
         resolved_at = now()
   where id = p_report_id and status = 'open'
  returning * into r;
  if r.id is null then
    raise exception 'This report has already been closed.' using errcode = 'P0002';
  end if;
  insert into public.admin_audit_log (actor_id, action, target_table, target_id, details)
  values (auth.uid(), 'review_report', 'content_reports', r.id::text,
          jsonb_build_object('status', p_status, 'target', r.target,
                             'property_id', r.property_id, 'agent_id', r.agent_id,
                             'note', r.resolution_note));
  perform public.notify(r.reporter_id, 'system', 'Thanks for your report',
    case p_status
      when 'resolved' then 'We looked into what you reported and took action.'
      else 'We looked into what you reported and found no breach of our rules.'
    end, null);
end $$;

revoke execute on function public.admin_review_report(uuid, public.report_status, text) from public, anon;
grant execute on function public.admin_review_report(uuid, public.report_status, text) to authenticated;
