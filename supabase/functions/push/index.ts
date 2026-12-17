// Landora — push Edge Function (Firebase Cloud Messaging)
//
// Sends the pushes queued in public.push_outbox: one per in-app
// notification, to each of the user's registered Android devices. The
// database decides what to queue (see the push_notifications migration);
// this function sends it through the FCM HTTP v1 API and removes device
// tokens Firebase no longer accepts. The Firebase service account lives
// only here.
//
// Calls:
//   POST (Authorization: Bearer <PUSH_DISPATCH_SECRET>)
//     From the database when a notification is created, and from pg_cron
//     (public.dispatch_due_pushes) every minute when pushes are due.
//     Sends what is due → 200 { "sent", "skipped", "retried", "removedTokens" }
//
// Deploy with JWT verification off (the database can't send a user JWT);
// the function checks the shared secret itself:
//   supabase functions deploy push --no-verify-jwt
//   supabase secrets set PUSH_DISPATCH_SECRET=<long random string> \
//     FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)"
//
// Environment: PUSH_DISPATCH_SECRET and FIREBASE_SERVICE_ACCOUNT (the JSON
// key of a service account in the Firebase project, with the "Firebase
// Cloud Messaging API Admin" role). SUPABASE_URL and
// SUPABASE_SERVICE_ROLE_KEY are set by Supabase.

import { createClient, type SupabaseClient } from 'jsr:@supabase/supabase-js@2';

/** Stop claiming new pushes after this long, well inside the time limit. */
const RUN_BUDGET_MS = 45_000;
/** Requests to FCM in flight at once. */
const CONCURRENCY = 20;
/** Must match the channel the app creates (MainActivity.kt). */
const ANDROID_CHANNEL = 'landora_updates';
const BRAND_COLOR = '#174B3A';

interface OutboxRow {
  id: string;
}

interface PushContext {
  id: string;
  user_id: string;
  notification: { id: string; type: string; title: string; body: string; route: string | null };
  category: string | null;
  suspended: boolean;
  tokens: string[];
}

interface Finished {
  id: string;
  result: 'sent' | 'skipped' | 'retry';
  delivered: number;
  error: string | null;
}

/** What happened to one device. */
type Delivery = 'delivered' | 'dead' | 'retry' | 'rejected';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function env(name: string): string {
  const value = Deno.env.get(name)?.trim();
  if (!value) throw new Error(`${name} is not set`);
  return value;
}

function serviceClient(): SupabaseClient {
  return createClient(env('SUPABASE_URL'), env('SUPABASE_SERVICE_ROLE_KEY'), {
    auth: { persistSession: false },
  });
}

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function base64Url(bytes: Uint8Array): string {
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

const utf8 = (s: string) => new TextEncoder().encode(s);

/** Runs [task] over [items], at most [limit] at a time. */
async function mapLimited<T, R>(items: T[], limit: number, task: (item: T) => Promise<R>): Promise<R[]> {
  const results = new Array<R>(items.length);
  let next = 0;
  const workers = Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (next < items.length) {
      const i = next++;
      results[i] = await task(items[i]);
    }
  });
  await Promise.all(workers);
  return results;
}

// ---------------------------------------------------------------------------
// Firebase access token (OAuth 2.0 with the service account's key)
// ---------------------------------------------------------------------------

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

let account: ServiceAccount | null = null;
let accessToken: { value: string; expires: number } | null = null;
/** The token request in flight, shared by concurrent sends. */
let pendingToken: Promise<string> | null = null;

function serviceAccount(): ServiceAccount {
  if (account) return account;
  let parsed: Partial<ServiceAccount>;
  try {
    parsed = JSON.parse(env('FIREBASE_SERVICE_ACCOUNT'));
  } catch {
    throw new Error('FIREBASE_SERVICE_ACCOUNT is not valid JSON');
  }
  if (!parsed.project_id || !parsed.client_email || !parsed.private_key) {
    throw new Error(
      'FIREBASE_SERVICE_ACCOUNT is missing project_id, client_email or private_key. ' +
        'It must be a service account key (Firebase → Project settings → Service accounts → ' +
        'Generate new private key), not google-services.json.',
    );
  }
  account = parsed as ServiceAccount;
  return account;
}

