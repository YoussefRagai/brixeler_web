-- Rollback-only behavioral contract for self-service agent profile completion.
begin;

select set_config('profile_completion.owner_id', '98000000-0000-0000-0000-000000000101', true);
select set_config('profile_completion.unconfirmed_id', '98000000-0000-0000-0000-000000000102', true);
select set_config('profile_completion.referrer_id', '98000000-0000-0000-0000-000000000103', true);
select set_config('profile_completion.other_id', '98000000-0000-0000-0000-000000000104', true);
select set_config('profile_completion.admin_id', '98000000-0000-0000-0000-000000000105', true);
select set_config('profile_completion.developer_actor_id', '98000000-0000-0000-0000-000000000106', true);
select set_config('profile_completion.developer_tenant_id', '98000000-0000-0000-0000-000000000107', true);
select set_config('profile_completion.developer_account_id', '98000000-0000-0000-0000-000000000108', true);

insert into auth.users(id, email, email_confirmed_at)
values
  (
    current_setting('profile_completion.owner_id')::uuid,
    'profile-completion-owner@example.invalid',
    now()
  ),
  (
    current_setting('profile_completion.unconfirmed_id')::uuid,
    'profile-completion-unconfirmed@example.invalid',
    null
  ),
  (
    current_setting('profile_completion.referrer_id')::uuid,
    'profile-completion-referrer@example.invalid',
    now()
  ),
  (
    current_setting('profile_completion.other_id')::uuid,
    'profile-completion-other@example.invalid',
    now()
  ),
  (
    current_setting('profile_completion.admin_id')::uuid,
    'profile-completion-admin@example.invalid',
    now()
  ),
  (
    current_setting('profile_completion.developer_actor_id')::uuid,
    'profile-completion-developer@example.invalid',
    now()
  );

insert into public.developers(id, name)
values (
  current_setting('profile_completion.developer_tenant_id')::uuid,
  'Profile completion blocked tenant'
);

insert into public.admins(id, is_active)
values (
  current_setting('profile_completion.admin_id')::uuid,
  false
);

insert into public.developer_accounts(
  id, developer_id, auth_user_id, role, status, email
)
values (
  current_setting('profile_completion.developer_account_id')::uuid,
  current_setting('profile_completion.developer_tenant_id')::uuid,
  current_setting('profile_completion.developer_actor_id')::uuid,
  'developer_super_admin',
  'revoked',
  'profile-completion-developer@example.invalid'
);

insert into public.users_profile(
  id, first_name_en, last_name_en, first_name_ar, last_name_ar, phone, referral_code
)
values (
  current_setting('profile_completion.referrer_id')::uuid,
  'Referrer', 'Agent', 'Referrer', 'Agent', '+201011110001', 'BRX-REF-000001'
);

do $$
declare
  signature constant text := 'public.complete_agent_profile(text,text,text,text)';
  function_result text;
  function_arguments text;
begin
  if has_function_privilege('anon', signature, 'EXECUTE') then
    raise exception 'anon can execute complete_agent_profile';
  end if;
  if not has_function_privilege('authenticated', signature, 'EXECUTE') then
    raise exception 'authenticated is missing complete_agent_profile EXECUTE';
  end if;

  if not exists (
    select 1
    from pg_proc procedure_row
    where procedure_row.oid = signature::regprocedure
      and procedure_row.prosecdef
      and procedure_row.proconfig::text like '%search_path%'
  ) then
    raise exception 'complete_agent_profile must be SECURITY DEFINER with an explicit search_path';
  end if;

  select pg_get_function_result(signature::regprocedure) into function_result;
  if function_result ~* '(phone|first_name|last_name|display_name|referred_by|account_status|verification_documents)' then
    raise exception 'complete_agent_profile exposes private profile fields in its result';
  end if;

  select pg_get_function_arguments(signature::regprocedure) into function_arguments;
  if function_arguments ~* '(p_id|agent_id|user_id)' then
    raise exception 'complete_agent_profile accepts a client-controlled profile identity';
  end if;
end;
$$;

-- Unauthenticated callers cannot reach the function, and an authenticated
-- request without an Auth subject is rejected by the function itself.
set local role anon;
select set_config('request.jwt.claim.role', 'anon', true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Anon', 'Agent', '+201012345678');
  exception when insufficient_privilege then
    rejected := true;
  end;
  if not rejected then
    raise exception 'anonymous profile completion was accepted';
  end if;
end;
$$;
reset role;

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', '', true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Missing', 'Subject', '+201012345678');
  exception when insufficient_privilege then
    if sqlerrm <> 'Authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'profile completion without an Auth subject was accepted';
  end if;
end;
$$;
reset role;

-- A real Auth user is not enough until Supabase Auth has confirmed the email.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('profile_completion.unconfirmed_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Unconfirmed', 'Agent', '+201012345679');
  exception when insufficient_privilege then
    if sqlerrm <> 'Email confirmation required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'unconfirmed email completed a profile';
  end if;
  if exists (
    select 1 from public.users_profile
    where id = current_setting('profile_completion.unconfirmed_id')::uuid
  ) then
    raise exception 'unconfirmed email left a profile row';
  end if;
end;
$$;
reset role;

-- Confirmed owners get a minimal profile bound to auth.uid(), with server-owned
-- verification/account fields and a strong generated share code.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('profile_completion.owner_id'), true);
do $$
declare
  created_id uuid;
  created_code text;
  saved_profile public.users_profile%rowtype;
  retry_id uuid;
  retry_code text;
  retried_profile public.users_profile%rowtype;
