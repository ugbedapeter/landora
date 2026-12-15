// // Landora — admin-users Edge Function
// //
// // Suspends or reactivates an account. This needs the service-role key (to
// // ban the user in Supabase Auth), so it runs only here, on the server —
// // never in the Flutter apps.
// //
// // Authorisation: the caller's JWT is verified with Supabase Auth and their
// // role is read from app_metadata, which users cannot edit. Admins can't
// // suspend themselves or other admins.
// //
// // POST { "action": "suspend" | "reactivate", "user_id": "<uuid>" }
// // → 200 { "user": <profile row> } | 4xx { "error": "..." }
// //
// // Environment (set automatically by Supabase): SUPABASE_URL,
// // SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY.
// // Optional: ADMIN_ALLOWED_ORIGINS — comma-separated origins of the admin
// // web app (e.g. https://admin.landora.ng). Defaults to no browser access
// // from other origins.

// import { createClient } from 'jsr:@supabase/supabase-js@2';

// const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
// // Long enough to be indefinite; reactivation clears it.
// const BAN_DURATION = '876000h';

// function corsHeaders(origin: string | null): Record<string, string> {
//   const allowed = (Deno.env.get('ADMIN_ALLOWED_ORIGINS') ?? '')
//     .split(',')
//     .map((o) => o.trim())
//     .filter(Boolean);
//   const headers: Record<string, string> = {
//     'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
//     'Access-Control-Allow-Methods': 'POST, OPTIONS',
//     'Vary': 'Origin',
//   };
//   if (origin && allowed.includes(origin)) headers['Access-Control-Allow-Origin'] = origin;
//   return headers;
// }

// function json(body: unknown, status: number, cors: Record<string, string>): Response {
//   return new Response(JSON.stringify(body), {
//     status,
//     headers: { ...cors, 'Content-Type': 'application/json' },
//   });
// }

// Deno.serve(async (req) => {
//   const cors = corsHeaders(req.headers.get('Origin'));
//   if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
//   if (req.method !== 'POST') return json({ error: 'Method not allowed.' }, 405, cors);

//   const url = Deno.env.get('SUPABASE_URL');
//   const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
//   const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
//   if (!url || !anonKey || !serviceKey) return json({ error: 'Server is not configured.' }, 500, cors);

//   // 1. Who is calling? Verified by Supabase Auth, not taken from the body.
//   const authorization = req.headers.get('Authorization') ?? '';
//   if (!authorization.startsWith('Bearer ')) return json({ error: 'Sign in first.' }, 401, cors);
//   const caller = createClient(url, anonKey, {
//     global: { headers: { Authorization: authorization } },
//     auth: { persistSession: false },
//   });
//   const { data: me, error: meError } = await caller.auth.getUser();
//   if (meError || !me.user) return json({ error: 'Sign in first.' }, 401, cors);
//   if (me.user.app_metadata?.role !== 'admin') {
//     return json({ error: 'Only Landora administrators can do this.' }, 403, cors);
//   }

//   // 2. Validate the request.
//   let body: { action?: unknown; user_id?: unknown };
//   try {
//     body = await req.json();
//   } catch {
//     return json({ error: 'Invalid request.' }, 400, cors);
//   }
//   const action = body.action;
//   const userId = body.user_id;
//   if ((action !== 'suspend' && action !== 'reactivate') || typeof userId !== 'string' || !UUID.test(userId)) {
//     return json({ error: 'Invalid request.' }, 400, cors);
//   }
//   if (userId === me.user.id) return json({ error: 'You can’t suspend your own account.' }, 400, cors);

//   const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

//   // The acting admin must not be suspended themselves.
//   const { data: actor } = await admin.from('profiles').select('suspended_at').eq('id', me.user.id).maybeSingle();
//   if (!actor || actor.suspended_at) return json({ error: 'Only Landora administrators can do this.' }, 403, cors);

//   const { data: target, error: targetError } = await admin.auth.admin.getUserById(userId);
//   if (targetError || !target.user) return json({ error: 'User not found.' }, 404, cors);
//   if (target.user.app_metadata?.role === 'admin') {
//     return json({ error: 'Administrator accounts are managed by Landora staff.' }, 403, cors);
//   }

//   // 3. Ban/unban in Auth (stops sign-in and token refresh), then flag the
//   //    profile (RLS refuses writes from suspended users immediately).
//   const suspend = action === 'suspend';
//   const { error: banError } = await admin.auth.admin.updateUserById(userId, {
//     ban_duration: suspend ? BAN_DURATION : 'none',
//   });
//   if (banError) return json({ error: 'Couldn’t update the account. Try again.' }, 502, cors);

//   const { data: profile, error: profileError } = await admin
//     .from('profiles')
//     .update({ suspended_at: suspend ? new Date().toISOString() : null })
//     .eq('id', userId)
//     .select('id, full_name, email, phone, role, created_at, suspended_at')
//     .single();
//   if (profileError) {
//     // Keep Auth and the profile consistent.
//     await admin.auth.admin.updateUserById(userId, { ban_duration: suspend ? 'none' : BAN_DURATION });
//     return json({ error: 'Couldn’t update the account. Try again.' }, 500, cors);
//   }

//   await admin.from('admin_audit_log').insert({
//     actor_id: me.user.id,
//     action: suspend ? 'suspend_user' : 'reactivate_user',
//     target_table: 'profiles',
//     target_id: userId,
//     details: {},
//   });

//   return json({ user: profile }, 200, cors);
// });
