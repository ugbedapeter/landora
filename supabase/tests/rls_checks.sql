-- Row-level security and business-rule checks for Landora.
-- Run by run.sh after the stub and all migrations. Any failed check raises
-- an exception whose message starts with "FAIL".

-- ---------------------------------------------------------------------------
-- Helpers (invoker rights: they run as whichever role is active)
-- ---------------------------------------------------------------------------
create or replace function tests.login(p_user uuid, p_app_role text default null)
returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    case when p_user is null then '{"role":"anon"}'
    else json_build_object('sub', p_user, 'role', 'authenticated',
           'app_metadata', json_build_object('role', p_app_role))::text end,
    true);
end $$;

-- The statement must fail.
create or replace function tests.expect_error(p_sql text, p_label text)
returns void language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    return;
  end;
  raise exception 'FAIL (should have been refused): %', p_label;
end $$;

-- The statement must succeed and affect exactly p_rows rows.
create or replace function tests.expect_rows(p_sql text, p_rows integer, p_label text)
returns void language plpgsql as $$
declare
  n integer;
begin
  execute p_sql;
  get diagnostics n = row_count;
  if n <> p_rows then
    raise exception 'FAIL: % — expected % row(s), got %', p_label, p_rows, n;
  end if;
end $$;

-- The query must return p_expected (compared as text).
create or replace function tests.expect_value(p_sql text, p_expected text, p_label text)
returns void language plpgsql as $$
declare
  v text;
begin
  execute p_sql into v;
  if v is distinct from p_expected then
    raise exception 'FAIL: % — expected %, got %', p_label, p_expected, v;
  end if;
end $$;

grant execute on all functions in schema tests to anon, authenticated;

-- A valid slot: tomorrow 10:00 and 11:00 Lagos time.
create or replace function tests.slot(p_hour integer, p_days integer default 1)
returns timestamptz language sql stable as $$
  select (date_trunc('day', now() at time zone 'Africa/Lagos')
          + make_interval(days => p_days, hours => p_hour)) at time zone 'Africa/Lagos'
$$;
grant execute on function tests.slot(integer, integer) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Seed data (as the database owner)
-- ---------------------------------------------------------------------------
-- c1/c2 customers, a1/a2 agents, x admin.
insert into auth.users (id, email, raw_user_meta_data, raw_app_meta_data) values
  ('00000000-0000-0000-0000-0000000000c1', 'c1@test.ng', '{"full_name":"Customer One","role":"customer"}', '{}'),
  ('00000000-0000-0000-0000-0000000000c2', 'c2@test.ng', '{"full_name":"Customer Two","role":"customer"}', '{}'),
  ('00000000-0000-0000-0000-0000000000a1', 'a1@test.ng', '{"full_name":"Agent One","role":"agent"}', '{}'),
  ('00000000-0000-0000-0000-0000000000a2', 'a2@test.ng', '{"full_name":"Agent Two","role":"agent"}', '{}'),
  -- Someone trying to register as admin through user metadata.
  ('00000000-0000-0000-0000-0000000000e1', 'evil@test.ng', '{"full_name":"Evil","role":"admin"}', '{}'),
  ('00000000-0000-0000-0000-0000000000ad', 'x@test.ng', '{"full_name":"Admin"}', '{"role":"admin"}');

select tests.expect_value($$select role::text from public.profiles where email = 'evil@test.ng'$$,
  'customer', 'sign-up cannot request the admin role');
select tests.expect_value($$select role::text from public.profiles where email = 'x@test.ng'$$,
  'admin', 'staff-assigned admin role is kept');

insert into public.properties (id, agent_id, title, description, category, transaction_type, price,
                               state, city, lga, address, status, amenities)
values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1',
   'Three bedroom flat in Yaba', repeat('Spacious and bright. ', 5), 'apartment', 'rent', 2500000,
   'Lagos', 'Yaba', 'Lagos Mainland', '12 Herbert Macaulay Way', 'published', '{wifi,parking}'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a1',
   'Draft listing in Surulere', '', 'apartment', 'rent', 1000000,
   'Lagos', 'Surulere', null, '', 'draft', '{}'),
  ('00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-0000000000a2',
   'Duplex in Lekki Phase 1', repeat('Lovely family home. ', 5), 'house', 'sale', 95000000,
   'Lagos', 'Lekki', 'Eti-Osa', '4 Admiralty Way', 'published', '{}');

insert into public.property_images (property_id, url, storage_path, position, is_cover)
select '00000000-0000-0000-0000-0000000000b1', 'https://example.com/' || g || '.jpg',
       '00000000-0000-0000-0000-0000000000a1/00000000-0000-0000-0000-0000000000b1/' || g || '.jpg', g, g = 0
  from generate_series(0, 2) g;

insert into storage.objects (bucket_id, name, owner) values
  ('property-images', '00000000-0000-0000-0000-0000000000a1/00000000-0000-0000-0000-0000000000b1/0.jpg',
   '00000000-0000-0000-0000-0000000000a1');

select tests.expect_value($$select count(*)::text from public.property_amenities
                             where property_id = '00000000-0000-0000-0000-0000000000b1'$$,
  '2', 'amenities are synced into property_amenities');

-- ---------------------------------------------------------------------------
-- Guests (anon)
-- ---------------------------------------------------------------------------
begin;
set local role anon;
select tests.login(null);
select tests.expect_value($$select count(*)::text from public.properties$$, '2',
  'guests see published listings only');
select tests.expect_value($$select count(*)::text from public.profiles$$, '0', 'guests see no profiles');
select tests.expect_value($$select count(*)::text from public.platform_settings$$, '1',
  'guests can read platform settings');
select tests.expect_error($$select public.start_conversation('00000000-0000-0000-0000-0000000000b1', 'hi')$$,
  'guests cannot start conversations');
select tests.expect_error($$select public.admin_dashboard()$$, 'guests cannot open the admin dashboard');
select tests.expect_error($$insert into public.favourites (user_id, property_id)
  values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b1')$$,
  'guests cannot add favourites');
commit;

-- ---------------------------------------------------------------------------
-- Customer one
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');

select tests.expect_error($$update public.profiles set role = 'admin'
  where id = '00000000-0000-0000-0000-0000000000c1'$$, 'customers cannot make themselves admin');
select tests.expect_error($$update public.profiles set role = 'agent'
  where id = '00000000-0000-0000-0000-0000000000c1'$$, 'customers cannot change role');
select tests.expect_rows($$update public.profiles set full_name = 'Customer 1'
  where id = '00000000-0000-0000-0000-0000000000c1'$$, 1, 'customers edit their own profile');
select tests.expect_rows($$update public.profiles set full_name = 'Hacked'
  where id = '00000000-0000-0000-0000-0000000000c2'$$, 0, 'customers cannot edit other profiles');
select tests.expect_value($$select count(*)::text from public.profiles$$, '1', 'customers see only their profile');

select tests.expect_error($$insert into public.agent_profiles (id, full_name)
  values ('00000000-0000-0000-0000-0000000000c1', 'Fake agent')$$, 'customers cannot create agent profiles');
select tests.expect_error($$insert into public.properties (agent_id, title, category, transaction_type)
  values ('00000000-0000-0000-0000-0000000000c1', 'My listing', 'house', 'sale')$$,
  'customers cannot create listings');
select tests.expect_rows($$update public.properties set price = 1
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 0, 'customers cannot edit listings');

select tests.expect_rows($$insert into public.favourites (user_id, property_id)
  values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b1')$$, 1,
  'customers save favourites');
