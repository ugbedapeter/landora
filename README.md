<div align="center">

<img src="assets/icon/app_icon.png" alt="Landora logo" width="112" />

# Landora

**Find a Place You'll Love to Call Home.**

A premium real estate marketplace for Nigeria, for Android, iOS and the web.

![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%7C%20Auth%20%7C%20Realtime-3FCF8E?logo=supabase&logoColor=white)
![Paystack](https://img.shields.io/badge/Payments-Paystack-0BA4DB)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web-174B3A)

</div>

---

## Contents

- [About](#about)
- [Features](#features)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Backend setup (Supabase)](#backend-setup-supabase)
- [Device location](#device-location)
- [Emails (Resend)](#emails-resend)
- [Push notifications (Firebase)](#push-notifications-firebase)
- [Payments (Paystack)](#payments-paystack)
- [Web hosting](#web-hosting)
- [Architecture](#architecture)
- [Security rules](#security-rules)
- [Tests](#tests)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [Licence](#licence)

## About

Landora connects people looking for a home, land or commercial space in Nigeria with verified estate agents. Customers browse and save listings, message agents and book inspections. Agents publish listings, get verified and pay for promotion. The Landora team reviews listings, verification applications, reports and paid placements from a separate admin console.

The project has two apps:

| App | Entry point | Platforms | For |
|---|---|---|---|
| **Landora** | `lib/main.dart` | Android, iOS, web | Customers and agents |
| **Landora Admin** | `lib/main_admin.dart` | Web | The Landora review team |

Both apps use one Supabase backend. If no Supabase credentials are given, they fall back to a built-in **demo backend**, so you can run the UI without any setup.

## Features

### For customers

- **Explore listings:** houses, apartments, land, commercial spaces, offices, shortlets and warehouses, for sale, rent, shortlet or lease.
- **Search by location:** every Nigerian state and the FCT, all 774 Local Government Areas, and over 600 cities and neighbourhoods. Choosing a state lists its LGAs and areas, and Explore can be filtered by state, LGA and city.
- **Near me:** on Android and iOS, a "Near me" chip in Explore shows listings in the user's LGA, and "Use my current location" fills in any location form. See [Device location](#device-location).
- **Favourites:** save listings to come back to later.
- **Messaging:** chat with agents in real time about a listing.
- **Inspections:** book a viewing slot (Lagos time, 09:00–17:00) and follow it as the agent accepts, reschedules or completes it.
- **Notifications:** an in-app notification centre that updates in real time.
- **Reporting:** report a suspicious listing or agent to the Landora team.
- **Share:** copy a link to a listing or an agent's profile.

### For agents

- **Listing editor:** save drafts, upload photos, submit for review, mark a listing sold or rented, and archive it.
- **Dashboard:** listings, total views, unread messages, upcoming inspections and subscription reminders in one place.
- **Verification:** apply with a passport photograph, a government ID and proof of address to get the verified badge.
- **Subscriptions:** ₦15,000 for 1 month or ₦20,000 for 3 months, paid through Paystack, with reminders before the period ends.
- **Promotions:** request Featured or Promoted placement for a live listing. Promoted listings rank first in Explore.
- **Public profile:** a shareable agent page that lists the agent's live listings.

### For the Landora team (admin console)

- **Overview** of activity across the platform.
- **Listing review:** publish or reject submitted listings.
- **Verification review:** approve or reject agent applications, and view documents through short-lived signed links.
- **People:** view, suspend and reactivate customers and agents.
- **Paid requests:** approve or decline promotion and advert requests before payment.
- **Content reports:** review reports. Anything reported by five different people is taken down automatically until an admin reviews it.
- **Announcements:** send a notification to everyone, customers or agents. It appears in their notifications and as a push on Android phones.
- **Settings:** plan prices and periods, and promotion and advert prices.
- **Audit log:** every admin action is recorded.

### Across the apps

- **Adaptive layout:** a bottom navigation bar on phones, a navigation rail on tablets, and a top header on desktop.
- **Clean web URLs** such as `/property/lek-001`, which can be linked to directly.
- **Onboarding, email verification and password reset.**
- **Email notifications** through [Resend](https://resend.com): a welcome email, and emails for new messages, inspections, listings, verification, billing and account notices. Users choose which ones they get in Settings, and every optional email has an unsubscribe link. See [Emails](#emails-resend).
- **Push notifications** on Android through Firebase Cloud Messaging: every in-app notification also arrives on the phone, and tapping it opens the right screen. See [Push notifications](#push-notifications-firebase).
- **Help centre, safety tips, about and contact pages.**

## Tech stack

| Layer | Technology |
|---|---|
| UI | [Flutter](https://flutter.dev) (Material), [Google Fonts](https://pub.dev/packages/google_fonts) |
| State management | [Riverpod](https://riverpod.dev) |
| Navigation | [GoRouter](https://pub.dev/packages/go_router) |
| Models | [Freezed](https://pub.dev/packages/freezed) + [json_serializable](https://pub.dev/packages/json_serializable) |
| Backend | [Supabase](https://supabase.com): PostgreSQL, Auth, Storage, Realtime, Edge Functions (Deno) |
| Payments | [Paystack](https://paystack.com) |
| Email | [Resend](https://resend.com), sent from an Edge Function |
| Device location | [geolocator](https://pub.dev/packages/geolocator), [geocoding](https://pub.dev/packages/geocoding) (built-in phone geocoder) |
| Scheduled jobs | `pg_cron` |

## Getting started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer (Dart 3.14 or newer)
- For a real backend: a [Supabase](https://supabase.com) project and the [Supabase CLI](https://supabase.com/docs/guides/cli)
- For payments: a [Paystack](https://paystack.com) account

### 1. Clone and install

```bash
git clone https://github.com/ugbedapeter/landora.git
cd landora
flutter pub get
dart run build_runner build          # Freezed / JSON code generation
```

### 2. Run with the demo backend (no setup needed)

```bash
flutter run -t lib/main.dart                                # customer & agent app
flutter run -d chrome -t lib/main_admin.dart --web-port 5001 # admin console
```

Sign in with one of these demo accounts:

| Role | Email | Password |
|---|---|---|
| Customer | `customer@landora.ng` | `Password123` |
| Agent | `agent@landora.ng` | `Password123` |
| Admin | `admin@landora.ng` | `Password123` |

- The email verification code is `123456`.
- The demo agent (Tunde Bakare) is unverified and owns a draft, a pending, a rejected and a rented listing, so every agent screen has something to show.
- Demo data lives in `lib/shared/data/demo/`. It loads only when Supabase isn't configured and resets on restart. It's sample content, not production data.

### 3. Connect to Supabase

Copy `env.example.json` to `env.json` and fill it in. Git ignores `env.json`.

```json
{
  "SUPABASE_URL": "https://YOUR-PROJECT-REF.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR-ANON-OR-PUBLISHABLE-KEY",
  "AUTH_REDIRECT_URL": "io.landora.app://auth-callback",
  "PUBLIC_SITE_URL": "https://landora.ng",
  "FIREBASE_API_KEY": "",
  "FIREBASE_APP_ID": "",
  "FIREBASE_MESSAGING_SENDER_ID": "",
  "FIREBASE_PROJECT_ID": ""
}
```

The `FIREBASE_*` values turn on push notifications in the Android app. Leave them empty to run without pushes. See [Push notifications](#push-notifications-firebase).

`PUBLIC_SITE_URL` is the customer website's address (e.g. `https://landora.ng`). The "Copy link" buttons on listings and agent profiles build their links from it. On the web the app falls back to its own address when it's unset. The Android and iOS apps need it, or they copy a text summary instead of a link.

> [!CAUTION]
> **Never put the Supabase service-role key in this app.** It bypasses Row Level Security. Run privileged work in Edge Functions.

Then run with `--dart-define-from-file=env.json`:

```bash
# Customer & agent app, mobile
flutter run -t lib/main.dart --dart-define-from-file=env.json

# Customer & agent app, web. The fixed port must be in APP_ALLOWED_ORIGINS
# for payments to work locally (see "Payments").
flutter run -d chrome --web-port 5000 --dart-define-from-file=env.json

# Admin console, web. The fixed port must match ADMIN_ALLOWED_ORIGINS
# (see "Edge Functions").
flutter run -d chrome -t lib/main_admin.dart --web-port 5001 --dart-define-from-file=env.json
```

Leave out `--dart-define-from-file` in any of these to use the demo backend.

## Backend setup (Supabase)

### Database

Apply the migrations in `supabase/migrations/` in file-name order, with `supabase db push` or by pasting each one into the SQL editor.

> [!IMPORTANT]
> PostgreSQL can't use a new enum value in the transaction that adds it. So each enum migration must be committed before the migration that follows it runs:
>
> | Commit first | Before running |
> |---|---|
> | `20261208000000_part3_enums.sql` | `20261208000100_part3_communication_admin.sql` |
> | `20261210000000_passport_photo_enum.sql` | `20261210000100_badge_follows_subscription.sql` |
> | `20261211000000_subscription_payment_enum.sql` | `20261211000100_subscription_renewals_and_ranking.sql` |
> | `20261215000000_report_customer_enum.sql` | `20261215000100_report_thresholds.sql` |

The migrations create:

- **Tables:** profiles, agent_profiles, properties, property_images, amenities and property_amenities, favourites, conversations, messages, inspections, notifications, device_tokens, subscription_plans, subscriptions, subscription_payments, verification_applications and documents, advertisements, content reports, platform_settings and admin_audit_log.
- **Realtime:** conversations, messages, notifications and inspections are added to the `supabase_realtime` publication.
- **Row Level Security** on every table.
- **Triggers** that enforce the business rules on the server (see [Security rules](#security-rules)).
- **Storage buckets:** `property-images` and `avatars` are public. `verification-documents` is private.
- **Two plans:** ₦15,000 for 1 month and ₦20,000 for 3 months. `subscription_plans.period_months` sets how many months one payment covers, and `monthly_price` is the price of that whole period (the column keeps its old name). Admins change both in Admin → Settings. Plan descriptions are empty until Landora publishes the benefits.

The Part 3 migration turns existing enquiries into conversations, then drops the `enquiries` table. It also renames `agent_subscriptions` to `subscriptions`.

**Making an administrator.** Follow the SQL note at the end of the first migration. It sets `app_metadata.role`, which only the service role can write. Nobody can become an admin from the app.

### Edge Functions

| Function | Purpose | Deploy |
|---|---|---|
| `admin-users` | Suspends and reactivates accounts (needs the service role). Checks that the caller is an active admin before doing anything. | `supabase functions deploy admin-users` |
| `payments` | Paystack checkout and webhook. See [Payments](#payments-paystack). | `supabase functions deploy payments --no-verify-jwt` |
| `emails` | Sends queued emails through Resend, and handles unsubscribe links. See [Emails](#emails-resend). | `supabase functions deploy emails --no-verify-jwt` |
| `push` | Sends queued push notifications through Firebase Cloud Messaging. See [Push notifications](#push-notifications-firebase). | `supabase functions deploy push --no-verify-jwt` |

Set up `admin-users`:

```bash
cp supabase/functions/.env.example supabase/functions/.env   # localhost origins for development
supabase functions deploy admin-users
supabase secrets set --env-file supabase/functions/.env
```

`ADMIN_ALLOWED_ORIGINS` is a comma-separated list of exact origins (scheme, host and port, no trailing slash). The example allows `http://localhost:5001` and `http://127.0.0.1:5001`, which is why the admin console runs with `--web-port 5001`. For production, add your admin domain, for example `https://admin.landora.ng`, and remove the localhost entries.

Supabase provides `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` to Edge Functions itself. Never add them to the Flutter app.

### Scheduled jobs

Both jobs are scheduled by the migrations if `pg_cron` is enabled. If it wasn't, enable it (Dashboard → Database → Extensions) and run the SQL below.

**Subscription expiry** (hourly). `public.expire_due_subscriptions()` reminds agents three days before their paid period ends, and expires plans that have run out, which pauses the verified badge.

```sql
select cron.schedule('landora-expire-subscriptions', '7 * * * *', 'select public.expire_due_subscriptions()');
```

Until it runs, the app still shows an ended plan as expired and offers renewal. Only the badge waits for the job.

**View counts** (daily). Listing and advert views are counted once per person (or signed-out device) a day by `record_listing_view` and `record_ad_view`. Only the owner and admins can read the counts. `public.prune_view_receipts()` clears the previous days' de-duplication rows.

```sql
select cron.schedule('landora-prune-view-receipts', '23 3 * * *', 'select public.prune_view_receipts()');
```

## Device location

"Near me" and "Use my current location" use [`geolocator`](https://pub.dev/packages/geolocator) for the position and [`geocoding`](https://pub.dev/packages/geocoding), the phone's built-in geocoder, to turn it into place names. No Google API key or billing is needed.

- **Permission:** asked for only when the user taps one of these controls, never at start-up. Android asks for approximate location only (`ACCESS_COARSE_LOCATION`), which is enough to tell the LGA. iOS shows the `NSLocationWhenInUseUsageDescription` text in `ios/Runner/Info.plist`.
- **Privacy:** coordinates are used once on the device and never stored or sent to Supabase.
- **Matching:** `PlaceMatcher` maps the geocoder's names to Landora's reference data (for example "Lagos State" → Lagos, "Shomolu" → Somolu, "Abuja Municipal Area Council" → Abuja Municipal), so a Near me search matches listings exactly. Near me filters by LGA, which every published listing has.
- **Web and desktop:** the platform geocoders don't exist there, so these controls are hidden and users pick a location from the lists.

## Emails (Resend)

Landora emails users through [Resend](https://resend.com). The database decides what to send and when; the `emails` Edge Function renders each email and sends it. The Resend API key lives only in the function's secrets.

### What is sent

| Email | When | Can be turned off |
|---|---|---|
| Welcome (customer or agent version) | Once, after the user confirms their email address | No |
| New message | 10 minutes after a message arrives, only if it is still unread. One email per conversation at a time, and at most one an hour. | Yes ("New messages") |
| Inspections | Requested, accepted, declined, rescheduled, cancelled, completed | Yes |
| Listings and verification (agents) | Listing live, changes needed, archived; verification approved, changes requested, badge removed, paused or restored | Yes |
| Payments and plans | Subscription reminders, renewals and status; promotion and advert approvals and go-live | Yes |
| Account | Account suspended or restored | No |

These follow the in-app notifications: a trigger on `notifications` queues an email in `email_outbox` for each one that `email_category()` maps to a category. "Thanks for your report" stays in-app only. To email a new kind of notification, add it to `email_category()` in a new migration.

Before sending, the function checks the user's choices in `email_preferences` (set in **Settings → Email notifications**). It skips suspended accounts, except for account emails, and skips message emails once the messages have been read. Each optional email has a footer link to `/unsubscribe` in the web app, plus a one-click `List-Unsubscribe` header that Gmail and other mail apps show as an "Unsubscribe" button.

Supabase Auth's own emails (the sign-up code and password reset) are not sent through this function. To send them through Resend too, see step 5.

### Setup

1. **Resend.** Add and verify a sending domain (for example `mail.landora.ng`) by adding the DNS records Resend shows you. Then create an API key with sending access.

2. **Database.** Apply the migrations (`20261217000000_email_notifications.sql` adds the email tables). In **Dashboard → Database → Extensions**, enable `pg_cron` and `pg_net`. 
 
3. **Edge Function.** Deploy it and set its secrets. `supabase/functions/.env.example` describes each one.

   First make the dispatch secret and save it somewhere safe, such as a password manager. Step 4 needs the same value, and Supabase won't show it to you again once it is set.

   ```bash
   EMAIL_DISPATCH_SECRET=$(openssl rand -hex 32)
   echo "$EMAIL_DISPATCH_SECRET"   # save this value
   ```

   Then deploy the function and set its secrets, in the same terminal:

   ```bash
   supabase functions deploy emails --no-verify-jwt
   supabase secrets set RESEND_API_KEY=re_... \
     EMAIL_FROM="Landora <hello@mail.landora.ng>" \
     EMAIL_DISPATCH_SECRET="$EMAIL_DISPATCH_SECRET" \
     PUBLIC_SITE_URL=https://landora.ng
   ```

   The emails show the Landora logo in the header, loaded from `<PUBLIC_SITE_URL>/icons/Icon-192.png` (the web app's icon). To use a different image, upload a square PNG or JPG to any public https address and add `EMAIL_LOGO_URL=https://...` to the command above. Mail apps can't load images from `localhost`, so when testing locally the emails show only the wordmark.

   JWT checks are off because pg_cron and mail apps can't send a user's JWT. The function checks callers itself: pg_cron with the shared secret, and unsubscribe requests with signed links.

4. **Schedule.** Store the function's address and the `EMAIL_DISPATCH_SECRET` you saved in step 3 in Vault (SQL editor). The two copies must match: if they don't, the function turns away pg_cron's calls with a 401 and no emails are sent.

   ```sql
   select vault.create_secret('https://<project>.supabase.co/functions/v1/emails', 'landora_email_function_url');
   select vault.create_secret('<your EMAIL_DISPATCH_SECRET>', 'landora_email_dispatch_secret');
   ```

   If `pg_cron` and `pg_net` were enabled when the migration ran, the jobs already exist. Otherwise schedule them:

   ```sql
   select cron.schedule('landora-send-emails', '* * * * *', 'select public.dispatch_due_emails()');
   select cron.schedule('landora-prune-email-outbox', '41 3 * * *', 'select public.prune_email_outbox()');
   ```

   `dispatch_due_emails()` only calls the function when an email is due, so a quiet minute costs nothing.

5. **Optional: Supabase Auth emails through Resend.** In **Dashboard → Authentication → Emails → SMTP Settings**, enter host `smtp.resend.com`, port `465`, username `resend` and your API key as the password. Use the same sender as `EMAIL_FROM`.

### Delivery and troubleshooting

- Each email is sent with a Resend `Idempotency-Key` (its outbox id), so a retried run never sends it twice.
- Rate limits and Resend errors (429 and 5xx) are retried with a growing delay, up to 5 attempts. An email Resend rejects, such as one to an invalid address or from an unverified domain, is skipped, and the reason is kept.
- See what happened to recent emails:

  ```sql
  select created_at, kind, category, status, attempts, last_error
    from public.email_outbox order by created_at desc limit 20;
  ```

- Finished emails are deleted after 30 days.
- Changing `EMAIL_DISPATCH_SECRET` breaks the unsubscribe links in emails already sent. Update the Vault secret at the same time.

## Push notifications (Firebase)

The Android app gets a push for every in-app notification: new messages, inspection updates, listing and verification results, billing and account notices, and announcements from the admin console. Tapping a push opens the screen it's about. When the app is already open, the push shows as a bar at the bottom of the screen instead.

How it works:

1. After sign-in, the app asks once to show notifications (Android 13 and later). If the user allows it, the app registers the phone's Firebase token with `register_device_token()`. A phone holds one account at a time: if someone else signs in on it, the token moves to them. Signing out removes it.
2. When a notification is created, a database trigger queues a push in `push_outbox` for each user with a registered phone. The trigger calls the `push` Edge Function straight away, so pushes arrive within seconds. A pg_cron job retries anything left over every minute.
3. The function sends each push through the FCM HTTP v1 API. Busy or failed sends are retried up to 5 times. Tokens Firebase rejects, for example after the app is uninstalled, are deleted.

Users turn pushes off in their phone's settings (Settings → Apps → Landora → Notifications). Pushes don't follow the email preferences.

### Setup

1. **Firebase project.** At [console.firebase.google.com](https://console.firebase.google.com), create a project, or use an existing one. Add an **Android app** with package name `com.landora.app`.

2. **App settings.** In **Project settings → General → Your apps**, open the Android app and download `google-services.json`. Copy four values from it into `env.json`, then rebuild the app:

   | `env.json` key | In `google-services.json` |
   |---|---|
   | `FIREBASE_API_KEY` | `client[0].api_key[0].current_key` |
   | `FIREBASE_APP_ID` | `client[0].client_info.mobilesdk_app_id` (like `1:1234567890:android:abc123…`) |
   | `FIREBASE_MESSAGING_SENDER_ID` | `project_info.project_number` |
   | `FIREBASE_PROJECT_ID` | `project_info.project_id` |

   These identify the app and aren't secret. You don't need to add `google-services.json` itself to the project.

3. **Service account for the Edge Function.** In **Project settings → Service accounts**, click **Generate new private key**. This downloads a JSON file. Keep it out of the repository: it can send pushes to all your users.

4. **Deploy the function and set its secrets.** Make the dispatch secret first and save it, because step 5 needs the same value:

   ```bash
   PUSH_DISPATCH_SECRET=$(openssl rand -hex 32)
   echo "$PUSH_DISPATCH_SECRET"   # save this value

   supabase functions deploy push --no-verify-jwt
   supabase secrets set PUSH_DISPATCH_SECRET="$PUSH_DISPATCH_SECRET" \
     FIREBASE_SERVICE_ACCOUNT="$(cat path/to/service-account.json)"
   ```

   Then delete the downloaded JSON file, or store it somewhere safe.

5. **Database.** Apply the migrations (`20261217000100_push_notifications.sql` adds the push tables). Make sure `pg_cron` and `pg_net` are enabled (Dashboard → Database → Extensions). Then store the function's address and the same secret in Vault (SQL editor):

   ```sql
   select vault.create_secret('https://<project>.supabase.co/functions/v1/push', 'landora_push_function_url');
   select vault.create_secret('<your PUSH_DISPATCH_SECRET>', 'landora_push_dispatch_secret');
   ```

   If `pg_cron` and `pg_net` were enabled when the migration ran, the jobs already exist. Otherwise schedule them:

   ```sql
   select cron.schedule('landora-send-pushes', '* * * * *', 'select public.dispatch_due_pushes()');
   select cron.schedule('landora-prune-push-outbox', '47 3 * * *', 'select public.prune_push_outbox()');
   ```

### Announcements

In the admin console, **Announcements** sends a notification to everyone, customers only or agents only. Write a title (up to 80 characters) and a message (up to 300), and optionally pick a screen to open when it's tapped. The form shows a preview, and asks you to confirm before sending.

- It goes to the bell in the app for every active account in the group. Users with the Android app also get a push. Admins and suspended accounts are left out.
- Announcements are not emailed.
- The same title can't go to the same group twice within 10 minutes, so a double click doesn't send it twice.
- Each one is recorded in the audit log with how many people it reached. The last 20 are listed on the page.

### Troubleshooting

- See what happened to recent pushes:

  ```sql
  select o.created_at, n.title, o.status, o.attempts, o.delivered, o.last_error
    from public.push_outbox o join public.notifications n on n.id = o.notification_id
   order by o.created_at desc limit 20;
  ```

- **Nothing in `push_outbox`:** the user has no registered phone. Check `select * from public.device_tokens where user_id = '<id>'`. The app registers only on Android, after sign-in, if the user allowed notifications and the build has the `FIREBASE_*` values.
- **Stuck as `pending` with `Unauthorized` in the function logs:** the Vault secret and `PUSH_DISPATCH_SECRET` don't match.
- **`Google token 400` or `401` errors:** `FIREBASE_SERVICE_ACCOUNT` is wrong or from another project.
- **`FCM 403 SENDER_ID_MISMATCH`:** the app's `FIREBASE_*` values are from a different Firebase project than the service account.
- Finished pushes are deleted after 7 days. Phones not seen for 270 days are removed.

## Payments (Paystack)

Listing promotions, adverts and agent subscriptions are paid through the `payments` Edge Function. It holds the Paystack secret key, takes the amount from the database, and records a payment only after Paystack confirms it.

Paystack's webhook can't send a Supabase JWT, so the function is deployed with JWT checks off. It checks the signed-in user itself, and checks webhooks with the `x-paystack-signature` HMAC.

```bash
supabase functions deploy payments --no-verify-jwt
supabase secrets set PAYSTACK_SECRET_KEY=sk_test_...        # sk_live_... in production
supabase secrets set APP_ALLOWED_ORIGINS=https://landora.ng,http://localhost:5000   # every web origin of the customer app
supabase secrets set PAYMENTS_CALLBACK_URL=https://landora.ng/agent/promotions   # optional
```

`APP_ALLOWED_ORIGINS` must list every address the web app runs on, comma-separated, exactly as the browser shows it: scheme and host, plus the port if there is one, with no trailing slash. If an origin is missing, the browser blocks the call and checkout shows "We couldn’t reach the payment service". The mobile apps don't need it.

In the Paystack dashboard, set the webhook URL to:

```
https://<project>.supabase.co/functions/v1/payments
```

Without Supabase configured, the app uses a demo checkout that charges nothing.

## Web hosting

Build both web apps against the Supabase project in `env.json`:

```bash
./scripts/build_web.sh            # both apps
./scripts/build_web.sh customer   # customer & agent app only → build/web
./scripts/build_web.sh admin      # admin console only → build/web_admin
```

Deploy `build/web` and `build/web_admin` as two separate sites. The script refuses to build without `env.json`, and checks that each build contains your Supabase URL. A plain `flutter build web` without `--dart-define-from-file=env.json` produces a demo-data build.

> [!IMPORTANT]
> The app uses clean path URLs such as `/property/lek-001`, so the host must rewrite unknown paths to `index.html` (an SPA fallback). Without it, reloads and deep links return 404. On phones this looks random, because mobile browsers reload tabs they paused in the background.

For **Netlify** this is already done by `web/_redirects` (`/*  /index.html  200`). Flutter copies it into `build/web`, so deploying that folder includes it. Real files such as `main.dart.js` are still served as they are. Other hosts need the same rule in their own config.

## Architecture

The code is organised by feature, following Clean Architecture:

```
lib/
├── main.dart                 Customer & agent app entry point
├── main_admin.dart           Admin console entry point
├── app/                      Config, initializer, root widgets, router, adaptive shell
├── core/                     Theme (design tokens), utils, services, errors, widgets
├── shared/                   Models (Freezed), enums, extensions, shared widgets, demo data
└── features/<feature>/
    ├── domain/               Entities and repository interfaces
    ├── data/                 Repository implementations (Supabase and demo)
    ├── providers/            Riverpod wiring (dependency injection)
    └── presentation/         Screens and widgets

supabase/
├── migrations/               Database schema, RLS policies, triggers, functions
├── functions/                Edge Functions: admin-users, payments
└── tests/                    SQL tests for the database rules

scripts/build_web.sh          Builds the two web apps
test/                         Flutter tests, mirroring lib/
```

**Features:** admin, agent, authentication, customer, favourites, home, info, inspections, listings, locations, messaging, notifications, onboarding, platform, promotions, properties, reports, splash, verification, views.

### Navigation by screen size

| Screen size | Width | Navigation |
|---|---|---|
| Mobile | under 600 px | Bottom navigation bar |
| Tablet | 600–1023 px | Navigation rail |
| Desktop | 1024 px and up | Top header. The admin console uses a sidebar. |

### App icon

Edit the images in `assets/icon/`, then regenerate the icons for every platform:

```bash
dart run flutter_launcher_icons
```

## Security rules

Both the app and the database check each of these rules, so a modified client can't get around them.

<details>
<summary><strong>Registration</strong></summary>

- Users can sign up only as a Customer or an Agent.
- `RegistrationRequest` refuses the admin role.
- The Supabase mapping reads the admin role only from `app_metadata`.
- The `assign_signup_role` trigger narrows any requested role to `customer` or `agent`.

</details>

<details>
<summary><strong>Listings</strong></summary>

- Agents can save drafts, submit for review, withdraw, mark a listing sold or rented, and archive it.
- Only the Landora review team can publish or reject a listing (`ListingStatusPolicy` in the app, `enforce_listing_rules` in the database).
- Editing a published listing's details or photos sends it back to review.
- Submitting requires a complete listing with at least three photos.

</details>

<details>
<summary><strong>Verification and subscriptions</strong></summary>

- Submitting an application only queues it. Admins approve or reject applications.
- An application needs a passport photograph of the agent, a government ID and proof of address before it can be submitted. The photo must be a real JPG, PNG or WebP image.
- Approval marks the agent as verified and opens a subscription in `pending_payment`.
- Agents pay for their plan one period at a time through Paystack, from Verification or the dashboard reminder: a month on the ₦15,000 plan, 3 months on the ₦20,000 plan. The price and period come from the plan in the database.
- Paying early adds the paid plan's period to the end of the current one. Agents can renew once 35 days or less are left.
- Agents can renew an expired plan themselves. Only an admin can reopen a cancelled one.
- A subscription becomes active, or is extended, only when the `payments` function records a verified charge (`activate_subscription_payment`, idempotent per Paystack reference).
- Agents can't set `is_verified` on their own profile.
- **The badge follows the subscription.** When a subscription is cancelled or expires, the `subscriptions_sync_badge` trigger removes the verified badge (from the profile and the agent's listings) and notifies the agent, unless they have another open subscription. Reopening a subscription restores the badge if the application is approved, even if an admin had removed the badge by hand.

</details>

<details>
<summary><strong>Documents</strong></summary>

- Verification documents are stored privately under `<agent id>/`. Only the agent and admins can read them.
- Admins open them through 5-minute signed URLs, and see the passport photograph next to each application.

</details>

<details>
<summary><strong>Messages</strong></summary>

- Only the two participants can read or write a conversation. Admins can't read it either.
- The database refuses a message whose sender isn't the signed-in user, or that comes from a suspended account. Messages can't be edited or deleted.
- Customers start conversations through `start_conversation`, which refuses unpublished listings and the agent's own listings.
- The chat shows a message as sent only after the server confirms it. Failed sends show "Not sent", with Retry and Discard.

</details>

<details>
<summary><strong>Inspections</strong></summary>

- A database trigger enforces who can make each status change and when:
  - Pending → Accepted, Declined or Rescheduled
  - Rescheduled → Accepted or Cancelled
  - Accepted → Completed or Cancelled
- Slots are validated: Lagos time, 09:00–17:00, at least 2 hours ahead, within 60 days.
- Each slot can be booked once, and each customer can have one open request per property.

</details>

<details>
<summary><strong>Reports</strong></summary>

- Anyone signed in and not suspended can report a listing or an agent, but never themselves or their own listings. Agents can also report customers they've dealt with (in a conversation or an inspection).
- One open report per person per listing or account, and at most 10 a day, so the queue can't be flooded.
- Reporters see their own reports. Only admins see everyone's, and only admins close them (through `admin_review_report`, which is audited).
- When five different people report the same listing or account, it is taken down automatically and labelled high risk until an admin reviews it. A listing is hidden. An account is suspended, and a suspended agent's live listings are hidden too.
- Only admins clear the label (`admin_clear_high_risk`, audited). Clearing restores what the takedown hid and closes the open reports.

</details>

<details>
<summary><strong>Admin actions</strong></summary>

- Every admin action is checked in the database (`is_admin()` reads the role from the JWT's `app_metadata`) and written to `admin_audit_log`.
- Admins can't suspend themselves or other admins.
- Admins can't activate a subscription. Activation needs a verified payment row, which only the `payments` function writes.

</details>

<details>
<summary><strong>Paid placements</strong></summary>

- Agents can request Featured or Promoted for a live listing, and any signed-in user can apply for an advert.
- An admin reviews every request first. Approval only unlocks payment. Declining needs a reason, and the requester is notified either way.
- Prices come from `platform_settings` (set in Admin → Settings), never from the app.
- Nothing goes live until the `payments` function records a verified charge. The `after_payment` trigger then starts the window: it sets `featured_until`/`promoted_until` or creates the advertisement.
- Agents can't set those windows themselves, and clients can't write requests, reviews or payments directly.

</details>

<details>
<summary><strong>Ranking</strong></summary>

- In Explore's default "Recommended" order, promoted listings that match the search come first, then verified agents' listings, then the newest.
- In the price and date sorts, the chosen order wins and verification only breaks ties.
- Featured and similar listings also show verified agents first.

</details>

<details>
<summary><strong>Emails</strong></summary>

- Clients can't read or write `email_outbox`; only triggers and the service role can. The functions that claim, describe and finish emails are only executable by the service role.
- Users read and change only their own `email_preferences` row.
- Unsubscribe links are signed (HMAC-SHA256 with `EMAIL_DISPATCH_SECRET`) and only ever turn emails off.
- Links in emails only lead to internal app paths, using the same rule as the `notifications.route` check.

</details>

<details>
<summary><strong>Accounts and storage</strong></summary>

- A suspended user can't sign in (Supabase Auth ban), and RLS refuses their writes.
- Images must be JPG, PNG or WebP, up to 10 MB. The app checks the file signature, and the bucket checks the MIME type.
- Uploads go under `<user id>/…`. Listing photos also need the user to own the listing named in the path.
- Files are never overwritten (`upsert: false`), and users can only delete their own.

</details>

## Tests

```bash
flutter analyze
flutter test
```

The Flutter tests run against the demo backend, which follows the same rules as the database.

The database rules are tested separately by `supabase/tests/rls_checks.sql`. Run it against a throwaway local PostgreSQL 15+ server, never a real project:

```bash
PGHOST=localhost PGUSER=postgres ./supabase/tests/run.sh
```

## Roadmap

These aren't built yet:

- **Automatic recurring charges.** Agents renew by paying for each period. Paystack recurring charges (saved cards) aren't set up.
- **Push notifications on iOS and the web.** Only the Android app registers for pushes. Everyone still gets the in-app notification centre, which works through Realtime.

## Contributing

1. Fork the repository and create a branch from `main`.
2. Run `dart run build_runner build` after changing any Freezed or JSON model.
3. Make sure `flutter analyze` and `flutter test` pass.
4. If you change a database rule, add a new migration (never edit an applied one) and cover it in `supabase/tests/rls_checks.sql`.
5. Open a pull request that describes the change.

Never commit `env.json`, `supabase/functions/.env` or any secret key.

## Licence

No licence has been chosen yet, so all rights are reserved by the author. Please ask before reusing the code.