begin
  select result.id, result.referral_code
  into created_id, created_code
  from public.complete_agent_profile(
    '  Ada  ',
    '  Lovelace  ',
    '  +201012345678  ',
    '  brx-ref-000001  '
  ) result;

  if created_id is distinct from current_setting('profile_completion.owner_id')::uuid then
    raise exception 'profile id was not derived from auth.uid()';
  end if;
  if created_code !~ '^BRX-[0-9A-F]{12}$' or char_length(created_code) > 20 then
    raise exception 'generated referral code is not strong or bounded';
  end if;
  if created_code = 'BRX-REF-000001' then
    raise exception 'client controlled the generated referral code';
  end if;

  select * into saved_profile
  from public.users_profile
  where id = created_id;

  if saved_profile.first_name_en <> 'Ada'
     or saved_profile.last_name_en <> 'Lovelace'
     or saved_profile.first_name_ar <> 'Ada'
     or saved_profile.last_name_ar <> 'Lovelace'
     or saved_profile.display_name <> 'Ada Lovelace'
     or saved_profile.phone <> '+201012345678'
     or saved_profile.referral_code <> created_code
     or saved_profile.referred_by <> current_setting('profile_completion.referrer_id')::uuid then
    raise exception 'profile completion did not persist the validated identity fields';
  end if;

  if saved_profile.phone_verified is distinct from false
     or saved_profile.phone_verified_at is not null
     or saved_profile.verification_status <> 'pending'
     or saved_profile.verified_at is not null then
    raise exception 'profile completion trusted protected phone verification fields';
  end if;

  if saved_profile.account_status <> 'active'
     or saved_profile.account_lifecycle_state <> 'active'
     or saved_profile.is_demo is distinct from false
     or saved_profile.bank_details_approved is distinct from false
     or saved_profile.total_deals <> 0
     or saved_profile.total_referrals <> 0
     or saved_profile.base_commission_rate <> 2.50
     or saved_profile.referral_bonus_rate <> 0.00 then
    raise exception 'profile completion did not leave protected account and commission fields at defaults';
  end if;

  -- A retry wins over new arguments, including an invalid referral code, and
  -- must not alter the completed profile.
  select result.id, result.referral_code
  into retry_id, retry_code
  from public.complete_agent_profile(
    'Changed',
    'Person',
    '+201099999999',
    'INVALID-CODE'
  ) result;

  if retry_id <> created_id or retry_code <> created_code then
    raise exception 'idempotent retry returned a different profile';
  end if;

  select * into retried_profile
  from public.users_profile
  where id = created_id;

  if retried_profile.first_name_en <> saved_profile.first_name_en
     or retried_profile.last_name_en <> saved_profile.last_name_en
     or retried_profile.phone <> saved_profile.phone
     or retried_profile.referral_code <> saved_profile.referral_code
     or retried_profile.referred_by <> saved_profile.referred_by
     or retried_profile.verification_status <> saved_profile.verification_status
     or retried_profile.phone_verified <> saved_profile.phone_verified
     or retried_profile.updated_at <> saved_profile.updated_at then
    raise exception 'idempotent retry altered an existing profile';
  end if;
end;
$$;
reset role;

-- Confirmed dashboard identities cannot create a mobile profile, even when the
-- dashboard account is inactive or revoked.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('profile_completion.admin_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Admin', 'Agent', '+201012345680');
  exception when insufficient_privilege then
    if sqlerrm <> 'Insufficient privilege' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'inactive admin identity completed a mobile profile';
  end if;
end;
$$;
reset role;

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('profile_completion.developer_actor_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Developer', 'Agent', '+201012345681');
  exception when insufficient_privilege then
    if sqlerrm <> 'Insufficient privilege' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'revoked developer identity completed a mobile profile';
  end if;
end;
$$;
reset role;

do $$
begin
  if exists (
    select 1 from public.users_profile
    where id = current_setting('profile_completion.admin_id')::uuid
  ) then
    raise exception 'admin identity left a mobile profile row';
  end if;

  if exists (
    select 1 from public.users_profile
    where id = current_setting('profile_completion.developer_actor_id')::uuid
  ) then
    raise exception 'developer identity left a mobile profile row';
  end if;
end;
$$;

-- Another confirmed owner cannot claim the same phone, create a profile row,
-- or mutate the first owner's row.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('profile_completion.other_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Other', 'Agent', '+201012345678');
  exception when unique_violation then
    if sqlerrm <> 'Phone number is already in use' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'duplicate phone number was accepted';
  end if;

end;
$$;
reset role;

do $$
begin
  if exists (
    select 1 from public.users_profile
    where id = current_setting('profile_completion.other_id')::uuid
  ) then
    raise exception 'duplicate phone attempt created a cross-owner profile';
  end if;

  if not exists (
    select 1 from public.users_profile
    where id = current_setting('profile_completion.owner_id')::uuid
      and phone = '+201012345678'
      and first_name_en = 'Ada'
      and last_name_en = 'Lovelace'
  ) then
    raise exception 'duplicate phone attempt changed the owner profile';
  end if;
end;
$$;

-- An unknown share code fails instead of silently dropping the referral.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('profile_completion.other_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.complete_agent_profile('Other', 'Agent', '+201098765432', 'DOES-NOT-EXIST');
  exception when raise_exception then
    if sqlerrm <> 'Referral code is invalid' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'invalid referral code was ignored';
  end if;

  if exists (
    select 1 from public.users_profile
    where id = current_setting('profile_completion.other_id')::uuid
  ) then
    raise exception 'invalid referral code left a partial profile row';
  end if;
end;
$$;
reset role;

rollback;
