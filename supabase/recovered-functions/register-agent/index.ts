import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function randomReferral() {
  return `BRX-${Math.floor(1000 + Math.random() * 9000)}`;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    if (!supabaseUrl || !serviceRoleKey) {
      return new Response(JSON.stringify({ error: "Server configuration is incomplete." }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const body = await req.json().catch(() => null) as {
      email?: string;
      password?: string;
      firstName?: string;
      lastName?: string;
      phone?: string;
      referralCode?: string | null;
    } | null;

    const email = body?.email?.trim().toLowerCase();
    const password = body?.password ?? "";
    const firstName = body?.firstName?.trim();
    const lastName = body?.lastName?.trim();
    const phone = body?.phone?.trim();
    const referredByCode = body?.referralCode?.trim() || null;

    if (!email || !password || !firstName || !lastName || !phone) {
      return new Response(JSON.stringify({ error: "Missing registration fields." }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: existingList, error: listError } = await adminClient.auth.admin.listUsers({ page: 1, perPage: 1000 });
    if (listError) {
      return new Response(JSON.stringify({ error: listError.message }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const existingUser = existingList.users.find((user) => user.email?.toLowerCase() === email);
    if (existingUser) {
      return new Response(JSON.stringify({ error: "An account with this email already exists." }), {
        status: 409,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: existingPhoneProfile, error: phoneLookupError } = await adminClient
      .from("users_profile")
      .select("id")
      .eq("phone", phone)
      .maybeSingle();

    if (phoneLookupError) {
      return new Response(JSON.stringify({ error: phoneLookupError.message }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    if (existingPhoneProfile?.id) {
      return new Response(JSON.stringify({ error: "An account with this phone number already exists." }), {
        status: 409,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    let referredBy: string | null = null;
    if (referredByCode) {
      const { data: referringProfile } = await adminClient
        .from("users_profile")
        .select("id")
        .eq("referral_code", referredByCode)
        .maybeSingle();
      referredBy = referringProfile?.id ?? null;
    }

    const { data: created, error: createError } = await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { source: "mobile-register-agent" },
    });

    if (createError || !created.user) {
      return new Response(JSON.stringify({ error: createError?.message ?? "Unable to create account." }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const userId = created.user.id;
    const { error: profileError } = await adminClient.from("users_profile").insert({
      id: userId,
      first_name_en: firstName,
      last_name_en: lastName,
      first_name_ar: firstName,
      last_name_ar: lastName,
      display_name: `${firstName} ${lastName}`,
      phone,
      referral_code: randomReferral(),
      referred_by: referredBy,
      verification_status: "pending",
      phone_verified: false,
      phone_verified_at: null,
    });

    if (profileError) {
      await adminClient.auth.admin.deleteUser(userId, true);
      return new Response(JSON.stringify({ error: profileError.message }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ success: true, userId, referredByApplied: Boolean(referredBy) }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Unexpected error";
    return new Response(JSON.stringify({ error: message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
