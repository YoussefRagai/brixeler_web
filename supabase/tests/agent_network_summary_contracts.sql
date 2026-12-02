-- Rollback-only contract for the authenticated owner referral network read.
begin;

select set_config('agent_network.owner_id', 'a7100000-0000-4000-8000-000000000001', true);
select set_config('agent_network.other_id', 'a7100000-0000-4000-8000-000000000002', true);
select set_config('agent_network.suspended_id', 'a7100000-0000-4000-8000-000000000003', true);
select set_config('agent_network.dashboard_id', 'a7100000-0000-4000-8000-000000000004', true);
select set_config('agent_network.developer_id', 'a7100000-0000-4000-8000-000000000005', true);
select set_config('agent_network.developer_tenant_id', 'a7100000-0000-4000-8000-000000000006', true);
select set_config('agent_network.developer_account_id', 'a7100000-0000-4000-8000-000000000007', true);
select set_config('agent_network.first_member_id', 'a7100000-0000-4000-8000-000000000101', true);
select set_config('agent_network.sixteenth_member_id', 'a7100000-0000-4000-8000-000000000116', true);
select set_config('agent_network.other_member_id', 'a7100000-0000-4000-8000-000000000120', true);

insert into auth.users(id)
select id
from (
  values
    (current_setting('agent_network.owner_id')::uuid),
    (current_setting('agent_network.other_id')::uuid),
    (current_setting('agent_network.suspended_id')::uuid),
    (current_setting('agent_network.dashboard_id')::uuid),
    (current_setting('agent_network.developer_id')::uuid)
) seeded(id);

insert into auth.users(id)
select ('a7100000-0000-4000-8000-' || lpad(member_number::text, 12, '0'))::uuid
from generate_series(101, 120) member_numbers(member_number);

insert into public.users_profile(
  id,
  first_name_en,
  last_name_en,
  first_name_ar,
  last_name_ar,
  display_name,
  phone,
  referral_code,
  referred_by,
  verification_status,
  total_deals,
  account_status,
  account_lifecycle_state,
  account_created_at
)
values
  (
    current_setting('agent_network.owner_id')::uuid,
    'Network', 'Owner', 'Network', 'Owner', 'Network Owner',
    '+20109710001', 'NET-OWNER-001', null, 'verified', 0, 'active', 'active', now()
  ),
  (
    current_setting('agent_network.other_id')::uuid,
    'Other', 'Owner', 'Other', 'Owner', 'Other Owner',
    '+20109710002', 'NET-OWNER-002', null, 'verified', 0, 'active', 'active', now()
  ),
  (
    current_setting('agent_network.suspended_id')::uuid,
    'Suspended', 'Owner', 'Suspended', 'Owner', 'Suspended Owner',
    '+20109710003', 'NET-OWNER-003', null, 'verified', 0, 'suspended', 'suspended', now()
  ),
  (
    current_setting('agent_network.dashboard_id')::uuid,
    'Dashboard', 'Identity', 'Dashboard', 'Identity', 'Dashboard Identity',
    '+20109710004', 'NET-OWNER-004', null, 'verified', 0, 'active', 'active', now()
  ),
  (
    current_setting('agent_network.developer_id')::uuid,
    'Developer', 'Identity', 'Developer', 'Identity', 'Developer Identity',
    '+20109710005', 'NET-OWNER-005', null, 'verified', 0, 'active', 'active', now()
  );

insert into public.admins(id, is_active)
values (current_setting('agent_network.dashboard_id')::uuid, true);

insert into public.developers(id, name, is_demo)
values (current_setting('agent_network.developer_tenant_id')::uuid, 'Network contract developer', false);

insert into public.developer_accounts(
  id, developer_id, auth_user_id, role, status, email, full_name, is_demo
)
values (
  current_setting('agent_network.developer_account_id')::uuid,
  current_setting('agent_network.developer_tenant_id')::uuid,
  current_setting('agent_network.developer_id')::uuid,
  'developer_super_admin', 'active', 'network-developer@example.invalid', 'Network Developer', false
);

insert into public.users_profile(
  id,
  first_name_en,
  last_name_en,
  first_name_ar,
  last_name_ar,
  display_name,
  phone,
  referral_code,
  referred_by,
  verification_status,
  total_deals,
  account_status,
  account_lifecycle_state,
  account_created_at
)
select
  ('a7100000-0000-4000-8000-' || lpad(member_number::text, 12, '0'))::uuid,
  'Network', 'Member ' || member_number, 'Network', 'Member ' || member_number,
  case when member_number = 101 then ' ' else 'Member ' || member_number end,
  '+201097' || lpad(member_number::text, 6, '0'),
  'NET-MEMBER-' || lpad(member_number::text, 3, '0'),
  case when member_number between 101 and 118 then current_setting('agent_network.owner_id')::uuid
       when member_number = 120 then current_setting('agent_network.other_id')::uuid
       else null end,
  case when member_number between 101 and 116 and member_number % 2 = 0 then 'verified' else 'pending' end::public.verification_status,
  case when member_number between 101 and 103 then member_number - 100 else 0 end,
  case when member_number in (117, 118) then 'suspended' else 'active' end::public.account_status,
  case when member_number = 118 then 'archived' else case when member_number in (117, 118) then 'suspended' else 'active' end end,
  now() - ((member_number - 100) || ' minutes')::interval
from generate_series(101, 118) member_numbers(member_number)
union all
select
  current_setting('agent_network.other_member_id')::uuid,
  'Other', 'Member', 'Other', 'Member', 'Other Member',
  '+20109700120', 'NET-MEMBER-120', current_setting('agent_network.other_id')::uuid,
  'verified', 1, 'active', 'active', now();

do $$
declare
  signature constant text := 'public.get_agent_network_summary()';
  function_result text;
