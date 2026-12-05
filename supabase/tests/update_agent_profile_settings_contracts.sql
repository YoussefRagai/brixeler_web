-- Rollback-only contract for the owner-only agent profile settings RPC.
begin;

select set_config('agent_profile_settings.owner_id', 'b7100000-0000-4000-8000-000000000001', true);
select set_config('agent_profile_settings.other_id', 'b7100000-0000-4000-8000-000000000002', true);
select set_config('agent_profile_settings.suspended_id', 'b7100000-0000-4000-8000-000000000003', true);
select set_config('agent_profile_settings.missing_id', 'b7100000-0000-4000-8000-000000000004', true);
select set_config('agent_profile_settings.malformed_id', 'b7100000-0000-4000-8000-000000000005', true);

insert into auth.users(id)
values
  (current_setting('agent_profile_settings.owner_id')::uuid),
  (current_setting('agent_profile_settings.other_id')::uuid),
  (current_setting('agent_profile_settings.suspended_id')::uuid),
  (current_setting('agent_profile_settings.missing_id')::uuid),
  (current_setting('agent_profile_settings.malformed_id')::uuid);

insert into public.users_profile(
  id,
  first_name_en,
  last_name_en,
  first_name_ar,
  last_name_ar,
  display_name,
  bio,
  phone,
  referral_code,
  notification_preferences,
  profile_visibility,
  show_earnings_on_profile,
  show_deal_count_on_profile,
  account_status,
  account_lifecycle_state,
  verification_status
)
values
  (
    current_setting('agent_profile_settings.owner_id')::uuid,
    'Settings', 'Owner', 'Settings', 'Owner', 'Settings Display',
    'settings bio unchanged', '+20109720001', 'SETTINGS970001',
    '{"push": false, "email": true, "sms": true, "deal_updates": false, "property_updates": true, "referral_updates": false, "badge_updates": true, "marketing": true}'::jsonb,
    'agents_only', false, true, 'active', 'active', 'verified'
  ),
  (
    current_setting('agent_profile_settings.other_id')::uuid,
    'Settings', 'Other', 'Settings', 'Other', 'Other Display',
    'other bio unchanged', '+20109720002', 'SETTINGS970002',
    '{"push": true, "email": false, "sms": false, "deal_updates": true, "property_updates": true, "referral_updates": true, "badge_updates": true, "marketing": true}'::jsonb,
    'public', true, false, 'active', 'active', 'verified'
  ),
  (
    current_setting('agent_profile_settings.suspended_id')::uuid,
    'Settings', 'Suspended', 'Settings', 'Suspended', 'Suspended Display',
    'suspended bio unchanged', '+20109720003', 'SETTINGS970003',
    '{"push": true, "email": true, "sms": false, "deal_updates": true, "property_updates": true, "referral_updates": true, "badge_updates": true, "marketing": false}'::jsonb,
    'agents_only', false, true, 'suspended', 'suspended', 'verified'
  ),
  (
    current_setting('agent_profile_settings.malformed_id')::uuid,
    'Settings', 'Malformed', 'Settings', 'Malformed', 'Malformed Display',
    'malformed bio unchanged', '+20109720004', 'SETTINGS970004',
    '[]'::jsonb,
    'agents_only', false, true, 'active', 'active', 'verified'
  );

do $$
declare
  signature constant text := 'public.update_agent_profile_settings(jsonb,text,boolean,boolean)';
  function_arguments text;
  function_definition text;
  function_result text;
  allowed_update_column text;
  legacy_update_columns constant text[] := array[
    'display_name',
    'phone',
    'bio',
    'profile_picture_url',
    'bank_name',
    'bank_account_holder',
    'bank_account_number',
    'bank_iban',
    'bank_swift_code',
    'language_preference',
    'notification_preferences',
    'profile_visibility',
    'show_earnings_on_profile',
    'show_deal_count_on_profile'
  ]::text[];