select tests.expect_error($$insert into public.favourites (user_id, property_id)
  values ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000b1')$$,
  'customers cannot add favourites for others');

-- Messaging.
select tests.expect_error($$select public.start_conversation('00000000-0000-0000-0000-0000000000b2', 'Hello')$$,
  'conversations only start on published listings');
select tests.expect_error($$select public.start_conversation('00000000-0000-0000-0000-0000000000b1', '   ')$$,
  'empty messages are refused');
select public.start_conversation('00000000-0000-0000-0000-0000000000b1', 'Is this flat still available?');
select tests.expect_value($$select count(*)::text from public.conversation_summaries$$, '1',
  'customer sees their conversation');
select tests.expect_value($$select agent_id::text from public.conversations$$,
  '00000000-0000-0000-0000-0000000000a1', 'agent comes from the listing');
select tests.expect_value($$select unread_count::text from public.conversation_summaries$$, '0',
  'own messages are not unread');
select tests.expect_error($$insert into public.conversations (customer_id, agent_id)
  values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000a2')$$,
  'conversations cannot be inserted directly');
select tests.expect_error($$insert into public.messages (conversation_id, sender_id, body)
  select id, '00000000-0000-0000-0000-0000000000a1', 'spoofed' from public.conversations$$,
  'customers cannot send as the agent');
select tests.expect_rows($$update public.messages set body = 'edited'$$, 0, 'messages cannot be edited');
select tests.expect_rows($$delete from public.messages$$, 0, 'messages cannot be deleted');
select tests.expect_error($$select public.notify('00000000-0000-0000-0000-0000000000c1', 'system', 'x')$$,
  'clients cannot create notifications');
select tests.expect_error($$insert into public.notifications (user_id, type, title)
  values ('00000000-0000-0000-0000-0000000000c1', 'system', 'x')$$, 'clients cannot insert notifications');

-- Inspections.
select tests.expect_error(format($$insert into public.inspections (property_id, agent_id, customer_id, customer_name, customer_phone, scheduled_for)
  values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1',
          '00000000-0000-0000-0000-0000000000c1', 'C1', '08030000000', %L)$$, tests.slot(10, 0) - interval '1 day'),
  'inspections cannot be booked in the past');
select tests.expect_error(format($$insert into public.inspections (property_id, agent_id, customer_id, customer_name, customer_phone, scheduled_for)
  values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1',
          '00000000-0000-0000-0000-0000000000c1', 'C1', '08030000000', %L)$$, tests.slot(20)),
  'inspections must be within 9 AM to 5 PM');
select tests.expect_error(format($$insert into public.inspections (property_id, agent_id, customer_id, customer_name, customer_phone, scheduled_for)
  values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1',
          '00000000-0000-0000-0000-0000000000c1', 'C1', '08030000000', %L)$$, tests.slot(10, 90)),
  'inspections must be within 60 days');
insert into public.inspections (property_id, agent_id, customer_id, customer_name, customer_phone, scheduled_for, status)
values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a2',
        '00000000-0000-0000-0000-0000000000c1', 'C1', '08030000000', tests.slot(10), 'accepted');
select tests.expect_value($$select status::text || '/' || agent_id from public.inspections$$,
  'pending/00000000-0000-0000-0000-0000000000a1', 'new requests are pending, for the listing''s agent');
select tests.expect_error(format($$insert into public.inspections (property_id, agent_id, customer_id, customer_name, customer_phone, scheduled_for)
  values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1',
          '00000000-0000-0000-0000-0000000000c1', 'C1', '08030000000', %L)$$, tests.slot(11)),
  'one active request per customer and listing');
select tests.expect_error($$update public.inspections set status = 'accepted'$$,
  'customers cannot accept their own request');
select tests.expect_error($$update public.inspections set scheduled_for = scheduled_for + interval '1 hour'$$,
  'customers cannot move the time directly');

-- Admin functions and payments.
select tests.expect_error($$select public.admin_dashboard()$$, 'customers cannot open the admin dashboard');
select tests.expect_error($$select public.admin_reports()$$, 'customers cannot open admin reports');
select tests.expect_error($$insert into public.subscription_payments (subscription_id, provider_reference, amount, status, verified_at)
  values (gen_random_uuid(), 'fake', 15000, 'succeeded', now())$$, 'clients cannot record payments');
select tests.expect_rows($$update public.platform_settings set announcement = 'hacked'$$, 0,
  'customers cannot change settings');
select tests.expect_error($$insert into public.advertisements (title, placement, starts_at, ends_at)
  values ('Spam ad', 'home_banner', now(), now() + interval '1 day')$$, 'customers cannot create ads');
commit;

-- ---------------------------------------------------------------------------
-- Customer two (not a participant)
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c2', 'customer');
select tests.expect_value($$select count(*)::text from public.conversations$$, '0',
  'non-participants see no conversations');
select tests.expect_value($$select count(*)::text from public.messages$$, '0', 'non-participants see no messages');
select tests.expect_value($$select count(*)::text from public.conversation_summaries$$, '0',
  'non-participants see no conversation summaries');
select tests.expect_value($$select count(*)::text from public.inspections$$, '0', 'non-participants see no inspections');
select tests.expect_value($$select count(*)::text from public.favourites$$, '0', 'favourites are private');
select tests.expect_value($$select count(*)::text from public.notifications$$, '0', 'notifications are private');
select tests.expect_rows($$update public.inspections set status = 'cancelled'$$, 0,
  'non-participants cannot change inspections');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c2', 'customer');
select tests.expect_error(
  $$insert into public.messages (conversation_id, sender_id, body)
    values ((select id from public.conversations limit 1), '00000000-0000-0000-0000-0000000000c2', 'hi')$$,
  'non-participants cannot post');
commit;

-- Look up the conversation id as the owner for the next check.
select set_config('tests.conv', (select id::text from public.conversations limit 1), false);

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c2', 'customer');
select tests.expect_error(format($$insert into public.messages (conversation_id, sender_id, body)
  values (%L, '00000000-0000-0000-0000-0000000000c2', 'intruding')$$, current_setting('tests.conv')),
  'non-participants cannot post even with the id');
select tests.expect_error(format($$select public.mark_conversation_read(%L)$$, current_setting('tests.conv')),
  'non-participants cannot mark read');
commit;

-- ---------------------------------------------------------------------------
-- Agent one
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a1', 'agent');

select tests.expect_value($$select count(*)::text from public.notifications where type = 'message'$$, '1',
  'the agent is notified of the new message');
select tests.expect_value($$select count(*)::text from public.notifications where type = 'inspection'$$, '1',
  'the agent is notified of the inspection request');
select tests.expect_value($$select unread_count::text from public.conversation_summaries$$, '1',
  'the agent has one unread message');
select tests.expect_value(format($$select public.mark_conversation_read(%L)::text$$, current_setting('tests.conv')),
  '1', 'the agent marks the message read');
select tests.expect_rows(format($$insert into public.messages (conversation_id, sender_id, body)
  values (%L, '00000000-0000-0000-0000-0000000000a1', 'Yes, it is. When would you like to view?')$$,
  current_setting('tests.conv')), 1, 'the agent replies');

-- Listings.
select tests.expect_error($$update public.properties set status = 'published'
  where id = '00000000-0000-0000-0000-0000000000b2'$$, 'agents cannot publish their own listings');
select tests.expect_error($$update public.properties set status = 'pending_review'
  where id = '00000000-0000-0000-0000-0000000000b2'$$, 'incomplete listings cannot be submitted');
