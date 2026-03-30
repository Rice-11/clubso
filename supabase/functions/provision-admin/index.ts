// provision-admin Edge Function — FR 1.1 (Admin Provisioning)
//
// Creates a new admin account (super_admin or club_admin) without
// disrupting the current session. Uses the service-role key to call
// the Supabase Admin API — safe because supabase.auth.signUp() would
// log out the calling super admin.
//
// Two-client design:
//   supabaseClient  — caller's JWT-scoped client (identity verification only)
//   supabaseAdmin   — service-role client (all write operations + RLS bypass)
//
// Profile write is UPDATE not INSERT because the DB has a trigger that
// auto-creates a profile row on auth.users INSERT. A subsequent INSERT
// would violate the unique constraint on profile.user_id.
//
// Rollback: if any post-createUser step fails, the auth user is deleted
// which cascades and removes the trigger-created profile.

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

serve(async (req: Request) => {
  // Preflight — must be the very first check, before any await.
  if (req.method === 'OPTIONS') {
    console.log('[provision-admin] OPTIONS preflight');
    return new Response('ok', { headers: corsHeaders });
  }

  console.log(`[provision-admin] ${req.method} request received`);

  try {
    // ── Step 0: Auth header guard ────────────────────────────────
    // Must run BEFORE creating supabaseClient — if authHeader is null the
    // non-null assertion in the createClient call silently passes null as
    // the Bearer token, Supabase Auth rejects it with {code:401,message:
    // "Invalid JWT"}, and the real cause (missing header) is invisible.
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      console.warn('[provision-admin] Missing Authorization header');
      return new Response(JSON.stringify({ error: 'Missing Authorization header' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // ── Client initialization ────────────────────────────────────
    //
    // supabaseClient: bound to the caller's JWT via the checked authHeader.
    //   Used ONLY for identity verification (getUser + role check).
    //   Never used for writes — the JWT does not have admin privileges.
    //
    // supabaseAdmin: bound to the service-role key.
    //   Bypasses RLS. Used for all auth admin calls and DB writes.
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } },
    );

    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    );

    // ── Step 1: Verify caller JWT ────────────────────────────────
    console.log('[provision-admin] Step 1: Verifying caller JWT');
    const {
      data: { user },
      error: userError,
    } = await supabaseClient.auth.getUser();

    if (userError || !user) {
      console.warn('[provision-admin] JWT rejected:', userError?.message ?? 'no user returned');
      return new Response(
        JSON.stringify({ error: 'Invalid token or session expired', details: userError }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }
    console.log('[provision-admin] Caller auth.uid:', user.id);

    // ── Step 2: Verify caller role is super_admin ────────────────
    // Query through the JWT-scoped client so RLS (when enabled) enforces
    // that the caller can only read their own profile row.
    console.log('[provision-admin] Step 2: Checking caller role');
    const { data: callerProfile, error: roleCheckError } = await supabaseClient
      .from('profile')
      .select('role')
      .eq('user_id', user.id)
      .maybeSingle();

    if (roleCheckError) {
      console.error('[provision-admin] Role check error:', roleCheckError.message);
      return jsonError('Failed to verify caller role: ' + roleCheckError.message, 500);
    }

    console.log('[provision-admin] Caller role:', callerProfile?.role ?? 'none');
    if (!callerProfile || callerProfile.role !== 'super_admin') {
      return jsonError('Forbidden: Super Admin access required', 403);
    }

    // ── Step 3: Parse and validate request body ──────────────────
    console.log('[provision-admin] Step 3: Parsing request body');
    const body = await req.json();
    const { email, password, full_name, role, university_id } = body as {
      email?: string;
      password?: string;
      full_name?: string;
      role?: string;
      university_id?: string;
    };

    console.log('[provision-admin] Payload (password redacted):', {
      email,
      full_name,
      role,
      university_id: university_id ?? null,
    });

    if (!email || !password || !full_name || !role) {
      return jsonError('Missing required fields: email, password, full_name, role', 400);
    }

    if (!['super_admin', 'club_admin'].includes(role)) {
      return jsonError('Invalid role. Must be super_admin or club_admin', 400);
    }

    if (role === 'club_admin' && !university_id) {
      return jsonError('university_id is required for club_admin role', 400);
    }

    // ── Step 4: Create auth user via Admin API ───────────────────
    // email_confirm: true — the super admin is provisioning this account
    // directly, so OTP verification is implicit. The DB trigger fires here
    // and auto-creates a skeleton profile row for the new user_id.
    console.log('[provision-admin] Step 4: Creating auth user for', email);
    const { data: newUserData, error: createError } =
      await supabaseAdmin.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
      });

    if (createError || !newUserData.user) {
      console.error('[provision-admin] createUser error:', createError?.message);
      throw new Error(createError?.message ?? 'Failed to create auth user');
    }

    const authUserId = newUserData.user.id;
    console.log('[provision-admin] Auth user created, id:', authUserId);

    // ── Step 5: Upsert the profile ───────────────────────────────
    // The DB trigger (on auth.users INSERT) normally creates a skeleton
    // profile row before this step runs. However, under concurrent load or
    // on the first provisioning attempt, the trigger commit may not have
    // landed yet — meaning a plain UPDATE returns 0 rows and the rollback
    // fires unnecessarily. Using upsert with onConflict: 'user_id' handles
    // both cases atomically:
    //   • Row already exists (trigger fired first) → UPDATE in place.
    //   • Row does not exist yet (race condition)  → INSERT, no conflict.
    console.log('[provision-admin] Step 5: Upserting profile for', authUserId);
    const { data: upsertedProfile, error: profileError } = await supabaseAdmin
      .from('profile')
      .upsert(
        { user_id: authUserId, full_name, email, role },
        { onConflict: 'user_id' },
      )
      .select('id')
      .single();

    if (profileError || !upsertedProfile) {
      console.error(
        '[provision-admin] Profile upsert error:',
        profileError?.message,
        '— rolling back auth user',
      );
      await supabaseAdmin.auth.admin.deleteUser(authUserId);
      throw new Error(profileError?.message ?? 'Failed to upsert profile');
    }

    const profileId: string = upsertedProfile.id;
    console.log('[provision-admin] Profile updated, id:', profileId);

    // ── Step 6: Link admin to university (club_admin only) ───────
    // admin_user has strict RLS — supabaseAdmin bypasses it.
    if (role === 'club_admin') {
      console.log('[provision-admin] Step 6: Inserting admin_user for university', university_id);
      const { error: adminUserError } = await supabaseAdmin
        .from('admin_user')
        .insert({ profile_id: profileId, university_id });

      if (adminUserError) {
        console.error(
          '[provision-admin] admin_user insert error:',
          adminUserError.message,
          '— rolling back auth user',
        );
        // Deleting the auth user cascades — trigger-created profile is removed too.
        await supabaseAdmin.auth.admin.deleteUser(authUserId);
        throw new Error(adminUserError.message);
      }
      console.log('[provision-admin] admin_user row created');
    }

    console.log('[provision-admin] Provisioning complete for', email);
    return new Response(
      JSON.stringify({ success: true, profile_id: profileId }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    console.error('[provision-admin] Unhandled error:', message);
    // corsHeaders must be present on every response — without them Flutter Web
    // misreads any 5xx as a CORS failure and the real message is lost.
    return jsonError(message, 500);
  }
});

function jsonError(message: string, status: number): Response {
  console.log(`[provision-admin] → ${status}:`, message);
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
