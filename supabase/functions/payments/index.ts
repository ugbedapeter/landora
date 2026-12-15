// Landora — payments Edge Function (Paystack)
//
// Takes payment for approved listing promotions and advert applications,
// and for agents' monthly verification subscriptions.
// The Paystack secret key lives only here. The amount always comes from
// the request row in the database, never from the app, and a payment is
// recorded as succeeded only after Paystack confirms it (verify call or a
// signed webhook). The `after_payment` trigger then activates the request.
//
// App calls (signed-in user's JWT required):
//   POST { "action": "initialize", "purpose": "listing_promotion" | "advertisement" | "subscription", "request_id": "<uuid>" }
//     (for "subscription", request_id is the agent's subscription id, and an
//      optional "plan_id" picks which active plan the month is paid on; the
//      subscription switches to it once the payment is verified)
//     → 200 { "reference", "authorization_url", "amount" }
//   POST { "action": "verify", "reference": "<ref>" }
//     → 200 { "status": "succeeded" | "pending" | "failed" }
//
// Paystack webhook (no JWT; authenticated by the x-paystack-signature HMAC):
//   POST <Paystack event>  → 200
//
// Deploy with JWT verification off, because Paystack can't send one; the
// function checks the caller itself:
//   supabase functions deploy payments --no-verify-jwt
//   supabase secrets set PAYSTACK_SECRET_KEY=sk_live_...
// Then set the webhook URL in the Paystack dashboard to
//   https://<project>.supabase.co/functions/v1/payments
//
// Environment: PAYSTACK_SECRET_KEY (required). SUPABASE_URL,
// SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY are set by Supabase.
// Optional: PAYMENTS_CALLBACK_URL (where Paystack returns the browser after
// paying) and APP_ALLOWED_ORIGINS (comma-separated web origins; unset
// allows any site, which is safe because calls need the user's JWT).

import { createClient, type SupabaseClient } from 'jsr:@supabase/supabase-js@2';

const PAYSTACK = 'https://api.paystack.co';
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const REFERENCE = /^lnd_[a-z0-9_]{8,64}$/;
const PLAN_ID = /^[A-Za-z0-9_-]{1,64}$/;

type Purpose = 'listing_promotion' | 'advertisement' | 'subscription';
type RequestPurpose = Exclude<Purpose, 'subscription'>;
const PURPOSES: Purpose[] = ['listing_promotion', 'advertisement', 'subscription'];
const TABLES: Record<RequestPurpose, { table: string; owner: string }> = {
  listing_promotion: { table: 'listing_promotions', owner: 'agent_id' },
  advertisement: { table: 'ad_applications', owner: 'applicant_id' },
};

/** Renewing is allowed until the plan is paid this far ahead. */
const MAX_PAID_AHEAD_MS = 35 * 24 * 60 * 60 * 1000;

type Due = { amount: number; planId?: string } | { error: string; status: number };

/** What a listing promotion or advert costs, if it's awaiting payment. */
async function requestDue(
  admin: SupabaseClient,
  userId: string,
  purpose: RequestPurpose,
  requestId: string,
): Promise<Due> {
  const { table, owner } = TABLES[purpose];
  const { data: request, error } = await admin
    .from(table)
    .select(`id, amount, status, ${owner}`)
    .eq('id', requestId)
    .maybeSingle();
  if (error) throw error;
  // Same answer for "missing" and "not yours".
  if (!request || (request as Record<string, unknown>)[owner] !== userId) {
    return { error: 'Request not found.', status: 404 };
  }
  if (request.status !== 'approved') {
    return { error: 'This request isn’t awaiting payment.', status: 409 };
  }
  return { amount: Number(request.amount) };
}

/**
 * One month of the agent's plan at the plan's current price. With
 * [planId], the month is priced on that plan instead (the agent switching
 * plans when renewing); only plans on offer can be picked.
 */
