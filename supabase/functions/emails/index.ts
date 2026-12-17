// Landora — emails Edge Function (Resend)
//
// Sends the emails queued in public.email_outbox: a welcome email after
// sign-up, and emails for in-app notifications (messages, inspections,
// listings and verification, billing, account). The database decides what
// to queue and when (see the email_notifications migration); this function
// decides whether each one is still wanted, renders it and sends it.
// The Resend API key lives only here.
//
// Calls:
//   POST (Authorization: Bearer <EMAIL_DISPATCH_SECRET>)
//     From pg_cron (public.dispatch_due_emails) every minute when emails
//     are due. Sends what is due → 200 { "sent", "skipped", "retried" }
//   POST ?u=<token>   (body "List-Unsubscribe=One-Click")
//     One-click unsubscribe from a mail client (RFC 8058) → 200
//   POST { "action": "unsubscribe", "token": "<token>" }
//     From the app's /unsubscribe page → 200 { "category" }
//   Tokens are signed with EMAIL_DISPATCH_SECRET, so no sign-in is needed.
//
// Deploy with JWT verification off (pg_cron and mail clients can't send a
// user JWT); the function checks callers itself:
//   supabase functions deploy emails --no-verify-jwt
//   supabase secrets set RESEND_API_KEY=re_... EMAIL_FROM="Landora <hello@mail.landora.ng>" \
//     EMAIL_DISPATCH_SECRET=<long random string> PUBLIC_SITE_URL=https://landora.ng
//
// Environment: RESEND_API_KEY, EMAIL_FROM, EMAIL_DISPATCH_SECRET and
// PUBLIC_SITE_URL (required). Optional: EMAIL_REPLY_TO, EMAIL_LOGO_URL
// (header logo; defaults to <PUBLIC_SITE_URL>/icons/Icon-192.png), and
// EMAIL_FUNCTION_URL (this function's public URL, for unsubscribe headers;
// defaults to <SUPABASE_URL>/functions/v1/emails). SUPABASE_URL and
// SUPABASE_SERVICE_ROLE_KEY are set by Supabase.

import { createClient, type SupabaseClient } from 'jsr:@supabase/supabase-js@2';
import {
  type Category,
  type EmailContext,
  type Rendered,
  renderNotification,
  renderWelcome,
} from './templates.ts';

const RESEND = 'https://api.resend.com/emails';

/** Categories users can turn off ('all' turns off every one of them). */
const OPTIONAL: Category[] = ['messages', 'inspections', 'listings', 'billing'];
type UnsubscribeScope = Exclude<Category, 'account'> | 'all';
const SCOPES: UnsubscribeScope[] = [...OPTIONAL, 'all'] as UnsubscribeScope[];
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Stop claiming new emails after this long, well inside the time limit. */
const RUN_BUDGET_MS = 45_000;
/** Resend's default limit is a few requests a second per team. */
const SEND_GAP_MS = 550;

interface OutboxRow {
  id: string;
  user_id: string;
  category: Category;
}

type Outcome =
  | { result: 'sent'; providerId: string }
  | { result: 'skipped'; reason: string }
  | { result: 'retry'; reason: string };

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

const CORS: Record<string, string> = {
  // Unsubscribe tokens are the only credential, so any page may call.
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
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

async function hmac(message: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(env('EMAIL_DISPATCH_SECRET')),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(message));
  return base64Url(new Uint8Array(sig));
}

/** "<user id>.<scope>.<signature>": safe to put in links. */
async function unsubscribeToken(userId: string, scope: UnsubscribeScope): Promise<string> {
  return `${userId}.${scope}.${await hmac(`unsubscribe:${userId}:${scope}`)}`;
}

async function readToken(token: string): Promise<{ userId: string; scope: UnsubscribeScope } | null> {
  const [userId, scope, sig, ...rest] = token.split('.');
  if (rest.length || !userId || !UUID.test(userId) || !SCOPES.includes(scope as UnsubscribeScope) || !sig) {
    return null;
  }
  const expected = await hmac(`unsubscribe:${userId}:${scope}`);
  return timingSafeEqual(expected, sig) ? { userId, scope: scope as UnsubscribeScope } : null;
}