async function signingKey(pem: string): Promise<CryptoKey> {
  const body = pem
    .replace(/\\n/g, '\n')
    .replace(/-----(BEGIN|END) PRIVATE KEY-----/g, '')
    .replace(/\s+/g, '');
  const der = Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
  return crypto.subtle.importKey(
    'pkcs8',
    der,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
}

/** A Google access token for FCM, reused until a minute before it expires. */
function fcmAccessToken(): Promise<string> {
  if (accessToken && accessToken.expires - 60_000 > Date.now()) return Promise.resolve(accessToken.value);
  pendingToken ??= requestAccessToken().finally(() => {
    pendingToken = null;
  });
  return pendingToken;
}

async function requestAccessToken(): Promise<string> {
  const sa = serviceAccount();
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(utf8(JSON.stringify({ alg: 'RS256', typ: 'JWT' })));
  const claims = base64Url(utf8(JSON.stringify({
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  })));
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    await signingKey(sa.private_key),
    utf8(`${header}.${claims}`),
  );
  const assertion = `${header}.${claims}.${base64Url(new Uint8Array(signature))}`;

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok || typeof body?.access_token !== 'string') {
    throw new Error(`Google token ${res.status}: ${body?.error_description ?? body?.error ?? 'no details'}`);
  }
  accessToken = { value: body.access_token, expires: Date.now() + (body.expires_in ?? 3600) * 1000 };
  return accessToken.value;
}

// ---------------------------------------------------------------------------
// Sending
// ---------------------------------------------------------------------------

/** The FCM message for one device. */
function message(ctx: PushContext, token: string) {
  const n = ctx.notification;
  const isChat = n.type === 'message';
  return {
    token,
    notification: { title: n.title, body: n.body },
    // Read by the app when the notification is tapped. FCM data values
    // must be strings.
    data: { route: n.route ?? '', notification_id: n.id, type: n.type },
    android: {
      // Chat and inspection updates are time-sensitive; announcements and
      // the rest can wait for the phone's next wake-up.
      priority: isChat || n.type === 'inspection' ? 'HIGH' : 'NORMAL',
      // A day is long enough: after that it's in the app's bell anyway.
      ttl: '86400s',
      notification: {
        channel_id: ANDROID_CHANNEL,
        color: BRAND_COLOR,
        // A newer message in the same chat replaces the older one.
        ...(isChat && n.route ? { tag: n.route } : {}),
      },
    },
  };
}

async function deliver(ctx: PushContext, token: string): Promise<{ delivery: Delivery; reason?: string }> {
  // Setup problems (a wrong service account, Google refusing the key) throw
  // here, outside the network try below, so the whole batch is retried with
  // the real reason rather than one labelled as a network error.
  const url = `https://fcm.googleapis.com/v1/projects/${serviceAccount().project_id}/messages:send`;
  const bearer = await fcmAccessToken();
  let res: Response;
  try {
    res = await fetch(url, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${bearer}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ message: message(ctx, token) }),
    });
  } catch (e) {
    return { delivery: 'retry', reason: `network: ${e instanceof Error ? e.message : e}` };
  }
  if (res.ok) {
    await res.body?.cancel();
    return { delivery: 'delivered' };
  }

  const body = await res.json().catch(() => ({}));
  const status: string = body?.error?.status ?? '';
  const codes: string[] = (body?.error?.details ?? [])
    .map((d: { errorCode?: string }) => d?.errorCode)
    .filter(Boolean);
  const reason = `FCM ${res.status} ${codes[0] ?? status}: ${body?.error?.message ?? 'no details'}`;

  // The app was uninstalled or its data cleared, or the token belongs to
  // another Firebase project: this device will never get pushes again.
  if (codes.includes('UNREGISTERED') || codes.includes('SENDER_ID_MISMATCH') || res.status === 404) {
    return { delivery: 'dead', reason };
  }
  // A malformed token is just as dead; any other bad request won't fix itself.
  if (res.status === 400) {
    return { delivery: /registration token/i.test(reason) ? 'dead' : 'rejected', reason };
  }
  if (res.status === 401) accessToken = null;
  // Quotas, outages and auth problems: worth another go.
  return { delivery: 'retry', reason };
}