select tests.expect_rows($$update public.properties set is_featured = true
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 1, 'agent update runs…');
select tests.expect_value($$select is_featured::text from public.properties
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 'false', '…but agents cannot feature listings');
select tests.expect_rows($$update public.properties set price = 1
  where id = '00000000-0000-0000-0000-0000000000b3'$$, 0, 'agents cannot edit other agents'' listings');
select tests.expect_error($$update public.properties set amenities = '{teleporter}'
  where id = '00000000-0000-0000-0000-0000000000b2'$$, 'unknown amenities are refused');

-- Verification.
select tests.expect_rows($$update public.agent_profiles set is_verified = true
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 1, 'agent profile update runs…');
select tests.expect_value($$select is_verified::text from public.agent_profiles
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 'false', '…but agents cannot verify themselves');
insert into public.verification_applications (agent_id, status) values ('00000000-0000-0000-0000-0000000000a1', 'approved');
select tests.expect_value($$select status::text from public.verification_applications$$, 'draft',
  'applications always start as drafts');
select tests.expect_error($$update public.verification_applications set status = 'approved'$$,
  'agents cannot approve their own application');

-- Inspections: accept the customer's request.
select tests.expect_rows($$update public.inspections set status = 'accepted', response_note = 'See you then'$$, 1,
  'the agent accepts');
select tests.expect_error($$update public.inspections set status = 'completed'$$,
  'future inspections cannot be completed');
select tests.expect_error(format($$update public.inspections set status = 'rescheduled', proposed_for = %L$$,
  tests.slot(23)), 'proposed times must be valid slots');
select tests.expect_rows(format($$update public.inspections set status = 'rescheduled', proposed_for = %L$$,
  tests.slot(14)), 1, 'the agent proposes a new time');

-- Storage.
select tests.expect_rows($$insert into storage.objects (bucket_id, name)
  values ('property-images', '00000000-0000-0000-0000-0000000000a1/00000000-0000-0000-0000-0000000000b1/new.jpg')$$,
  1, 'agents upload into their own listing folder');
select tests.expect_error($$insert into storage.objects (bucket_id, name)
  values ('property-images', '00000000-0000-0000-0000-0000000000a1/00000000-0000-0000-0000-0000000000b3/x.jpg')$$,
  'agents cannot upload into another agent''s listing folder');
select tests.expect_error($$insert into storage.objects (bucket_id, name)
  values ('property-images', '00000000-0000-0000-0000-0000000000a2/00000000-0000-0000-0000-0000000000b3/x.jpg')$$,
  'agents cannot upload into another user''s folder');
select tests.expect_rows($$update storage.objects set name = name || '.bak'$$, 0, 'files cannot be overwritten');

select tests.expect_error($$select public.admin_dashboard()$$, 'agents cannot open the admin dashboard');
commit;

-- Agent two cannot touch agent one's files or customers.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a2', 'agent');
select tests.expect_rows($$delete from storage.objects where bucket_id = 'property-images'$$, 0,
  'agents cannot delete other users'' files');
select tests.expect_value($$select count(*)::text from public.conversations$$, '0',
  'other agents see no conversations');
select tests.expect_value($$select count(*)::text from public.properties$$, '2',
  'agents see published listings and their own, not other agents'' drafts');
commit;

-- Customer accepts the proposed time.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');
select tests.expect_rows($$update public.inspections set status = 'accepted'$$, 1, 'the customer accepts the new time');
select tests.expect_value($$select (scheduled_for = tests.slot(14))::text || '/' || (proposed_for is null)::text
  from public.inspections$$, 'true/true', 'accepting moves the inspection to the proposed time');
select tests.expect_value($$select count(*)::text from public.notifications where type = 'inspection'$$, '2',
  'the customer was notified of the acceptance and the new time');
commit;

-- ---------------------------------------------------------------------------
-- Admin
-- ---------------------------------------------------------------------------
-- Prepare a complete, submitted application and a subscription awaiting payment.
update public.verification_applications
   set plan_id = 'plan-monthly-15000', legal_name = 'Agent One', id_kind = 'nin',
       id_number = '12345678901', phone = '08030000000',
       office_address = '10 Allen Avenue, Ikeja', state = 'Lagos';
insert into public.verification_documents (application_id, type, file_name, storage_path)
select a.id, t::public.verification_document_type, t || '.pdf', a.agent_id || '/' || t || '.pdf'
  from public.verification_applications a, unnest(array['government_id', 'proof_of_address']) t;
select tests.expect_error($$update public.verification_applications set status = 'submitted'$$,
  'applications need a passport photograph');
insert into public.verification_documents (application_id, type, file_name, storage_path)
select id, 'passport_photo', 'me.jpg', agent_id || '/me.jpg' from public.verification_applications;
update public.verification_applications set status = 'submitted';
insert into public.subscriptions (id, agent_id, plan_id, status)
values ('00000000-0000-0000-0000-00000000005b', '00000000-0000-0000-0000-0000000000a2',
        'plan-monthly-15000', 'pending_payment');

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select tests.expect_value($$select (public.admin_dashboard() ->> 'published_properties')$$, '2',
  'admins get platform totals');
select tests.expect_value($$select jsonb_typeof(public.admin_reports() -> 'growth')$$, 'array', 'admins get reports');
select tests.expect_value($$select count(*)::text from public.conversations$$, '0',
  'admins cannot read private conversations');
select tests.expect_value($$select count(*)::text from public.profiles$$, '6', 'admins see every profile');

select tests.expect_error($$update public.properties set status = 'rejected'
  where id = '00000000-0000-0000-0000-0000000000b3'$$, 'rejections need a reason');
select tests.expect_rows($$update public.properties set status = 'rejected', rejection_reason = 'Photos are unclear'
  where id = '00000000-0000-0000-0000-0000000000b3'$$, 1, 'admins take down a listing with a reason');
select tests.expect_rows($$update public.properties set is_featured = true
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 1, 'admins feature a listing');
select tests.expect_value($$select is_featured::text from public.properties
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 'true', 'featured flag saved');

select tests.expect_error($$update public.verification_applications set status = 'rejected'$$,
  'rejecting an application needs a note');
select tests.expect_rows($$update public.verification_applications set status = 'under_review'$$, 1,
  'admins start reviewing');

select tests.expect_error($$update public.subscriptions set status = 'active'$$,
  'subscriptions cannot be activated without a verified payment');
select tests.expect_rows($$update public.subscriptions set status = 'cancelled'$$, 1, 'admins cancel a subscription');
select tests.expect_rows($$update public.platform_settings set announcement = 'Welcome to Landora'$$, 1,
  'admins update settings');
select tests.expect_rows($$insert into public.advertisements (title, placement, starts_at, ends_at, is_active)
  values ('Live ad', 'home_banner', now() - interval '1 day', now() + interval '1 day', true),
         ('Future ad', 'explore_top', now() + interval '5 days', now() + interval '9 days', true)$$, 2,
  'admins create ads');
select tests.expect_error($$insert into public.advertisements (title, placement, starts_at, ends_at, target_url)
  values ('Bad link', 'home_banner', now(), now() + interval '1 day', 'javascript:alert(1)')$$,
  'ad links must be https');
select tests.expect_value($$select count(*)::text from public.admin_audit_log$$, '7',
  'admin changes are audited');
commit;

begin;
set local role anon;
select tests.login(null);
select tests.expect_value($$select string_agg(title, ',') from public.advertisements$$, 'Live ad',
  'guests only see live ads');
commit;