async function subscriptionDue(
  admin: SupabaseClient,
  userId: string,
  subscriptionId: string,
  planId?: string,
): Promise<Due> {
  const { data: sub, error } = await admin
    .from('subscriptions')
    .select('id, agent_id, status, plan_id, current_period_end')
    .eq('id', subscriptionId)
    .maybeSingle();
  if (error) throw error;
  if (!sub || sub.agent_id !== userId) return { error: 'Subscription not found.', status: 404 };
  if (sub.status === 'cancelled') {
    return { error: 'This subscription was cancelled. Contact Landora support to reopen it.', status: 409 };
  }
  if (!['pending_payment', 'active', 'expired'].includes(sub.status)) {
    return { error: 'This subscription can’t be paid for.', status: 409 };
  }
  if (
    sub.status === 'active' && sub.current_period_end &&
    new Date(sub.current_period_end).getTime() - Date.now() > MAX_PAID_AHEAD_MS
  ) {
    return { error: 'You’re already paid up for next month.', status: 409 };
  }
  const chosen = planId ?? sub.plan_id;
  const { data: plan, error: planError } = await admin
    .from('subscription_plans')
    .select('id, monthly_price, is_active')
    .eq('id', chosen)
    .maybeSingle();
  if (planError) throw planError;
  if (chosen !== sub.plan_id && (!plan || !plan.is_active)) {
    return { error: 'That plan isn’t available any more.', status: 409 };
  }
  const amount = Number(plan?.monthly_price ?? 0);
  if (!(amount > 0)) return { error: 'This plan has no price set yet.', status: 409 };
  return { amount, planId: chosen };
}

/** "https://Site.app/" and "'https://site.app'" both become "https://site.app". */
function normalizeOrigin(value: string): string {
  return value.trim().replace(/^['"]|['"]$/g, '').replace(/\/+$/, '').toLowerCase();
}

// Calls are authorized by the user's bearer JWT, never by cookies, so a
// foreign page gains nothing from CORS access. APP_ALLOWED_ORIGINS can
// still restrict browsers to known sites; unset (or "*") allows any.
function corsHeaders(origin: string | null): Record<string, string> {
  const allowed = (Deno.env.get('APP_ALLOWED_ORIGINS') ?? '')
    .split(',')
    .map(normalizeOrigin)
    .filter(Boolean);
  const headers: Record<string, string> = {
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Vary': 'Origin',
  };
  if (allowed.length === 0 || allowed.includes('*')) {
    headers['Access-Control-Allow-Origin'] = '*';
  } else if (origin && allowed.includes(normalizeOrigin(origin))) {
    headers['Access-Control-Allow-Origin'] = origin;
  } else if (origin) {
    console.warn(`CORS: ${origin} is not in APP_ALLOWED_ORIGINS`);
  }
  return headers;
}

function json(body: unknown, status: number, cors: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
}

function secretKey(): string {
  const key = Deno.env.get('PAYSTACK_SECRET_KEY');
  if (!key) throw new Error('PAYSTACK_SECRET_KEY is not set');
  return key;
}

function serviceClient(): SupabaseClient {
  return createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false } },
  );
}

async function hmacSha512Hex(key: string, body: string): Promise<string> {
  const k = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(key),
    { name: 'HMAC', hash: 'SHA-512' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign('HMAC', k, new TextEncoder().encode(body));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function newReference(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(12));
  const hex = Array.from(bytes).map((b) => b.toString(16).padStart(2, '0')).join('');
  return `lnd_${Date.now().toString(36)}_${hex}`;
}

/** Asks Paystack about a reference and, if it was paid in full, records it. */
async function settle(admin: SupabaseClient, reference: string): Promise<'succeeded' | 'pending' | 'failed'> {
  const { data: payment, error } = await admin
    .from('payments')
    .select('id, amount, currency, status')
    .eq('reference', reference)
    .maybeSingle();
  if (error) throw error;
  if (!payment) return 'failed';
  if (payment.status === 'succeeded') return 'succeeded';
  if (payment.status === 'failed' || payment.status === 'refunded') return 'failed';

  const res = await fetch(`${PAYSTACK}/transaction/verify/${encodeURIComponent(reference)}`, {
    headers: { Authorization: `Bearer ${secretKey()}` },
  });
  if (!res.ok) return 'pending';
  const body = await res.json();
  const tx = body?.data;
  const status: string = tx?.status ?? '';

  if (status === 'success') {
    const expectedKobo = Math.round(Number(payment.amount) * 100);
    if (tx.currency !== payment.currency || Number(tx.amount) < expectedKobo) {
      console.error(`Amount mismatch for ${reference}`);
      await admin.from('payments').update({ status: 'failed' }).eq('id', payment.id).eq('status', 'pending');
      return 'failed';
    }
    // Only a pending row flips, so a retried verify or webhook can't
    // activate twice. The after_payment trigger starts the paid window.
    const { error: upd } = await admin
      .from('payments')
      .update({ status: 'succeeded', verified_at: new Date().toISOString() })
      .eq('id', payment.id)
      .eq('status', 'pending');
    if (upd) throw upd;
    return 'succeeded';
  }
  if (status === 'failed' || status === 'reversed') {
    await admin.from('payments').update({ status: 'failed' }).eq('id', payment.id).eq('status', 'pending');
    return 'failed';
  }
  // ongoing, pending, abandoned, queued…: the user may still finish paying.
  return 'pending';
}

async function initialize(
  admin: SupabaseClient,
  user: { id: string; email?: string },
  purpose: Purpose,
  requestId: string,
  planId: string | undefined,
  cors: Record<string, string>,
): Promise<Response> {
  const due = purpose === 'subscription'
    ? await subscriptionDue(admin, user.id, requestId, planId)
    : await requestDue(admin, user.id, purpose, requestId);
  if ('error' in due) return json({ error: due.error }, due.status, cors);
  if (!user.email) {
    return json({ error: 'Add an email address to your account to pay.' }, 400, cors);
  }

  const reference = newReference();
  const amount = due.amount;
  const res = await fetch(`${PAYSTACK}/transaction/initialize`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${secretKey()}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      email: user.email,
      amount: String(Math.round(amount * 100)),
      currency: 'NGN',
      reference,
      callback_url: Deno.env.get('PAYMENTS_CALLBACK_URL') || undefined,
      metadata: { purpose, request_id: requestId, user_id: user.id, plan_id: due.planId },
    }),
  });
  const body = await res.json().catch(() => null);
  const url: string | undefined = body?.data?.authorization_url;
  if (!res.ok || !body?.status || !url) {
    console.error('Paystack initialize failed', res.status, body?.message);
    return json({ error: 'The payment service is unavailable. Try again shortly.' }, 502, cors);
  }

  const { error: ins } = await admin.from('payments').insert({
    user_id: user.id,
    purpose,
    request_id: requestId,
    plan_id: due.planId ?? null,
    amount,
    currency: 'NGN',
    provider: 'paystack',
    reference,
    authorization_url: url,
    status: 'pending',
  });
  if (ins) throw ins;

  return json({ reference, authorization_url: url, amount }, 200, cors);
}

