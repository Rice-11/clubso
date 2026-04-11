import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

type ProvisionPayload = {
  access_token?: string;
  email?: string;
  password?: string;
  full_name?: string;
  role?: string;
  university_id?: string;
};

serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return jsonError('Method not allowed', 405);
  }

  let body: ProvisionPayload;
  try {
    body = await req.json();
  } catch {
    return jsonError('Invalid JSON body', 400);
  }

  const headerToken = extractBearerToken(
    req.headers.get('Authorization') ?? req.headers.get('authorization'),
  );
  const bodyToken =
    typeof body.access_token === 'string' && body.access_token.trim().length > 0
      ? body.access_token.trim()
      : null;
  const callerToken = headerToken ?? bodyToken;

  if (!callerToken) {
    return jsonError('Missing caller authorization token', 401);
  }

  const supabaseClient = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_ANON_KEY') ?? '',
    { global: { headers: { Authorization: `Bearer ${callerToken}` } } },
  );

  const supabaseAdmin = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  );

  try {
    const {
      data: { user },
      error: userError,
    } = await supabaseClient.auth.getUser();

    if (userError || !user) {
      return jsonError('Invalid token or session expired', 401);
    }

    const { data: callerProfile, error: roleCheckError } = await supabaseAdmin
      .from('profile')
      .select('role')
      .eq('user_id', user.id)
      .maybeSingle();

    if (roleCheckError) {
      return jsonError('Failed to verify caller role: ' + roleCheckError.message, 500);
    }
    if (!callerProfile || callerProfile.role !== 'super_admin') {
      return jsonError('Forbidden: Super Admin access required', 403);
    }

    const { email, password, full_name, role, university_id } = body;

    if (!email || !password || !full_name || !role) {
      return jsonError('Missing required fields: email, password, full_name, role', 400);
    }
    if (!['super_admin', 'club_admin'].includes(role)) {
      return jsonError('Invalid role. Must be super_admin or club_admin', 400);
    }
    if (role === 'club_admin' && !university_id) {
      return jsonError('university_id is required for club_admin role', 400);
    }

    const { data: newUserData, error: createError } = await supabaseAdmin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });

    if (createError || !newUserData.user) {
      const message = createError?.message ?? 'Failed to create auth user';
      const normalizedMessage = message.toLowerCase();
      const status =
        normalizedMessage.includes('already') || normalizedMessage.includes('exists')
          ? 409
          : 400;
      return jsonError(message, status);
    }

    const authUserId = newUserData.user.id;

    // New auth users already get a default profile row from handle_new_user().
    // Update that row directly to avoid firing BEFORE INSERT role-integrity checks.
    const { data: updatedProfile, error: profileUpdateError } = await supabaseAdmin
      .from('profile')
      .update({ full_name, email, role })
      .eq('user_id', authUserId)
      .select('id')
      .maybeSingle();

    if (profileUpdateError) {
      await supabaseAdmin.auth.admin.deleteUser(authUserId);
      throw new Error(profileUpdateError.message);
    }

    let profileId: string;

    if (updatedProfile?.id) {
      profileId = updatedProfile.id;
    } else {
      const { data: insertedProfile, error: profileInsertError } = await supabaseAdmin
        .from('profile')
        .insert({ user_id: authUserId, full_name, email, role })
        .select('id')
        .single();

      if (profileInsertError || !insertedProfile) {
        await supabaseAdmin.auth.admin.deleteUser(authUserId);
        throw new Error(profileInsertError?.message ?? 'Failed to create profile');
      }

      profileId = insertedProfile.id;
    }

    if (role === 'club_admin') {
      const { error: adminUserError } = await supabaseAdmin
        .from('admin_user')
        .insert({ profile_id: profileId, university_id });

      if (adminUserError) {
        await supabaseAdmin.auth.admin.deleteUser(authUserId);
        throw new Error(adminUserError.message);
      }
    }

    return new Response(JSON.stringify({ success: true, profile_id: profileId }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : String(err);
    return jsonError(message, 500);
  }
});

function jsonError(message: string, status: number): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

function extractBearerToken(authHeader: string | null): string | null {
  if (!authHeader) return null;
  const token = authHeader.replace(/^Bearer\s+/i, '').trim();
  return token.length > 0 ? token : null;
}