-- Paid subscription: only with a verified payment (service role / server).
insert into public.subscriptions (id, agent_id, plan_id, status)
values ('00000000-0000-0000-0000-00000000005c', '00000000-0000-0000-0000-0000000000a2',
        'plan-monthly-15000', 'pending_payment');
select tests.expect_error($$update public.subscriptions set status = 'active'
  where id = '00000000-0000-0000-0000-00000000005c'$$, 'even the server cannot activate without a payment');
insert into public.subscription_payments (subscription_id, provider_reference, amount, status, verified_at)
values ('00000000-0000-0000-0000-00000000005c', 'ref_test_1', 15000, 'succeeded', now());
select tests.expect_rows($$update public.subscriptions set status = 'active'
  where id = '00000000-0000-0000-0000-00000000005c'$$, 1, 'a verified payment allows activation');

-- ---------------------------------------------------------------------------
-- The verified badge follows the subscription
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select tests.expect_rows($$update public.verification_applications set status = 'approved'
  where agent_id = '00000000-0000-0000-0000-0000000000a1'$$, 1, 'admins approve an application');
select tests.expect_value($$select is_verified::text from public.agent_profiles
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 'true', 'approval verifies the agent');
select tests.expect_rows($$update public.subscriptions set status = 'cancelled'
  where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'pending_payment'$$, 1,
  'admins cancel the new subscription');
select tests.expect_value($$select is_verified::text from public.agent_profiles
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 'false', 'cancelling hides the verified badge');
select tests.expect_value($$select bool_and(not agent_verified)::text from public.properties
  where agent_id = '00000000-0000-0000-0000-0000000000a1'$$, 'true', 'and the badge leaves the agent’s listings');
select tests.expect_rows($$update public.subscriptions set status = 'pending_payment'
  where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'cancelled'$$, 1,
  'admins reopen the subscription');
select tests.expect_value($$select is_verified::text from public.agent_profiles
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 'true', 'reopening restores the badge');
commit;

-- ---------------------------------------------------------------------------
-- Paid placements: review first, then only a verified payment activates
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a1', 'agent');
select tests.expect_value($$select amount::text from public.request_listing_promotion(
    '00000000-0000-0000-0000-0000000000b1', 'promoted', 2)$$,
  '20000.00', 'the price comes from platform settings');
select tests.expect_error($$select public.request_listing_promotion(
    '00000000-0000-0000-0000-0000000000b1', 'promoted', 1)$$, 'one open request per listing and kind');
select tests.expect_error($$select public.request_listing_promotion(
    '00000000-0000-0000-0000-0000000000b2', 'featured', 1)$$, 'drafts cannot be promoted');
select tests.expect_error($$select public.request_listing_promotion(
    '00000000-0000-0000-0000-0000000000b1', 'featured', 3)$$, 'only 1, 2 or 4 weeks');
select tests.expect_rows($$update public.listing_promotions set status = 'active'$$, 0,
  'agents cannot change their request status');
select tests.expect_rows($$update public.properties set promoted_until = now() + interval '1 year'
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 1, 'the listing update itself is allowed');
select tests.expect_value($$select promoted_until::text from public.properties
  where id = '00000000-0000-0000-0000-0000000000b1'$$, null, 'but agents cannot set a promotion window');
select tests.expect_error($$insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
  select agent_id, 'listing_promotion', id, amount, 'ref_fake', 'succeeded', now() from public.listing_promotions$$,
  'clients cannot record payments');
select tests.expect_error($$select public.activate_paid_request('listing_promotion',
  (select id from public.listing_promotions limit 1), 1000000)$$, 'clients cannot activate requests');
commit;

select set_config('tests.promo', (select id::text from public.listing_promotions limit 1), false);

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a2', 'agent');
select tests.expect_value($$select count(*)::text from public.listing_promotions$$, '0',
  'agents cannot see other agents’ requests');
select tests.expect_error($$select public.request_listing_promotion(
    '00000000-0000-0000-0000-0000000000b1', 'featured', 1)$$, 'agents cannot promote others’ listings');
select tests.expect_error($$select public.admin_review_paid_request('listing_promotion',
  current_setting('tests.promo')::uuid, true)$$, 'agents cannot review requests');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');
select tests.expect_error($$select public.request_listing_promotion(
    '00000000-0000-0000-0000-0000000000b1', 'featured', 1)$$, 'customers cannot promote listings');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select tests.expect_error($$select public.admin_review_paid_request('listing_promotion',
  current_setting('tests.promo')::uuid, false, 'no')$$, 'declining needs a reason');
select public.admin_review_paid_request('listing_promotion', current_setting('tests.promo')::uuid, true);
select tests.expect_value($$select status::text from public.listing_promotions
  where id = current_setting('tests.promo')::uuid$$, 'approved', 'admins approve requests');
select tests.expect_value($$select promoted_now::text from public.property_listings
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 'false', 'approval alone does not promote');
commit;

-- The payments Edge Function (service role) records a verified charge.
insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
values ('00000000-0000-0000-0000-0000000000a1', 'listing_promotion',
        current_setting('tests.promo')::uuid, 20000, 'ref_promo_1', 'succeeded', now());
select tests.expect_value($$select status::text from public.listing_promotions
  where id = current_setting('tests.promo')::uuid$$, 'active', 'a verified payment activates the request');

begin;
set local role anon;
select tests.login(null);
select tests.expect_value($$select promoted_now::text from public.property_listings
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 'true', 'the paid listing is promoted');
commit;

-- Adverts: anyone signed in can apply; same review → pay flow.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');
select tests.expect_error($$select public.apply_for_advert('Home surveys', '', null,
  'http://insecure.example', 'home_banner', 1)$$, 'advert links must be https');
select tests.expect_value($$select status::text from public.apply_for_advert('Home surveys',
  'Fast and verified.', null, 'https://surveys.example', 'home_banner', 1)$$, 'pending_review',
  'customers can apply');
select tests.expect_rows($$update public.ad_applications set amount = 1$$, 0,
  'applicants cannot change the price');
commit;

select set_config('tests.adapp', (select id::text from public.ad_applications limit 1), false);

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c2', 'customer');
select tests.expect_value($$select count(*)::text from public.ad_applications$$, '0',
  'users cannot see others’ applications');
select tests.expect_error($$select public.cancel_paid_request('advertisement',
  current_setting('tests.adapp')::uuid)$$, 'users cannot cancel others’ applications');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select public.admin_review_paid_request('advertisement', current_setting('tests.adapp')::uuid, true);
commit;

insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
values ('00000000-0000-0000-0000-0000000000c1', 'advertisement',
        current_setting('tests.adapp')::uuid, 15000, 'ref_ad_1', 'succeeded', now());

begin;
set local role anon;
select tests.login(null);
select tests.expect_value($$select count(*)::text from public.advertisements where title = 'Home surveys'$$,
  '1', 'a paid advert goes live');
commit;

-- ---------------------------------------------------------------------------
-- Suspension
-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- Agents pay for, renew and lose their subscription
-- ---------------------------------------------------------------------------
-- a1 has an approved application and a subscription awaiting payment (above).
-- The payments Edge Function (service role) records a verified charge.
insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
select '00000000-0000-0000-0000-0000000000a1', 'subscription', s.id, p.monthly_price,
       'lnd_test_sub_1', 'succeeded', now()
  from public.subscriptions s join public.subscription_plans p on p.id = s.plan_id
 where s.agent_id = '00000000-0000-0000-0000-0000000000a1' and s.status = 'pending_payment';