Deno.serve(async (req) => {
  const cors = corsHeaders(req.headers.get('Origin'));
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405, cors);

  try {
    const raw = await req.text();
    const admin = serviceClient();

    // Paystack webhook.
    const signature = req.headers.get('x-paystack-signature');
    if (signature) {
      const expected = await hmacSha512Hex(secretKey(), raw);
      if (!timingSafeEqual(expected, signature.toLowerCase())) {
        return json({ error: 'Invalid signature' }, 401);
      }
      const event = JSON.parse(raw);
      const reference: unknown = event?.data?.reference;
      if (event?.event === 'charge.success' && typeof reference === 'string') {
        // Re-verify with Paystack rather than trusting the event body.
        await settle(admin, reference);
      }
      return json({ received: true }, 200);
    }

    // App calls: authenticate the user from their JWT.
    const authHeader = req.headers.get('Authorization') ?? '';
    const userClient = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } }, auth: { persistSession: false } },
    );
    const { data: auth, error: authError } = await userClient.auth.getUser();
    if (authError || !auth?.user) return json({ error: 'Sign in to pay.' }, 401, cors);
    const user = auth.user;

    const { data: profile } = await admin
      .from('profiles')
      .select('suspended_at')
      .eq('id', user.id)
      .maybeSingle();
    if (profile?.suspended_at) return json({ error: 'Your account is suspended.' }, 403, cors);

    let input: Record<string, unknown>;
    try {
      input = JSON.parse(raw);
    } catch {
      return json({ error: 'Invalid request.' }, 400, cors);
    }

    if (input.action === 'initialize') {
      const purpose = input.purpose as Purpose;
      const requestId = input.request_id;
      const planId = input.plan_id;
      if (!PURPOSES.includes(purpose) || typeof requestId !== 'string' || !UUID.test(requestId)) {
        return json({ error: 'Invalid request.' }, 400, cors);
      }
      if (
        planId !== undefined &&
        (purpose !== 'subscription' || typeof planId !== 'string' || !PLAN_ID.test(planId))
      ) {
        return json({ error: 'Invalid request.' }, 400, cors);
      }
      return await initialize(admin, user, purpose, requestId, planId as string | undefined, cors);
    }

    if (input.action === 'verify') {
      const reference = input.reference;
      if (typeof reference !== 'string' || !REFERENCE.test(reference)) {
        return json({ error: 'Invalid reference.' }, 400, cors);
      }
      const { data: own } = await admin
        .from('payments')
        .select('user_id')
        .eq('reference', reference)
        .maybeSingle();
      if (!own || own.user_id !== user.id) return json({ error: 'Payment not found.' }, 404, cors);
      return json({ status: await settle(admin, reference) }, 200, cors);
    }

    return json({ error: 'Unknown action.' }, 400, cors);
  } catch (e) {
    console.error('payments error', e instanceof Error ? e.message : e);
    return json({ error: 'Something went wrong. Please try again.' }, 500, cors);
  }
});