begin
  if to_regprocedure(signature) is null then
    raise exception 'update_agent_profile_settings has the wrong signature';
  end if;

  select pg_get_function_result(signature::regprocedure)
  into function_result;
  if function_result <> 'void' then
    raise exception 'update_agent_profile_settings must return void';
  end if;

  if pg_get_function_identity_arguments(signature::regprocedure)
     <> 'p_notification_patch jsonb, p_profile_visibility text, p_show_earnings_on_profile boolean, p_show_deal_count_on_profile boolean' then
    raise exception 'update_agent_profile_settings identity arguments are not the fixed settings contract';
  end if;

  select pg_get_function_arguments(signature::regprocedure)
  into function_arguments;
  if function_arguments ~* '(^|,)\s*(p_)?(user|agent|profile|account)_id\b'
     or function_arguments ~* '(^|,)\s*(p_)?id\b' then
    raise exception 'update_agent_profile_settings accepts a client-controlled identity';
  end if;

  if not exists (
    select 1
    from pg_proc procedure_row
    where procedure_row.oid = signature::regprocedure
      and procedure_row.prosecdef
      and procedure_row.proconfig = array['search_path=pg_catalog, public, extensions']
  ) then
    raise exception 'update_agent_profile_settings must be SECURITY DEFINER with a fixed pg_catalog-first search_path';
  end if;

  select regexp_replace(
    lower(pg_get_functiondef(signature::regprocedure)),
    '\s+', ' ', 'g'
  )
  into function_definition;

  if function_definition not like '%auth.uid()%' then
    raise exception 'update_agent_profile_settings must bind the owner from auth.uid()';
  end if;
  if function_definition not like '%current_account_not_suspended()%' then
    raise exception 'update_agent_profile_settings lost its active-account guard';
  end if;
  if function_definition not like '%for update%' then
    raise exception 'update_agent_profile_settings must lock the owner row with FOR UPDATE';
  end if;
  if function_definition !~ 'update public\.users_profile (profile )?set notification_preferences = [^,]+, profile_visibility = [^,]+, show_earnings_on_profile = [^,]+, show_deal_count_on_profile = [^,]+ where profile\.id = actor_id' then
    raise exception 'update_agent_profile_settings must update only the four settings columns for the auth.uid() owner';
  end if;

  if not has_function_privilege('authenticated', signature, 'EXECUTE') then
    raise exception 'authenticated is missing update_agent_profile_settings EXECUTE';
  end if;
  if has_function_privilege('anon', signature, 'EXECUTE') then
    raise exception 'anon can execute update_agent_profile_settings';
  end if;
  if exists (
    select 1
    from pg_proc procedure_row
    cross join lateral aclexplode(
      coalesce(procedure_row.proacl, acldefault('f', procedure_row.proowner))
    ) acl
    where procedure_row.oid = signature::regprocedure
      and acl.grantee = 0
      and acl.privilege_type = 'EXECUTE'
  ) then
    raise exception 'PUBLIC can execute update_agent_profile_settings';
  end if;

  -- This migration must not revoke the established direct profile-update
  -- allowlist. The RPC is additive while older mobile flows are migrated.
  foreach allowed_update_column in array legacy_update_columns loop
    if not has_column_privilege(
      'authenticated', 'public.users_profile', allowed_update_column, 'UPDATE'
    ) then
      raise exception 'authenticated lost legacy users_profile UPDATE on %', allowed_update_column;
    end if;
  end loop;

  if not has_table_privilege('service_role', 'public.users_profile', 'UPDATE') then
    raise exception 'service role lost users_profile UPDATE while adding settings RPC';
  end if;
end;
$$;

-- Anonymous callers cannot reach the function at all.
set local role anon;
select set_config('request.jwt.claim.role', 'anon', true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'agents_only', false, true);
  exception when insufficient_privilege then
    rejected := true;
  end;
  if not rejected then
    raise exception 'anonymous caller executed update_agent_profile_settings';
  end if;
end;
$$;
reset role;

-- An authenticated request without an Auth subject is rejected by the function.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', '', true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'agents_only', false, true);
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'settings RPC accepted an authenticated request without a subject';
  end if;
end;
$$;
reset role;

-- Suspended accounts fail closed through current_account_not_suspended().
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_profile_settings.suspended_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'agents_only', false, true);
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'suspended account changed profile settings';
  end if;