select tests.expect_value($$select status::text from public.subscriptions
  where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active'$$, 'active',
  'a verified subscription payment activates the plan');
select tests.expect_value($$select (current_period_end between now() + interval '27 days' and now() + interval '32 days')::text
  from public.subscriptions where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active'$$,
  'true', 'for one month');
select tests.expect_value($$select count(*)::text from public.subscription_payments sp
  join public.subscriptions s on s.id = sp.subscription_id
  where s.agent_id = '00000000-0000-0000-0000-0000000000a1'$$, '1', 'and records the subscription payment');

-- Renewing early adds a month to the end of the paid period.
insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
select '00000000-0000-0000-0000-0000000000a1', 'subscription', s.id, p.monthly_price,
       'lnd_test_sub_2', 'succeeded', now()
  from public.subscriptions s join public.subscription_plans p on p.id = s.plan_id
 where s.agent_id = '00000000-0000-0000-0000-0000000000a1' and s.status = 'active';
select tests.expect_value($$select (current_period_end > now() + interval '55 days')::text
  from public.subscriptions where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active'$$,
  'true', 'renewing early extends the paid period');
-- Replaying the same charge changes nothing.
update public.payments set status = 'pending', verified_at = null where reference = 'lnd_test_sub_2';
update public.payments set status = 'succeeded', verified_at = now() where reference = 'lnd_test_sub_2';
select tests.expect_value($$select (current_period_end < now() + interval '64 days')::text
  from public.subscriptions where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active'$$,
  'true', 'a replayed charge is counted once');
select tests.expect_error($$insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
  select '00000000-0000-0000-0000-0000000000a1', 'subscription', id, 1, 'lnd_test_sub_low', 'succeeded', now()
    from public.subscriptions where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active'$$,
  'an underpayment does not renew');

-- Reminder three days before the end, then expiry pauses the badge.
update public.subscriptions set current_period_end = now() + interval '2 days'
 where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active';
select public.expire_due_subscriptions();
select tests.expect_value($$select count(*)::text from public.notifications
  where user_id = '00000000-0000-0000-0000-0000000000a1' and title = 'Your subscription ends soon'$$, '1',
  'agents are reminded before the plan ends');
select public.expire_due_subscriptions();
select tests.expect_value($$select count(*)::text from public.notifications
  where user_id = '00000000-0000-0000-0000-0000000000a1' and title = 'Your subscription ends soon'$$, '1',
  'only once per period');
update public.subscriptions set current_period_end = now() - interval '1 minute'
 where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active';
select tests.expect_value($$select public.expire_due_subscriptions()::text$$, '1', 'ended plans expire');
select tests.expect_value($$select is_verified::text from public.agent_profiles
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 'false', 'expiry pauses the verified badge');

-- Paying again brings the plan and the badge back.
insert into public.payments (user_id, purpose, request_id, amount, reference, status, verified_at)
select '00000000-0000-0000-0000-0000000000a1', 'subscription', s.id, p.monthly_price,
       'lnd_test_sub_3', 'succeeded', now()
  from public.subscriptions s join public.subscription_plans p on p.id = s.plan_id
 where s.agent_id = '00000000-0000-0000-0000-0000000000a1' and s.status = 'expired';
select tests.expect_value($$select is_verified::text from public.agent_profiles
  where id = '00000000-0000-0000-0000-0000000000a1'$$, 'true', 'renewing after expiry restores the badge');

-- The ₦20,000 plan covers 3 months per payment.
select tests.expect_value($$select period_months::text from public.subscription_plans
  where id = 'plan-monthly-20000'$$, '3', 'the ₦20,000 plan is a 3-month plan');
insert into public.payments (user_id, purpose, request_id, plan_id, amount, reference, status, verified_at)
select '00000000-0000-0000-0000-0000000000a1', 'subscription', s.id, 'plan-monthly-20000', 20000,
       'lnd_test_sub_4', 'succeeded', now()
  from public.subscriptions s
 where s.agent_id = '00000000-0000-0000-0000-0000000000a1' and s.status = 'active';
select tests.expect_value($$select (plan_id = 'plan-monthly-20000'
    and current_period_end between now() + interval '115 days' and now() + interval '125 days')::text
  from public.subscriptions where agent_id = '00000000-0000-0000-0000-0000000000a1' and status = 'active'$$,
  'true', 'one payment on a 3-month plan adds 3 months to the paid period');
select tests.expect_value($$select (sp.period_end - sp.period_start between interval '89 days' and interval '92 days')::text
  from public.subscription_payments sp where sp.provider_reference = 'lnd_test_sub_4'$$,
  'true', 'and records a 3-month period');

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a1', 'agent');
select tests.expect_error($$select public.expire_due_subscriptions()$$, 'clients cannot run the expiry job');
select tests.expect_error($$select public.activate_subscription_payment(p) from public.payments p limit 1$$,
  'clients cannot activate subscriptions');
commit;

-- ---------------------------------------------------------------------------
-- Reports
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');
-- The client's agent_id and status are overwritten from the listing.
select tests.expect_rows($$insert into public.content_reports (target, property_id, agent_id, reason, status)
  values ('listing', '00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a2', 'scam', 'resolved')$$,
  1, 'customers can report a published listing');
select tests.expect_value($$select agent_id::text || ' ' || status::text from public.content_reports
  where property_id = '00000000-0000-0000-0000-0000000000b1'$$,
  '00000000-0000-0000-0000-0000000000a1 open', 'the report is open and names the listing''s agent');
select tests.expect_error($$insert into public.content_reports (target, property_id, agent_id, reason)
  values ('listing', '00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1', 'duplicate')$$,
  'one open report per listing and person');
select tests.expect_error($$insert into public.content_reports (target, property_id, agent_id, reason)
  values ('listing', '00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a1', 'scam')$$,
  'drafts cannot be reported');
select tests.expect_error($$insert into public.content_reports (target, agent_id, reason)
  values ('agent', '00000000-0000-0000-0000-0000000000a2', 'other')$$,
  '"something else" needs details');
select tests.expect_rows($$insert into public.content_reports (target, agent_id, reason, details)
  values ('agent', '00000000-0000-0000-0000-0000000000a2', 'unresponsive', 'Never replies to messages.')$$,
  1, 'customers can report an agent');
select tests.expect_rows($$update public.content_reports set status = 'dismissed'$$, 0,
  'reporters cannot close their own reports');
select tests.expect_error($$select public.admin_review_report(id, 'dismissed', null)
  from public.content_reports limit 1$$, 'customers cannot review reports');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a1', 'agent');
select tests.expect_value($$select count(*)::text from public.content_reports$$, '0',
  'agents cannot see reports about them');
select tests.expect_error($$insert into public.content_reports (target, agent_id, reason)
  values ('agent', '00000000-0000-0000-0000-0000000000a1', 'scam')$$,
  'agents cannot report themselves');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select tests.expect_value($$select count(*)::text from public.content_reports$$, '2',
  'admins see every report');
select public.admin_review_report(id, 'resolved', 'Listing taken down.')
  from public.content_reports where target = 'listing';
select tests.expect_value($$select status::text from public.content_reports where target = 'listing'$$,
  'resolved', 'admins can close a report');
select tests.expect_error($$select public.admin_review_report(id, 'dismissed', null)
  from public.content_reports where target = 'listing'$$, 'a closed report stays closed');
commit;

update public.profiles set suspended_at = now() where id = '00000000-0000-0000-0000-0000000000c2';

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c2', 'customer');
select tests.expect_error($$select public.start_conversation('00000000-0000-0000-0000-0000000000b1', 'Hello')$$,
  'suspended users cannot message');
