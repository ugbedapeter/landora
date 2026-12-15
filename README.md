# Landora

*Find a Place You'll Love to Call Home.*

Landora is a premium real estate marketplace for Nigeria. It runs on Android, iOS and the web and is built with Flutter, Riverpod, GoRouter, Freezed and Supabase.

## Running

```bash
flutter pub get
dart run build_runner build          # Freezed / JSON code generation

# Customer & agent app, mobile
flutter run -t lib/main.dart                     # demo backend, no credentials needed
flutter run -t lib/main.dart --dart-define-from-file=env.json   # real Supabase

# Customer & agent app, web. The fixed port must be in APP_ALLOWED_ORIGINS
# for payments to work locally (see "Payments" below).
flutter run -d chrome --web-port 5000 --dart-define-from-file=env.json

# Admin console (separate entry point, web). The fixed port must match
# ADMIN_ALLOWED_ORIGINS (see "Edge Function" below).
flutter run -d chrome -t lib/main_admin.dart --web-port 5001 --dart-define-from-file=env.json
flutter build web -t lib/main_admin.dart --dart-define-from-file=env.json
```

Leave out `--dart-define-from-file` to use the demo backend in any of them.

### Environment

Copy `env.example.json` to `env.json` and fill in `SUPABASE_URL` and `SUPABASE_ANON_KEY`. Git ignores `env.json`.

Set `PUBLIC_SITE_URL` to the customer website's address (e.g. `https://landora.ng`). The "Copy link" buttons on listings and agent profiles build links from it. The website falls back to its own address when it's unset, but the Android and iOS apps need it, or they copy a text summary instead of a link.

- **Never put the Supabase service-role key in this app.** It bypasses Row Level Security. Run privileged work in Edge Functions.
- Without credentials, the app falls back to an in-memory **demo backend** so the UI can be developed:
  - Demo accounts: `customer@landora.ng`, `agent@landora.ng` and `admin@landora.ng`. The password for all three is `Password123`.
  - The email verification code is `123456`.
  - The demo agent (Tunde Bakare) is unverified and owns a draft, a pending, a rejected and a rented listing, so every agent screen has something to show.
  - Demo data lives in `lib/shared/data/demo/`. It only loads when Supabase isn't configured and resets on restart. It's sample content, not production data.

### Database

Apply the migrations in `supabase/migrations/` in file-name order, with `supabase db push` or by pasting each one into the SQL editor. `20261208000000_part3_enums.sql` must be committed before `20261208000100_part3_communication_admin.sql` runs, because PostgreSQL can't use a new enum value in the transaction that adds it. For the same reason, `20261210000000_passport_photo_enum.sql` must be committed before `20261210000100_badge_follows_subscription.sql`, and `20261211000000_subscription_payment_enum.sql` before `20261211000100_subscription_renewals_and_ranking.sql`. The migrations create:

- **Tables:** profiles, agent_profiles, properties, property_images, amenities and property_amenities, favourites, conversations, messages, inspections, notifications, device_tokens, subscription_plans, subscriptions, subscription_payments, verification_applications and documents, advertisements, platform_settings and admin_audit_log.
- The Part 3 migration turns existing enquiries into conversations, then drops the `enquiries` table. It renames `agent_subscriptions` to `subscriptions`.
- **Realtime:** conversations, messages, notifications and inspections are added to the `supabase_realtime` publication.
- **Row Level Security** on every table.
- **Triggers** that enforce the business rules on the server (see below).
- **Storage buckets:** `property-images` and `avatars` are public; `verification-documents` is private.
- **Two plans**: ₦15,000 for 1 month and ₦20,000 for 3 months. `subscription_plans.period_months` sets how many months one payment covers, and `monthly_price` is the price of that whole period (the column keeps its old name). Admins change both in Admin → Settings. Plan descriptions are empty until Landora publishes the benefits.

To make someone an administrator, follow the SQL note at the end of the first migration. It sets `app_metadata.role`, which only the service role can write. Nobody can become an admin from the app.

### Edge Function

Suspending and reactivating accounts needs the service role, so it runs in the `admin-users` Edge Function. The function checks that the caller is an active admin before doing anything.

```bash
cp supabase/functions/.env.example supabase/functions/.env   # localhost origins for development
supabase functions deploy admin-users
supabase secrets set --env-file supabase/functions/.env
```

`ADMIN_ALLOWED_ORIGINS` is a comma-separated list of exact origins (scheme, host and port, no trailing slash). The example allows `http://localhost:5001` and `http://127.0.0.1:5001`, which is why the admin console runs with `--web-port 5001`. For production, add your admin domain, for example `https://admin.your-domain.ng`, and remove the localhost entries.

`SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` are provided to Edge Functions by Supabase. Never add them to the Flutter app.

### Payments (Paystack)

Listing promotions, adverts and agents' monthly subscriptions are paid through the `payments` Edge Function. It holds the Paystack secret key, takes the amount from the database, and records a payment only after Paystack confirms it. Paystack's webhook can't send a Supabase JWT, so deploy it with JWT checks off. The function checks the signed-in user itself, and checks webhooks with the `x-paystack-signature` HMAC.

```bash
supabase functions deploy payments --no-verify-jwt
supabase secrets set PAYSTACK_SECRET_KEY=sk_test_...        # sk_live_... in production
supabase secrets set APP_ALLOWED_ORIGINS=https://your-domain.ng,http://localhost:5000   # every web origin of the customer app
supabase secrets set PAYMENTS_CALLBACK_URL=https://your-domain.ng/agent/promotions   # optional
```

`APP_ALLOWED_ORIGINS` must list every address the web app runs on, comma-separated, exactly as the browser shows it (scheme and host, plus the port if there is one, with no trailing slash). If an origin is missing, the browser blocks the call and checkout shows "We couldn’t reach the payment service". The mobile apps don't need it.

In the Paystack dashboard, set the webhook URL to `https://<project>.supabase.co/functions/v1/payments`. Without Supabase configured, the app uses a demo checkout that charges nothing.

**Subscription expiry.** `public.expire_due_subscriptions()` reminds agents three days before their paid period ends, and expires plans that have run out (which pauses the verified badge). The migration schedules it hourly if `pg_cron` is enabled. If it wasn't, enable `pg_cron` (Dashboard → Database → Extensions) and run:

```sql
select cron.schedule('landora-expire-subscriptions', '7 * * * *', 'select public.expire_due_subscriptions()');
```

Until it runs, the app still shows an ended plan as expired and offers renewal; only the badge waits for the job.

**View counts.** Listing and advert views are counted once per person (or signed-out device) a day by `record_listing_view` and `record_ad_view`. Only the owner and admins can read the counts. `public.prune_view_receipts()` clears the previous days' de-duplication rows; the migration schedules it daily if `pg_cron` is enabled. Otherwise run:

```sql
select cron.schedule('landora-prune-view-receipts', '23 3 * * *', 'select public.prune_view_receipts()');
```

### Web hosting

The app uses clean path URLs such as `/property/lek-001`. The host must rewrite unknown paths to `index.html` (an SPA fallback). Without that rewrite, reloads and deep links return 404, which on phones looks random: mobile browsers reload tabs they paused in the background.

To build both web apps against the Supabase project in `env.json`:

```bash
./scripts/build_web.sh            # both apps
./scripts/build_web.sh customer   # customer & agent app only → build/web
./scripts/build_web.sh admin      # admin console only → build/web_admin
```

Deploy `build/web` and `build/web_admin` as two separate sites. The script refuses to build without `env.json`, and checks that each build contains your Supabase URL. A plain `flutter build web` without `--dart-define-from-file=env.json` produces a demo-data build.

For Netlify this is `web/_redirects` (`/*  /index.html  200`). Flutter copies it into `build/web`, so deploying that folder includes it. Real files such as `main.dart.js` are still served as they are. Other hosts need the same rule in their own config.

## Architecture

The code is organised by feature, following Clean Architecture:

```
lib/
  main.dart / main_admin.dart     entry points
  app/                            config, initializer, root widgets, router, adaptive shell
  core/                           theme (design tokens), utils, services, errors, widgets
  shared/                         models (Freezed), enums, extensions, shared widgets
  features/<feature>/
    domain/                       entities + repository interfaces
    data/                         repository implementations (Supabase / mock)
    providers/                    Riverpod wiring (dependency injection)
    presentation/                 screens + widgets
```

### Navigation by screen size

| Screen size | Width | Navigation |
|---|---|---|
| Mobile | under 600 px | Bottom navigation bar |
| Tablet | 600–1023 px | Navigation rail |
| Desktop | 1024 px and up | Top header; the admin console uses a sidebar |

## Security rules

The app checks each of these rules, and so does the database, so a modified client can't bypass them.

- **Registration:** users can sign up only as a Customer or an Agent.
  - `RegistrationRequest` refuses the admin role.
  - The Supabase mapping reads admin only from `app_metadata`.
  - The `assign_signup_role` trigger narrows any requested role to `customer` or `agent`.