end;
$$;
reset role;

-- An authenticated subject without an owner profile fails instead of inserting.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_profile_settings.missing_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'agents_only', false, true);
  exception when no_data_found then
    if sqlerrm <> 'Owner profile not found' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'settings RPC accepted a subject without an owner profile';
  end if;
end;
$$;
reset role;

-- The owner patch merges into existing keys and never changes another profile.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_profile_settings.owner_id'), true);
do $$
declare
  merged_notifications constant jsonb :=
    '{"push": true, "email": true, "sms": true, "deal_updates": false, "property_updates": true, "referral_updates": false, "badge_updates": true, "marketing": false}'::jsonb;
  notification_only_notifications constant jsonb :=
    '{"push": true, "email": false, "sms": true, "deal_updates": false, "property_updates": true, "referral_updates": false, "badge_updates": true, "marketing": false}'::jsonb;
  saved_profile public.users_profile%rowtype;
begin
  perform public.update_agent_profile_settings(
    '{"push": true, "marketing": false}'::jsonb,
    'public',
    true,
    false
  );

  select * into saved_profile
  from public.users_profile
  where id = auth.uid();

  if saved_profile.notification_preferences is distinct from merged_notifications then
    raise exception 'notification patch did not merge into existing keys';
  end if;
  if saved_profile.profile_visibility <> 'public'
     or saved_profile.show_earnings_on_profile is distinct from true
     or saved_profile.show_deal_count_on_profile is distinct from false then
    raise exception 'settings RPC did not persist the requested visibility flags';
  end if;
  if saved_profile.display_name <> 'Settings Display'
     or saved_profile.bio <> 'settings bio unchanged'
     or saved_profile.phone <> '+20109720001'
     or saved_profile.account_status <> 'active' then
    raise exception 'settings RPC changed a column outside the four settings columns';
  end if;

  -- A notification-only call preserves the privacy fields read under the same
  -- row lock. This is the single-session contract for the concurrent
  -- notification/privacy race covered by the implementation's FOR UPDATE.
  perform public.update_agent_profile_settings(
    '{"email": false}'::jsonb,
    null,
    null,
    null
  );

  select * into saved_profile
  from public.users_profile
  where id = auth.uid();

  if saved_profile.notification_preferences is distinct from
       notification_only_notifications
     or saved_profile.profile_visibility <> 'public'
     or saved_profile.show_earnings_on_profile is distinct from true
     or saved_profile.show_deal_count_on_profile is distinct from false then
    raise exception 'notification-only settings call overwrote privacy values';
  end if;

  -- A privacy write with an empty patch preserves the notification value from
  -- the preceding notification-only write.
  perform public.update_agent_profile_settings('{}'::jsonb, 'agents_only', false, true);

  select * into saved_profile
  from public.users_profile
  where id = auth.uid();

  if saved_profile.notification_preferences is distinct from notification_only_notifications
     or saved_profile.profile_visibility <> 'agents_only'
     or saved_profile.show_earnings_on_profile is distinct from false
     or saved_profile.show_deal_count_on_profile is distinct from true then
    raise exception 'privacy settings call overwrote notification values';
  end if;

  -- Partial NULL privacy input is ambiguous and must not be accepted.
  begin
    perform public.update_agent_profile_settings('{}'::jsonb, null, false, true);
    raise exception 'partial-null privacy settings were accepted';
  exception when invalid_parameter_value then
    if sqlerrm <> 'Privacy settings must be provided together' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'public', null, false);
    raise exception 'partial-null privacy settings were accepted';
  exception when invalid_parameter_value then
    if sqlerrm <> 'Privacy settings must be provided together' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'public', true, null);
    raise exception 'partial-null privacy settings were accepted';
  exception when invalid_parameter_value then
    if sqlerrm <> 'Privacy settings must be provided together' then raise; end if;
  end;

  -- Invalid inputs are rejected without mutating the owner row.
  begin
    perform public.update_agent_profile_settings(null, 'agents_only', false, true);
    raise exception 'null notification patch was accepted';
  exception when invalid_parameter_value then
    if sqlerrm not like 'Notification preferences patch must be a JSON object%' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('[]'::jsonb, 'agents_only', false, true);
    raise exception 'array notification patch was accepted';
  exception when invalid_parameter_value then
    if sqlerrm not like 'Notification preferences patch must be a JSON object%' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('{"unknown_key": true}'::jsonb, 'agents_only', false, true);
    raise exception 'non-allowlisted notification key was accepted';
  exception when invalid_parameter_value then
    if sqlerrm not like 'Notification preferences patch contains an unsupported key or non-boolean value%' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('{"push": "true"}'::jsonb, 'agents_only', false, true);
    raise exception 'string notification value was accepted';
  exception when invalid_parameter_value then
    if sqlerrm not like 'Notification preferences patch contains an unsupported key or non-boolean value%' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('{"push": 1}'::jsonb, 'agents_only', false, true);
    raise exception 'numeric notification value was accepted';
  exception when invalid_parameter_value then
    if sqlerrm not like 'Notification preferences patch contains an unsupported key or non-boolean value%' then raise; end if;
  end;

  begin
    perform public.update_agent_profile_settings('{}'::jsonb, 'private', false, true);
    raise exception 'invalid profile visibility was accepted';
  exception when invalid_parameter_value then
    if sqlerrm <> 'Profile visibility must be agents_only or public' then raise; end if;
  end;

  select * into saved_profile
  from public.users_profile
  where id = auth.uid();

  if saved_profile.notification_preferences is distinct from notification_only_notifications
     or saved_profile.profile_visibility <> 'agents_only'
     or saved_profile.show_earnings_on_profile is distinct from false
     or saved_profile.show_deal_count_on_profile is distinct from true then
    raise exception 'rejected settings input mutated the owner row';
  end if;

  -- An empty notification-only patch is allowed and preserves every existing
  -- notification and privacy key.
  perform public.update_agent_profile_settings('{}'::jsonb, null, null, null);

  select * into saved_profile
  from public.users_profile
  where id = auth.uid();

  if saved_profile.notification_preferences is distinct from notification_only_notifications then
    raise exception 'empty notification patch changed existing keys';
  end if;
  if saved_profile.profile_visibility <> 'agents_only'
     or saved_profile.show_earnings_on_profile is distinct from false
     or saved_profile.show_deal_count_on_profile is distinct from true then
    raise exception 'empty notification patch overwrote privacy settings';
  end if;