select tests.expect_error($$insert into public.favourites (user_id, property_id)
  values ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000b1')$$,
  'suspended users cannot save favourites');
select tests.expect_error($$insert into public.content_reports (target, agent_id, reason)
  values ('agent', '00000000-0000-0000-0000-0000000000a1', 'scam')$$,
  'suspended users cannot file reports');
select tests.expect_error($$update public.profiles set suspended_at = null
  where id = '00000000-0000-0000-0000-0000000000c2'$$, 'suspended users cannot lift their suspension');
commit;

-- ---------------------------------------------------------------------------
-- Repeated reports: 5 different people → taken down and labelled high risk
-- ---------------------------------------------------------------------------
insert into auth.users (id, email, raw_user_meta_data, raw_app_meta_data) values
  ('00000000-0000-0000-0000-0000000000f1', 'r1@test.ng', '{"full_name":"Reporter 1","role":"customer"}', '{}'),
  ('00000000-0000-0000-0000-0000000000f2', 'r2@test.ng', '{"full_name":"Reporter 2","role":"customer"}', '{}'),
  ('00000000-0000-0000-0000-0000000000f3', 'r3@test.ng', '{"full_name":"Reporter 3","role":"customer"}', '{}'),
  ('00000000-0000-0000-0000-0000000000f4', 'r4@test.ng', '{"full_name":"Reporter 4","role":"customer"}', '{}'),
  ('00000000-0000-0000-0000-0000000000f5', 'r5@test.ng', '{"full_name":"Reporter 5","role":"customer"}', '{}');

-- b1 already has c1's (resolved) report: resolved reports still count.
begin;
set local role authenticated;
do $$
begin
  for i in 1..3 loop
    perform tests.login(('00000000-0000-0000-0000-0000000000f' || i)::uuid, 'customer');
    insert into public.content_reports (target, property_id, reason)
    values ('listing', '00000000-0000-0000-0000-0000000000b1', 'scam');
  end loop;
end $$;
commit;
select tests.expect_value($$select status::text || ' ' || (high_risk_at is null)::text
  from public.properties where id = '00000000-0000-0000-0000-0000000000b1'$$,
  'published true', 'four reports leave a listing up');

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000f4', 'customer');
insert into public.content_reports (target, property_id, reason)
values ('listing', '00000000-0000-0000-0000-0000000000b1', 'misleading');
commit;
select tests.expect_value($$select status::text || ' ' || (high_risk_at is not null)::text
  from public.properties where id = '00000000-0000-0000-0000-0000000000b1'$$,
  'rejected true', 'the fifth person''s report takes the listing down as high risk');

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a1', 'agent');
select tests.expect_error($$update public.properties set status = 'draft'
  where id = '00000000-0000-0000-0000-0000000000b1'$$,
  'agents cannot move a high-risk listing back to draft');
update public.properties set high_risk_at = null, title = 'Three bedroom flat in Yaba, renovated'
 where id = '00000000-0000-0000-0000-0000000000b1';
select tests.expect_value($$select (high_risk_at is not null)::text from public.properties
  where id = '00000000-0000-0000-0000-0000000000b1'$$, 'true', 'agents cannot clear the label');
select tests.expect_error($$select public.admin_clear_high_risk('listing', '00000000-0000-0000-0000-0000000000b1', null)$$,
  'agents cannot call admin_clear_high_risk');
select tests.expect_error($$select * from public.admin_high_risk()$$, 'agents cannot list high-risk items');
-- Agents can report customers only after dealing with them.
select tests.expect_error($$insert into public.content_reports (target, customer_id, reason)
  values ('customer', '00000000-0000-0000-0000-0000000000f5', 'abusive')$$,
  'agents cannot report customers they have not dealt with');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select tests.expect_value($$select target::text || ' ' || reports::text from public.admin_high_risk()$$,
  'listing 5', 'admins see high-risk listings with their report count');
select public.admin_clear_high_risk('listing', '00000000-0000-0000-0000-0000000000b1', 'Checked with the agent.');
select tests.expect_value($$select status::text || ' ' || (high_risk_at is null)::text
  from public.properties where id = '00000000-0000-0000-0000-0000000000b1'$$,
  'published true', 'clearing the label puts the listing back');
select tests.expect_value($$select count(*)::text from public.content_reports
  where property_id = '00000000-0000-0000-0000-0000000000b1' and status = 'open'$$,
  '0', 'and closes the open reports about it');
commit;

-- Agent a2 already has c1's open report; four more people ban the account.
begin;
set local role authenticated;
do $$
begin
  for i in 1..4 loop
    perform tests.login(('00000000-0000-0000-0000-0000000000f' || i)::uuid, 'customer');
    insert into public.content_reports (target, agent_id, reason)
    values ('agent', '00000000-0000-0000-0000-0000000000a2', 'scam');
  end loop;
end $$;
commit;
select tests.expect_value($$select (p.high_risk_at is not null and p.suspended_at is not null
    and u.banned_until > now())::text
  from public.profiles p join auth.users u on u.id = p.id
  where p.id = '00000000-0000-0000-0000-0000000000a2'$$,
  'true', 'five reports suspend, ban and label the agent');
select tests.expect_value($$select status::text from public.properties
  where id = '00000000-0000-0000-0000-0000000000b3'$$,
  'rejected', 'a banned agent''s listings are hidden');

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select public.admin_clear_high_risk('agent', '00000000-0000-0000-0000-0000000000a2', null);
select tests.expect_value($$select (high_risk_at is null and suspended_at is null)::text
  from public.profiles where id = '00000000-0000-0000-0000-0000000000a2'$$,
  'true', 'clearing an account lifts the suspension');
-- b3 has no photos, so it can't pass review again and goes back to draft.
select tests.expect_value($$select status::text from public.properties
  where id = '00000000-0000-0000-0000-0000000000b3'$$,
  'draft', 'hidden listings that no longer pass review return to draft');
select tests.expect_error($$select public.admin_clear_high_risk('agent', '00000000-0000-0000-0000-0000000000a2', null)$$,
  'an account that isn''t high risk can''t be cleared');
commit;
select tests.expect_value($$select (banned_until is null)::text from auth.users
  where id = '00000000-0000-0000-0000-0000000000a2'$$, 'true', 'and the sign-in ban');

-- ---------------------------------------------------------------------------
-- View counts
-- ---------------------------------------------------------------------------
-- Looks an advert up whether or not the caller can see it.
create or replace function tests.ad_id(p_title text) returns uuid
language sql security definer as $$
  select id from public.advertisements where title = p_title
$$;
grant execute on function tests.ad_id(text) to anon, authenticated;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1');
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1');
-- b3 went back to draft above: unpublished listings aren't counted.
select public.record_listing_view('00000000-0000-0000-0000-0000000000b3');
select public.record_ad_view(tests.ad_id('Live ad'));
select tests.expect_value($$select count(*)::text from public.listing_stats$$, '0',
  'customers cannot read listing view counts');
select tests.expect_value($$select count(*)::text from public.view_receipts$$, '0',
  'nobody reads who viewed what');
select tests.expect_rows($$update public.listing_stats set view_count = 999$$, 0,
  'view counts cannot be edited');
select tests.expect_error($$select public.prune_view_receipts()$$, 'users cannot prune receipts');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a1', 'agent');
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1');
select tests.expect_value($$select view_count::text from public.listing_stats
  where property_id = '00000000-0000-0000-0000-0000000000b1'$$, '1',
  'one view per person a day, and the agent''s own visits don''t count');