begin
  if not has_function_privilege('authenticated', signature, 'EXECUTE') then
    raise exception 'authenticated is missing network summary EXECUTE';
  end if;
  if has_function_privilege('anon', signature, 'EXECUTE')
     or has_function_privilege('service_role', signature, 'EXECUTE') then
    raise exception 'network summary is executable outside authenticated';
  end if;

  if not exists (
    select 1
    from pg_proc procedure_row
    where procedure_row.oid = signature::regprocedure
      and procedure_row.prosecdef
      and procedure_row.provolatile = 's'
      and procedure_row.proconfig::text like '%search_path%'
  ) then
    raise exception 'network summary must be SECURITY DEFINER STABLE with an explicit search_path';
  end if;

  select pg_get_function_result(signature::regprocedure)
  into function_result;
  if function_result <> 'jsonb' then
    raise exception 'network summary must return jsonb';
  end if;

  if not exists (
    select 1
    from information_schema.columns column_row
    where column_row.table_schema = 'public'
      and column_row.table_name = 'users_profile'
      and column_row.column_name = 'account_created_at'
      and column_row.data_type = 'timestamp with time zone'
  ) then
    raise exception 'users_profile.account_created_at is required by the network member contract';
  end if;

  if exists (
    select 1
    from pg_policies policy_row
    where policy_row.schemaname = 'public'
      and policy_row.tablename = 'users_profile'
      and policy_row.policyname not in ('users-profile-select', 'users-profile-update')
  ) then
    raise exception 'network summary contract unexpectedly expanded users_profile RLS';
  end if;
end;
$$;

-- The existing owner policy still hides child rows from direct authenticated
-- reads; the RPC is the only new read boundary.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_network.owner_id'), true);

do $$
begin
  if exists (
    select 1
    from public.users_profile member_profile
    where member_profile.referred_by = current_setting('agent_network.owner_id')::uuid
  ) then
    raise exception 'users_profile RLS was expanded to expose child rows';
  end if;
end;
$$;

do $$
declare
  rejected boolean := false;
begin
  perform set_config('request.jwt.claim.sub', '', true);
  begin
    perform public.get_agent_network_summary();
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'network summary allowed an authenticated request without a subject';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_network.suspended_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.get_agent_network_summary();
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'suspended owner received a network summary';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_network.dashboard_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.get_agent_network_summary();
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'dashboard identity received a network summary';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_network.developer_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.get_agent_network_summary();
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'developer identity received a network summary';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_network.owner_id'), true);
do $$
declare
  summary jsonb;
  member_keys text[];
  first_member_id uuid;
begin
  summary := public.get_agent_network_summary();

  if not (summary ?& array['metrics', 'members'])
     or jsonb_array_length(summary->'members') <> 15 then
    raise exception 'network summary shape or cap is incorrect: %', summary;
  end if;
  if (summary->'metrics'->>'total_referrals')::integer <> 16
     or (summary->'metrics'->>'verified_referrals')::integer <> 8
     or (summary->'metrics'->>'referrals_with_first_deal')::integer <> 3 then
    raise exception 'network summary metrics are not live active-member counts: %', summary->'metrics';
  end if;

  first_member_id := (summary->'members'->0->>'id')::uuid;
  if first_member_id <> current_setting('agent_network.first_member_id')::uuid
     or summary->'members' @> jsonb_build_array(jsonb_build_object('id', current_setting('agent_network.sixteenth_member_id')::uuid)) then
    raise exception 'network summary members are not deterministically ordered and capped';
  end if;

  select array_agg(key order by key)
  into member_keys
  from jsonb_object_keys(summary->'members'->0) key;
  if member_keys <> array['account_created_at', 'display_name', 'id', 'total_deals', 'verification_status'] then
    raise exception 'network summary member projection is not the safe allowlist: %', member_keys;
  end if;
  if exists (
    select 1
    from jsonb_array_elements(summary->'members') member
    where member ?| array[
      'phone', 'whatsapp', 'email', 'bank_name', 'bank_account_holder',
      'bank_account_number', 'bank_iban', 'bank_swift_code', 'total_earnings',
      'referral_code', 'referred_by', 'profile_picture_url'
    ]
  ) then
    raise exception 'network summary exposed a private member field';
  end if;

  if summary <> public.get_agent_network_summary() then
    raise exception 'network summary ordering is not deterministic';
  end if;
end;
$$;

reset role;
update public.users_profile
set account_status = 'suspended', account_lifecycle_state = 'suspended'
where id = current_setting('agent_network.first_member_id')::uuid;

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_network.owner_id'), true);
do $$
declare
  summary jsonb := public.get_agent_network_summary();
begin
  if (summary->'metrics'->>'total_referrals')::integer <> 15
     or summary->'members' @> jsonb_build_array(jsonb_build_object('id', current_setting('agent_network.first_member_id')::uuid)) then
    raise exception 'network summary did not refresh live account status counts';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_network.other_id'), true);
do $$
declare
  summary jsonb := public.get_agent_network_summary();
begin
  if jsonb_array_length(summary->'members') <> 1
     or not (summary->'members' @> jsonb_build_array(jsonb_build_object('id', current_setting('agent_network.other_member_id')::uuid)))
     or summary->'members' @> jsonb_build_array(jsonb_build_object('id', current_setting('agent_network.first_member_id')::uuid)) then
    raise exception 'network summary crossed owner boundaries';
  end if;
end;
$$;

reset role;
set local role anon;
select set_config('request.jwt.claim.role', 'anon', true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.get_agent_network_summary();
  exception when insufficient_privilege then
    rejected := true;
  end;
  if not rejected then
    raise exception 'anonymous caller can execute the network summary RPC';
  end if;
end;
$$;

rollback;