end;
$$;
reset role;

-- Existing malformed JSON is rejected before the merge rather than being
-- coerced into an array by jsonb concatenation.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_profile_settings.malformed_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.update_agent_profile_settings('{"push": true}'::jsonb, null, null, null);
  exception when invalid_parameter_value then
    if sqlerrm <> 'Existing notification preferences must be a JSON object or null' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'malformed notification preferences were merged';
  end if;
  if not exists (
    select 1
    from public.users_profile profile
    where profile.id = current_setting('agent_profile_settings.malformed_id')::uuid
      and profile.notification_preferences = '[]'::jsonb
  ) then
    raise exception 'malformed notification preferences changed';
  end if;
end;
$$;
reset role;

do $$
declare
  other_profile public.users_profile%rowtype;
begin
  select * into other_profile
  from public.users_profile
  where id = current_setting('agent_profile_settings.other_id')::uuid;

  if other_profile.notification_preferences is distinct from
       '{"push": true, "email": false, "sms": false, "deal_updates": true, "property_updates": true, "referral_updates": true, "badge_updates": true, "marketing": true}'::jsonb
     or other_profile.profile_visibility <> 'public'
     or other_profile.show_earnings_on_profile is distinct from true
     or other_profile.show_deal_count_on_profile is distinct from false
     or other_profile.display_name <> 'Other Display'
     or other_profile.bio <> 'other bio unchanged' then
    raise exception 'owner settings call changed another profile';
  end if;

  if exists (
    select 1 from public.users_profile
    where id = current_setting('agent_profile_settings.missing_id')::uuid
  ) then
    raise exception 'settings RPC created a missing owner profile';
  end if;
end;
$$;

rollback;