select tests.expect_error($$insert into public.listing_stats (property_id, view_count)
  values ('00000000-0000-0000-0000-0000000000b2', 5)$$, 'agents cannot add views');
commit;

begin;
set local role anon;
select tests.login(null);
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1', 'device-0123456789abcdef');
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1', 'device-0123456789abcdef');
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1', 'short');
select public.record_listing_view('00000000-0000-0000-0000-0000000000b1');
select public.record_ad_view(tests.ad_id('Live ad'),
  'device-0123456789abcdef');
commit;

select tests.expect_value($$select view_count::text from public.listing_stats
  where property_id = '00000000-0000-0000-0000-0000000000b1'$$, '2',
  'signed-out devices count once a day; missing or bad keys are ignored');
select tests.expect_value($$select count(*)::text from public.listing_stats
  where property_id = '00000000-0000-0000-0000-0000000000b3'$$, '0',
  'unpublished listings get no views');
select tests.expect_value($$select s.view_count::text from public.advert_stats s
  join public.advertisements a on a.id = s.advertisement_id where a.title = 'Live ad'$$, '2',
  'live adverts count views');

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c1', 'customer');
select public.record_ad_view(tests.ad_id('Future ad'));
commit;
select tests.expect_value($$select count(*)::text from public.advert_stats s
  join public.advertisements a on a.id = s.advertisement_id where a.title = 'Future ad'$$, '0',
  'adverts that aren''t live get no views');

-- ---------------------------------------------------------------------------
-- Email notifications (outbox, preferences, service-role functions)
-- ---------------------------------------------------------------------------
-- Fresh users, so earlier suspensions and takedowns don't interfere.
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000c3', 'c3@test.ng', '{"full_name":"Customer Three","role":"customer"}'),
  ('00000000-0000-0000-0000-0000000000a3', 'a3@test.ng', '{"full_name":"Agent Three","role":"agent"}');

select tests.expect_value($$select count(*)::text from public.email_outbox
  where user_id = '00000000-0000-0000-0000-0000000000c3'$$, '0',
  'no welcome email before the address is confirmed');
update auth.users set email_confirmed_at = now() where id = '00000000-0000-0000-0000-0000000000c3';
update auth.users set email_confirmed_at = now() where id = '00000000-0000-0000-0000-0000000000c3';
select tests.expect_value($$select count(*)::text from public.email_outbox
  where user_id = '00000000-0000-0000-0000-0000000000c3' and kind = 'welcome' and category = 'account'$$, '1',
  'one welcome email once the address is confirmed');

-- Chat: wait 10 minutes, one pending email per conversation.
insert into public.conversations (id, customer_id, agent_id, customer_name, agent_name, property_title)
values ('00000000-0000-0000-0000-00000000cc03', '00000000-0000-0000-0000-0000000000c3',
        '00000000-0000-0000-0000-0000000000a3', 'Customer Three', 'Agent Three', 'Flat in Yaba');
insert into public.messages (conversation_id, sender_id, body) values
  ('00000000-0000-0000-0000-00000000cc03', '00000000-0000-0000-0000-0000000000c3', 'Hello'),
  ('00000000-0000-0000-0000-00000000cc03', '00000000-0000-0000-0000-0000000000c3', 'Is it available?');
select tests.expect_value($$select count(*)::text from public.email_outbox
  where user_id = '00000000-0000-0000-0000-0000000000a3' and category = 'messages'
    and thread = '/chat/00000000-0000-0000-0000-00000000cc03' and status = 'pending'
    and send_after > now() + interval '9 minutes'$$, '1',
  'messages wait 10 minutes and share one pending email per conversation');

select tests.expect_value($$select ((public.email_context(id) -> 'chat' ->> 'unread')::int = 2
    and public.email_context(id) -> 'chat' ->> 'from' = 'Customer Three'
    and public.email_context(id) ->> 'email' = 'a3@test.ng'
    and (public.email_context(id) ->> 'enabled')::boolean)::text
  from public.email_outbox where user_id = '00000000-0000-0000-0000-0000000000a3'
   and thread = '/chat/00000000-0000-0000-0000-00000000cc03'$$, 'true',
  'email context has the address, sender and unread count');

-- Categories.
select public.notify('00000000-0000-0000-0000-0000000000a3', 'listing', 'Your listing is live', 'x', '/agent/listings');
select public.notify('00000000-0000-0000-0000-0000000000a3', 'listing', 'Promotion approved: pay to go live', 'x', '/agent/promotions');
select public.notify('00000000-0000-0000-0000-0000000000c3', 'system', 'Advert approved: pay to go live', 'x', '/account/adverts');
select public.notify('00000000-0000-0000-0000-0000000000c3', 'system', 'Your account has been suspended', 'x', null);
select public.notify('00000000-0000-0000-0000-0000000000c3', 'system', 'Thanks for your report', 'x', null);
select tests.expect_value($$select string_agg(category, ',' order by category) from public.email_outbox
  where kind = 'notification' and notification_id in (select id from public.notifications
    where user_id in ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000c3')
      and type in ('listing', 'system'))$$,
  'account,billing,billing,listings', 'notifications map to email categories; report thanks stay in-app');

-- Preferences: own row only.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c3', 'customer');
select tests.expect_rows($$insert into public.email_preferences (user_id, messages)
  values ('00000000-0000-0000-0000-0000000000c3', false)$$, 1, 'users save their own email preferences');
select tests.expect_error($$insert into public.email_preferences (user_id)
  values ('00000000-0000-0000-0000-0000000000a3')$$, 'users cannot save someone else''s preferences');
select tests.expect_rows($$update public.email_preferences set billing = false$$, 1,
  'users change only their own preferences');
select tests.expect_error($$select count(*) from public.email_outbox$$, 'users cannot read the email outbox');
select tests.expect_error($$select * from public.claim_due_emails(10)$$, 'users cannot claim emails');
select tests.expect_error($$select public.email_context('00000000-0000-0000-0000-000000000000')$$,
  'users cannot read email contexts');
select tests.expect_error($$select public.finish_email('00000000-0000-0000-0000-000000000000', 'sent')$$,
  'users cannot mark emails sent');
commit;

begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a3', 'agent');
select tests.expect_value($$select count(*)::text from public.email_preferences$$, '0',
  'users cannot see other people''s preferences');
commit;

begin;
set local role anon;
select tests.login(null);
select tests.expect_error($$select count(*) from public.email_preferences$$, 'guests cannot read preferences');
commit;

select tests.expect_value($$select (public.email_context(id) ->> 'enabled') from public.email_outbox
  where user_id = '00000000-0000-0000-0000-0000000000c3' and category = 'billing'$$, 'false',
  'a turned-off category is reported to the sender');

