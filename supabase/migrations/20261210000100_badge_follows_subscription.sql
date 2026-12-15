-- 1. The verified badge follows the subscription.
--    Approval verifies an agent and opens a subscription. If that
--    subscription is cancelled or expires (and the agent has no other open
--    one), the badge is hidden; if it is reopened or paid, the badge comes
--    back as long as the verification application is approved.
-- 2. A passport photograph is required before an application can be
--    submitted (applications already submitted or approved are unaffected).

-- 1 ----------------------------------------------------------------------------
create or replace function public.sync_verified_badge()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status is not distinct from old.status then
    return new;
  end if;

  if new.status in ('cancelled', 'expired') then
    if exists (
      select 1 from public.subscriptions
       where agent_id = new.agent_id and id <> new.id
         and status in ('pending_payment', 'active')
    ) then
      return new;
    end if;
    update public.agent_profiles
       set is_verified = false, verified_at = null
     where id = new.agent_id and is_verified;
    if found then
      perform public.notify(new.agent_id, 'verification', 'Your verified badge is paused',
        case new.status
          when 'expired' then 'Your subscription expired. The badge returns when your plan is renewed.'
          else 'Your subscription was cancelled. The badge returns if your plan is reopened.'
        end,
        '/agent/verification');
    end if;
  elsif new.status in ('pending_payment', 'active')
        and old.status in ('cancelled', 'expired') then
    update public.agent_profiles
       set is_verified = true, verified_at = now()
     where id = new.agent_id and not is_verified
       and exists (
         select 1 from public.verification_applications
          where agent_id = new.agent_id and status = 'approved'
       );
    if found then
      perform public.notify(new.agent_id, 'verification', 'Your verified badge is back',
        'Your subscription was reopened.', '/agent/verification');
    end if;
  end if;
  return new;
end $$;

create trigger subscriptions_sync_badge after update of status on public.subscriptions
  for each row execute function public.sync_verified_badge();

-- Agents whose subscription had already ended keep no badge.
update public.agent_profiles a
   set is_verified = false, verified_at = null
 where a.is_verified
   and exists (select 1 from public.subscriptions s where s.agent_id = a.id)
   and not exists (
     select 1 from public.subscriptions s
      where s.agent_id = a.id and s.status in ('pending_payment', 'active')
   );

-- 2 ----------------------------------------------------------------------------
-- Same rules as before, with the passport photograph added to the required
-- documents.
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
      from unnest(array['passport_photo', 'government_id', 'proof_of_address']::public.verification_document_type[]) t(doc)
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

-- Phones often save photos as WebP; the app checks the file's bytes too.
update storage.buckets
   set allowed_mime_types = array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']
 where id = 'verification-documents';