async function send(ctx: PushContext): Promise<{ finished: Finished; dead: string[] }> {
  const skip = (reason: string) => ({
    finished: { id: ctx.id, result: 'skipped' as const, delivered: 0, error: reason },
    dead: [],
  });
  if (ctx.suspended && ctx.category !== 'account') return skip('account suspended');
  if (!ctx.tokens.length) return skip('no devices');

  const results = await mapLimited(ctx.tokens, 5, (t) => deliver(ctx, t));
  const delivered = results.filter((r) => r.delivery === 'delivered').length;
  const dead = ctx.tokens.filter((_, i) => results[i].delivery === 'dead');
  const firstError = results.find((r) => r.reason)?.reason ?? null;

  if (delivered > 0) {
    return { finished: { id: ctx.id, result: 'sent', delivered, error: firstError }, dead };
  }
  if (results.some((r) => r.delivery === 'retry')) {
    return { finished: { id: ctx.id, result: 'retry', delivered: 0, error: firstError }, dead };
  }
  return { finished: { id: ctx.id, result: 'skipped', delivered: 0, error: firstError ?? 'no devices' }, dead };
}

async function dispatch(admin: SupabaseClient) {
  const started = Date.now();
  const counts = { sent: 0, skipped: 0, retried: 0, removedTokens: 0 };

  while (Date.now() - started < RUN_BUDGET_MS) {
    const { data: rows, error } = await admin.rpc('claim_due_pushes', { p_limit: 100 });
    if (error) throw error;
    if (!rows?.length) break;
    const ids = (rows as OutboxRow[]).map((r) => r.id);

    let finished: Finished[];
    let dead: string[] = [];
    try {
      const { data, error: ctxError } = await admin.rpc('push_contexts', { p_ids: ids });
      if (ctxError) throw ctxError;
      const contexts = (data ?? []) as PushContext[];
      const outcomes = await mapLimited(contexts, Math.ceil(CONCURRENCY / 5), (ctx) => send(ctx));
      finished = outcomes.map((o) => o.finished);
      dead = outcomes.flatMap((o) => o.dead);
      // Claimed rows without a context lost their notification.
      const known = new Set(contexts.map((c) => c.id));
      for (const id of ids) {
        if (!known.has(id)) finished.push({ id, result: 'skipped', delivered: 0, error: 'notification gone' });
      }
    } catch (e) {
      const reason = e instanceof Error ? e.message : String(e);
      console.error('push batch failed', reason);
      finished = ids.map((id) => ({ id, result: 'retry', delivered: 0, error: reason }));
    }

    if (dead.length) {
      const { data: removed, error: removeError } = await admin.rpc('remove_device_tokens', { p_tokens: dead });
      if (removeError) console.error('remove_device_tokens failed', removeError.message);
      else counts.removedTokens += Number(removed ?? 0);
    }
    const { error: finishError } = await admin.rpc('finish_pushes', { p_results: finished });
    if (finishError) console.error('finish_pushes failed', finishError.message);

    for (const f of finished) {
      if (f.result === 'sent') counts.sent++;
      else if (f.result === 'skipped') counts.skipped++;
      else {
        counts.retried++;
        console.warn('push will be retried', f.id, f.error);
      }
    }
    // Everything failed the same way (e.g. a bad service account): stop
    // here instead of burning through the rest of the queue's attempts.
    if (finished.length && finished.every((f) => f.result === 'retry')) break;
  }
  return counts;
}

// ---------------------------------------------------------------------------

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);
  try {
    const auth = req.headers.get('Authorization') ?? '';
    if (!timingSafeEqual(auth, `Bearer ${env('PUSH_DISPATCH_SECRET')}`)) {
      return json({ error: 'Unauthorized' }, 401);
    }
    return json(await dispatch(serviceClient()), 200);
  } catch (e) {
    console.error('push error', e instanceof Error ? e.message : e);
    return json({ error: 'Something went wrong.' }, 500);
  }
});