-- Claiming and finishing (as the Edge Function's service role).
begin;
set local role service_role;
-- Claim everything due, including emails from the earlier checks.
do $$ begin
  loop
    exit when not exists (select 1 from public.claim_due_emails(100));
  end loop;
end $$;
select tests.expect_value($$select status from public.email_outbox
  where thread = '/chat/00000000-0000-0000-0000-00000000cc03'$$, 'pending',
  'message emails are not due before their wait');
select tests.expect_value($$select count(*)::text from public.email_outbox
  where user_id = '00000000-0000-0000-0000-0000000000c3' and status = 'sending'$$, '3',
  'due emails are claimed (welcome, advert, suspension)');
select tests.expect_value($$select count(*)::text from public.claim_due_emails(100)
  where user_id = '00000000-0000-0000-0000-0000000000c3'$$, '0', 'claimed emails are not claimed twice');
commit;

update public.email_outbox set send_after = now() - interval '1 minute'
 where thread = '/chat/00000000-0000-0000-0000-00000000cc03';
begin;
set local role service_role;
select count(*) from public.claim_due_emails(100);
select public.finish_email(id, 'sent', 're_test') from public.email_outbox
 where thread = '/chat/00000000-0000-0000-0000-00000000cc03';
select public.finish_email(id, 'retry', null, 'Resend 500') from public.email_outbox
 where user_id = '00000000-0000-0000-0000-0000000000c3' and kind = 'welcome';
commit;
select tests.expect_value($$select status || ':' || provider_id from public.email_outbox
  where thread = '/chat/00000000-0000-0000-0000-00000000cc03'$$, 'sent:re_test', 'sent emails keep Resend''s id');
select tests.expect_value($$select (status = 'pending' and send_after > now() and last_error = 'Resend 500')::text
  from public.email_outbox where user_id = '00000000-0000-0000-0000-0000000000c3' and kind = 'welcome'$$,
  'true', 'failed sends are retried later');

-- After an email for a conversation, the next one waits an hour.
insert into public.messages (conversation_id, sender_id, body) values
  ('00000000-0000-0000-0000-00000000cc03', '00000000-0000-0000-0000-0000000000c3', 'Hello again');
select tests.expect_value($$select (send_after > now() + interval '50 minutes')::text from public.email_outbox
  where thread = '/chat/00000000-0000-0000-0000-00000000cc03' and status = 'pending'$$, 'true',
  'at most one message email per conversation an hour');

-- ---------------------------------------------------------------------------
-- Push notifications (device tokens, outbox, announcements)
-- ---------------------------------------------------------------------------
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000c3', 'customer');
select public.register_device_token('fcm-token-shared-device', 'android');
select tests.expect_error($$select public.register_device_token('short', 'android')$$,
  'malformed device tokens are refused');
select tests.expect_error($$select public.register_device_token('fcm-token-other-device', 'symbian')$$,
  'unknown platforms are refused');
select tests.expect_error($$select count(*) from public.push_outbox$$, 'users cannot read the push outbox');
select tests.expect_error($$select * from public.claim_due_pushes(10)$$, 'users cannot claim pushes');
select tests.expect_error($$select public.remove_device_tokens(array['fcm-token-shared-device'])$$,
  'users cannot remove other devices');
select tests.expect_error($$select public.admin_send_announcement('everyone', 'Hello everyone', 'Hi')$$,
  'only admins send announcements');
commit;

-- Someone else signs in on the same phone: the token moves to them.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a3', 'agent');
select public.register_device_token('fcm-token-shared-device', 'android');
commit;
select tests.expect_value($$select user_id::text from public.device_tokens
  where token = 'fcm-token-shared-device'$$, '00000000-0000-0000-0000-0000000000a3',
  'a device token moves to whoever signs in on the device');

begin;
set local role anon;
select tests.login(null);
select tests.expect_error($$select public.register_device_token('fcm-token-guest-device', 'android')$$,
  'guests cannot register devices');
commit;

-- Pushes are queued only for users with a device.
select public.notify('00000000-0000-0000-0000-0000000000a3', 'inspection', 'Push check', 'x', '/agent/inspections');
select public.notify('00000000-0000-0000-0000-0000000000c3', 'inspection', 'Push check', 'x', '/account/inspections');
select tests.expect_value($$select string_agg(o.user_id::text, ',') from public.push_outbox o
  join public.notifications n on n.id = o.notification_id where n.title = 'Push check'$$,
  '00000000-0000-0000-0000-0000000000a3', 'pushes are queued only for users with a registered device');

-- Claiming, contexts and results (as the Edge Function's service role).
begin;
set local role service_role;
create temp table claimed_pushes on commit drop as select id from public.claim_due_pushes(100);
select tests.expect_value($$select (c -> 'tokens' ->> 0) || ':' || (c -> 'notification' ->> 'route')
  from jsonb_array_elements(public.push_contexts(array(select id from claimed_pushes))) c
  where c -> 'notification' ->> 'title' = 'Push check'$$,
  'fcm-token-shared-device:/agent/inspections', 'claimed pushes come with the devices and the route');
select tests.expect_value($$select count(*)::text from public.claim_due_pushes(100)$$, '0',
  'claimed pushes are not claimed twice');
select public.finish_pushes(coalesce(jsonb_agg(jsonb_build_object(
         'id', id, 'result', 'retry', 'delivered', 0, 'error', 'FCM 503')), '[]'))
  from claimed_pushes;
commit;
select tests.expect_value($$select (o.status = 'pending' and o.send_after > now() and o.last_error = 'FCM 503')::text
  from public.push_outbox o join public.notifications n on n.id = o.notification_id
  where n.title = 'Push check'$$, 'true', 'failed pushes are retried later');

-- Announcements.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000ad', 'admin');
select tests.expect_error($$select public.admin_send_announcement('admins', 'Hello there', 'Hi')$$,
  'announcements need a known audience');
select tests.expect_error($$select public.admin_send_announcement('agents', 'Hi', 'Too short a title')$$,
  'announcement titles need 3 characters');
select tests.expect_error($$select public.admin_send_announcement('agents', 'Hello there', 'Hi', 'https://evil.example')$$,
  'announcement links must be app pages');
create temp table announced on commit drop as
  select public.admin_send_announcement('agents', 'Agents push check', 'New tools for agents.', '/agent') as r;
select tests.expect_error($$select public.admin_send_announcement('agents', 'Agents push check', 'Again')$$,
  'the same announcement cannot be sent twice in a row');
select tests.expect_value($$select ((r ->> 'recipients')::int = (select count(*) from public.notifications
    where title = 'Agents push check') and (r ->> 'phones')::int >= 1)::text from announced$$,
  'true', 'announcements report how many people and phones they reached');
commit;
select tests.expect_value($$select string_agg(distinct p.role::text, ',') from public.notifications n
  join public.profiles p on p.id = n.user_id where n.title = 'Agents push check'$$, 'agent',
  'announcements reach only the chosen group');
select tests.expect_value($$select (count(*) filter (where n.type = 'system' and n.route = '/agent'))::text
  from public.notifications n where n.user_id = '00000000-0000-0000-0000-0000000000a3'
   and n.title = 'Agents push check'$$, '1', 'agents get the announcement in their notifications');
select tests.expect_value($$select count(*)::text from public.email_outbox e
  join public.notifications n on n.id = e.notification_id where n.title = 'Agents push check'$$, '0',
  'announcements are not emailed');
select tests.expect_value($$select count(*)::text from public.push_outbox o
  join public.notifications n on n.id = o.notification_id
  where n.title = 'Agents push check' and o.user_id = '00000000-0000-0000-0000-0000000000a3'$$, '1',
  'announcements are pushed to phones');
select tests.expect_value($$select count(*)::text from public.admin_audit_log
  where action = 'send_announcement' and details ->> 'title' = 'Agents push check'$$, '1',
  'announcements are recorded in the audit log');

-- Sign-out removes the device.
begin;
set local role authenticated;
select tests.login('00000000-0000-0000-0000-0000000000a3', 'agent');
select public.unregister_device_token('fcm-token-shared-device');
commit;
select tests.expect_value($$select count(*)::text from public.device_tokens
  where token = 'fcm-token-shared-device'$$, '0', 'signing out removes the device');

select 'RLS checks passed' as result;