function siteUrl(): string {
  return env('PUBLIC_SITE_URL').replace(/\/+$/, '');
}

/**
 * The header logo: EMAIL_LOGO_URL if set, otherwise the web app's icon.
 * Mail apps can only load it from a public https address, so a local
 * (http://localhost) site gets no logo rather than a broken image.
 */
function logoUrl(): string | null {
  const explicit = Deno.env.get('EMAIL_LOGO_URL')?.trim();
  if (explicit) return explicit;
  const site = siteUrl();
  return site.startsWith('https://') ? `${site}/icons/Icon-192.png` : null;
}

function functionUrl(): string {
  const explicit = Deno.env.get('EMAIL_FUNCTION_URL')?.trim();
  return (explicit || `${env('SUPABASE_URL')}/functions/v1/emails`).replace(/\/+$/, '');
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

// ---------------------------------------------------------------------------
// Sending
// ---------------------------------------------------------------------------

/** Whether this email should still go out, and if so what it says. */
async function compose(
  ctx: EmailContext,
): Promise<{ skip: string } | { rendered: Rendered; unsubscribe: string | null }> {
  if (!ctx.email) return { skip: 'no email address' };
  if (ctx.category !== 'account' && !ctx.enabled) return { skip: 'turned off by the user' };
  if (ctx.category !== 'account' && ctx.suspended) return { skip: 'account suspended' };
  if (ctx.kind === 'welcome' && ctx.role === 'admin') return { skip: 'staff account' };
  if (ctx.kind === 'notification' && !ctx.notification) return { skip: 'notification gone' };
  if (ctx.category === 'messages' && (!ctx.chat || ctx.chat.unread < 1)) {
    return { skip: 'messages already read' };
  }

  const scope = ctx.category === 'account' ? null : ctx.category;
  const token = scope ? await unsubscribeToken(ctx.user_id, scope) : null;
  const links = {
    site: siteUrl(),
    // The app page explains and confirms; mail clients use the header.
    unsubscribe: token ? `${siteUrl()}/unsubscribe?u=${encodeURIComponent(token)}` : null,
    logo: logoUrl(),
  };
  const rendered = ctx.kind === 'welcome' ? renderWelcome(ctx, links) : renderNotification(ctx, links);
  return {
    rendered,
    unsubscribe: token ? `${functionUrl()}?u=${encodeURIComponent(token)}` : null,
  };
}

async function send(row: OutboxRow, ctx: EmailContext): Promise<Outcome> {
  const composed = await compose(ctx);
  if ('skip' in composed) return { result: 'skipped', reason: composed.skip };
  const { rendered, unsubscribe } = composed;

  const headers: Record<string, string> = {};
  if (unsubscribe) {
    headers['List-Unsubscribe'] = `<${unsubscribe}>`;
    headers['List-Unsubscribe-Post'] = 'List-Unsubscribe=One-Click';
  }
  const replyTo = Deno.env.get('EMAIL_REPLY_TO')?.trim();

  let res: Response;
  try {
    res = await fetch(RESEND, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${env('RESEND_API_KEY')}`,
        'Content-Type': 'application/json',
        // A retried run can't send the same email twice.
        'Idempotency-Key': `landora-email-${row.id}`,
      },
      body: JSON.stringify({
        from: env('EMAIL_FROM'),
        to: [ctx.email],
        subject: rendered.subject,
        html: rendered.html,
        text: rendered.text,
        ...(replyTo ? { reply_to: replyTo } : {}),
        headers,
        tags: [{ name: 'category', value: ctx.category }, { name: 'kind', value: ctx.kind }],
      }),
    });
  } catch (e) {
    return { result: 'retry', reason: `network: ${e instanceof Error ? e.message : e}` };
  }

  const body = await res.json().catch(() => ({}));
  if (res.ok && typeof body?.id === 'string') return { result: 'sent', providerId: body.id };
  const reason = `Resend ${res.status}: ${body?.message ?? body?.name ?? 'no details'}`;
  // Rate limits and Resend outages are worth retrying; a rejected request
  // (bad address, unverified domain) won't fix itself.
  if (res.status === 429 || res.status >= 500) return { result: 'retry', reason };
  return { result: 'skipped', reason };
}

async function dispatch(admin: SupabaseClient) {
  const started = Date.now();
  const counts = { sent: 0, skipped: 0, retried: 0 };

  while (Date.now() - started < RUN_BUDGET_MS) {
    const { data: rows, error } = await admin.rpc('claim_due_emails', { p_limit: 20 });
    if (error) throw error;
    if (!rows?.length) break;

    for (const row of rows as OutboxRow[]) {
      let outcome: Outcome;
      try {
        const { data: ctx, error: ctxError } = await admin.rpc('email_context', { p_id: row.id });
        if (ctxError) throw ctxError;
        outcome = ctx ? await send(row, ctx as EmailContext) : { result: 'skipped', reason: 'email gone' };
      } catch (e) {
        outcome = { result: 'retry', reason: e instanceof Error ? e.message : String(e) };
      }

      const { error: finishError } = await admin.rpc('finish_email', {
        p_id: row.id,
        p_result: outcome.result,
        p_provider_id: outcome.result === 'sent' ? outcome.providerId : null,
        p_error: outcome.result === 'sent' ? null : outcome.reason,
      });
      if (finishError) console.error('finish_email failed', row.id, finishError.message);

      if (outcome.result === 'sent') counts.sent++;
      else if (outcome.result === 'skipped') counts.skipped++;
      else {
        counts.retried++;
        console.warn('email will be retried', row.id, outcome.reason);
      }
      if (outcome.result === 'sent') await sleep(SEND_GAP_MS);
    }
  }
  return counts;
}

// ---------------------------------------------------------------------------
// Unsubscribe
// ---------------------------------------------------------------------------

async function unsubscribe(admin: SupabaseClient, token: string): Promise<UnsubscribeScope | null> {
  const parsed = await readToken(token);
  if (!parsed) return null;
  const off = parsed.scope === 'all'
    ? Object.fromEntries(OPTIONAL.map((c) => [c, false]))
    : { [parsed.scope]: false };
  const { error } = await admin
    .from('email_preferences')
    .upsert({ user_id: parsed.userId, ...off }, { onConflict: 'user_id' });
  if (error) {
    // The account was deleted: nothing left to email.
    if (error.code === '23503') return parsed.scope;
    throw error;
  }
  return parsed.scope;
}

// ---------------------------------------------------------------------------

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const admin = serviceClient();
    const url = new URL(req.url);

    // One-click unsubscribe from a mail client's button.
    const headerToken = url.searchParams.get('u');
    if (headerToken) {
      const scope = await unsubscribe(admin, headerToken);
      return scope ? json({ unsubscribed: scope }, 200) : json({ error: 'Invalid link.' }, 400);
    }

    // pg_cron, with the shared secret.
    const auth = req.headers.get('Authorization') ?? '';
    if (auth.startsWith('Bearer ') && timingSafeEqual(auth, `Bearer ${env('EMAIL_DISPATCH_SECRET')}`)) {
      return json(await dispatch(admin), 200);
    }

    // The app's unsubscribe page. (Its Authorization header carries the
    // anon key, which is not the secret above.)
    let input: Record<string, unknown> = {};
    try {
      input = await req.json();
    } catch {
      // Fall through to the error below.
    }
    if (input.action === 'unsubscribe' && typeof input.token === 'string' && input.token.length < 300) {
      const scope = await unsubscribe(admin, input.token);
      return scope ? json({ category: scope }, 200) : json({ error: 'This link is invalid.' }, 400);
    }
    return json({ error: 'Unauthorized' }, 401);
  } catch (e) {
    console.error('emails error', e instanceof Error ? e.message : e);
    return json({ error: 'Something went wrong. Please try again.' }, 500);
  }
});