- **Listings:** agents can save drafts, submit for review, withdraw, mark a listing sold or rented, and archive it.
  - Only the Landora review team can publish or reject a listing (`ListingStatusPolicy` in the app; `enforce_listing_rules` in the database).
  - Editing a published listing's details or photos sends it back to review.
  - Submitting requires a complete listing with at least three photos.
- **Verification:** submitting an application only queues it.
  - Admins approve or reject applications.
  - Approval marks the agent as verified and opens a subscription in `pending_payment`.
  - Agents pay for their plan one period at a time through Paystack, from Verification or the dashboard reminder: a month on the ₦15,000 plan, 3 months on the ₦20,000 plan. The price and period come from the plan in the database. Paying early adds the paid plan's period to the end of the current one; agents can renew once 35 days or less are left. Agents can renew an expired plan themselves; a cancelled one is reopened only by an admin.
  - A subscription becomes active, or is extended, only when the `payments` function records a verified charge (`activate_subscription_payment`, idempotent per Paystack reference).
  - Agents can't set `is_verified` on their own profile.
  - An application needs a passport photograph of the agent, a government ID and proof of address before it can be submitted. The photo must be a real JPG, PNG or WebP image.
  - **The badge follows the subscription.** When a subscription is cancelled or expires, the `subscriptions_sync_badge` trigger removes the verified badge (from the profile and the agent's listings) and notifies the agent, unless they have another open subscription. Reopening a subscription restores the badge if the application is approved, even if an admin had removed the badge by hand.
- **Documents:** verification documents are stored privately under `<agent id>/`. Only the agent and admins can read them. Admins open them through 5-minute signed URLs, and see the passport photograph next to each application.
- **Messages:** only the two participants can read or write a conversation, and admins can't read it either.
  - The database refuses a message whose sender isn't the signed-in user, or that comes from a suspended account. Messages can't be edited or deleted.
  - Customers start conversations through `start_conversation`, which refuses unpublished listings and the agent's own listings.
  - The chat shows a message as sent only after the server confirms it. Failed sends show "Not sent", with Retry and Discard.
- **Inspections:** a database trigger enforces who can make each status change and when.
  - Pending → Accepted, Declined or Rescheduled; Rescheduled → Accepted or Cancelled; Accepted → Completed or Cancelled.
  - Slots are validated: Lagos time, 09:00–17:00, at least 2 hours ahead, within 60 days.
  - Each slot can be booked once, and each customer can have one open request per property.
- **Admin actions:** every one is checked in the database (`is_admin()` reads the role from the JWT's `app_metadata`) and written to `admin_audit_log`.
  - Admins can't suspend themselves or other admins.
  - Admins can't activate a subscription: activation needs a verified payment row, and only the (future) payment webhook can write one.
- **Paid placements:** agents can request Featured or Promoted for a live listing, and any signed-in user can apply for an advert.
  - Every request is reviewed by an admin first. Approval only unlocks payment. Declining needs a reason, and the requester is notified either way.
  - Prices come from `platform_settings` (set in Admin → Settings), never from the app.
  - Nothing goes live until the `payments` function records a verified charge. The `after_payment` trigger then starts the window: it sets `featured_until`/`promoted_until` or creates the advertisement.
  - Agents can't set those windows themselves, and clients can't write requests, reviews or payments directly.
  - Promoted listings rank first in Explore results that match the search.
- **Ranking:** in Explore's default "Recommended" order, verified agents' listings come right after promoted ones, then the newest. In the price and date sorts, the chosen order wins and verification only breaks ties. Featured and similar listings also show verified agents first.
- **Suspension:** a suspended user can't sign in (Supabase Auth ban), and RLS refuses their writes.
- **Storage:** images must be JPG, PNG or WebP, up to 10 MB. The app checks the file signature, and the bucket checks the MIME type.
  - Uploads go under `<user id>/…`. Listing photos also need the user to own the listing named in the path.
  - Files are never overwritten (`upsert: false`), and users can only delete their own.

## Tests

```bash
flutter analyze
flutter test
```

The Flutter tests run against the demo backend, which mirrors the database rules. The database's own rules are covered by `supabase/tests/rls_checks.sql`. Run it against a throwaway local PostgreSQL 15+ server, never a real project:

```bash
PGHOST=localhost PGUSER=postgres ./supabase/tests/run.sh
```

## Not built yet

- **Automatic recurring charges:** agents renew by paying for each period; Paystack recurring charges (saved cards) aren't set up.
- **Push notifications:** the `device_tokens` table exists, but FCM/APNs registration and sending aren't wired up. The in-app notification centre works through Realtime.
