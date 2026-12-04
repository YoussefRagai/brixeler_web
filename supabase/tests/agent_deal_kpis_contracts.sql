-- Rollback-only contract for the owner-bound mobile Insights KPI RPC and the
-- compatibility hardening of the legacy agent_deal_kpis view.
begin;

select set_config('agent_kpis.owner_id', 'a7200000-0000-4000-8000-000000000001', true);
select set_config('agent_kpis.other_id', 'a7200000-0000-4000-8000-000000000002', true);
select set_config('agent_kpis.suspended_id', 'a7200000-0000-4000-8000-000000000003', true);
select set_config('agent_kpis.admin_id', 'a7200000-0000-4000-8000-000000000004', true);

insert into auth.users(id)
select value::uuid
from unnest(array[
  current_setting('agent_kpis.owner_id'),
  current_setting('agent_kpis.other_id'),
  current_setting('agent_kpis.suspended_id'),
  current_setting('agent_kpis.admin_id')
]) as seeded(value);

insert into public.users_profile(
  id,
  first_name_en,
  last_name_en,
  first_name_ar,
  last_name_ar,
  display_name,
  phone,
  referral_code,
  verification_status,
  account_status,
  account_lifecycle_state
)
values
  (
    current_setting('agent_kpis.owner_id')::uuid,
    'KPI', 'Owner', 'KPI', 'Owner', 'KPI Owner',
    '+20109720001', 'KPI-OWNER-001', 'verified', 'active', 'active'
  ),
  (
    current_setting('agent_kpis.other_id')::uuid,
    'KPI', 'Other', 'KPI', 'Other', 'KPI Other',
    '+20109720002', 'KPI-OTHER-002', 'verified', 'active', 'active'
  ),
  (
    current_setting('agent_kpis.suspended_id')::uuid,
    'KPI', 'Suspended', 'KPI', 'Suspended', 'KPI Suspended',
    '+20109720003', 'KPI-SUSPENDED-003', 'verified', 'suspended', 'suspended'
  ),
  (
    current_setting('agent_kpis.admin_id')::uuid,
    'KPI', 'Admin', 'KPI', 'Admin', 'KPI Admin',
    '+20109720004', 'KPI-ADMIN-004', 'verified', 'active', 'active'
  );

insert into public.admins(id, is_active)
values (current_setting('agent_kpis.admin_id')::uuid, true);

insert into public.deals(
  id,
  deal_reference,
  agent_id,
  property_name,
  developer_name,
  client_name,
  sale_amount,
  unit_code,
  deal_sheet_photos,
  commission_rate,
  base_rate,
  estimated_commission,
  status,
  submitted_at,
  approved_at,
  paid_at
)
values
  (
    'a7200000-0000-4000-8000-000000000101',
    'KPI-OWNER-RECENT',
    current_setting('agent_kpis.owner_id')::uuid,
    'Owner property', 'Owner developer', 'Owner client',
    100000, 'OWNER-1', '{}'::text[], 2.5, 2.5, 2500,
    'paid', now() - interval '5 days', now() - interval '3 days', now() - interval '2 days'
  ),
  (
    'a7200000-0000-4000-8000-000000000102',
    'KPI-OWNER-OLD',
    current_setting('agent_kpis.owner_id')::uuid,
    'Owner old property', 'Owner developer', 'Owner old client',
    100000, 'OWNER-2', '{}'::text[], 2.5, 2.5, 2500,
    'approved', now() - interval '40 days', now() - interval '38 days', null
  ),
  (
    'a7200000-0000-4000-8000-000000000201',
    'KPI-OTHER-RECENT',
    current_setting('agent_kpis.other_id')::uuid,
    'Other property', 'Other developer', 'Other client',
    100000, 'OTHER-1', '{}'::text[], 2.5, 2.5, 2500,
    'paid', now() - interval '4 days', now() - interval '1 day', now() - interval '12 hours'
  );

do $$
declare
  signature constant text := 'public.get_agent_deal_kpis()';
  function_result text;
  function_definition text;
begin
  if not has_function_privilege('authenticated', signature, 'EXECUTE') then
    raise exception 'authenticated is missing get_agent_deal_kpis EXECUTE';
  end if;
  if has_function_privilege('anon', signature, 'EXECUTE')
     or has_function_privilege('service_role', signature, 'EXECUTE') then
    raise exception 'get_agent_deal_kpis is executable outside authenticated';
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
    raise exception 'PUBLIC can execute get_agent_deal_kpis';
  end if;

  select pg_get_function_result(signature::regprocedure), pg_get_functiondef(signature::regprocedure)
  into function_result, function_definition;
  if function_result <> 'TABLE(deals_last_30d bigint, deals_paid_30d bigint, avg_review_hours numeric)' then
    raise exception 'get_agent_deal_kpis projection changed: %', function_result;
  end if;
  if function_definition not like '%auth.uid()%' then
    raise exception 'get_agent_deal_kpis must derive its owner from auth.uid()';
  end if;
  if function_definition !~* 'security definer'
     or lower(function_definition) not like '%search_path%pg_catalog%public%extensions%pg_temp%' then
    raise exception 'get_agent_deal_kpis must be SECURITY DEFINER with a fixed search_path';
  end if;
  if function_definition like '%p_agent%'
     or function_definition like '%p_user%'
     or function_definition like '%agent_id uuid%' then
    raise exception 'get_agent_deal_kpis must not accept a caller-supplied owner id';
  end if;
end;
$$;

do $$
declare
  security_invoker_setting text;
begin
  select coalesce(view_row.reloptions[array_position(view_row.reloptions, 'security_invoker=true')], '')
  into security_invoker_setting
  from pg_class view_row
  where view_row.oid = 'public.agent_deal_kpis'::regclass;

  if security_invoker_setting <> 'security_invoker=true' then
    raise exception 'agent_deal_kpis must use security_invoker=true when supported';
  end if;

  if not has_table_privilege('authenticated', 'public.deals', 'SELECT') then
    raise exception 'authenticated lost public.deals SELECT required by the legacy KPI view';
  end if;

  if has_table_privilege('anon', 'public.agent_deal_kpis', 'SELECT') then
    raise exception 'anonymous SELECT remains on agent_deal_kpis';
  end if;
  if not has_table_privilege('authenticated', 'public.agent_deal_kpis', 'SELECT') then
    raise exception 'legacy authenticated SELECT was revoked before app retirement';
  end if;
  if exists (
    select 1
    from pg_class view_row
    cross join lateral aclexplode(
      coalesce(view_row.relacl, acldefault('r', view_row.relowner))
    ) acl
    where view_row.oid = 'public.agent_deal_kpis'::regclass
      and acl.grantee = 0
      and acl.privilege_type = 'SELECT'
  ) then
    raise exception 'PUBLIC SELECT remains on agent_deal_kpis';
  end if;
end;
$$;

-- The legacy mobile client still reads this view. After that caller is
-- retired, a follow-up migration must revoke authenticated SELECT (and may
-- drop the view once authorized dashboard reporting has moved to its deals
-- paths). This current contract intentionally proves the deferred state.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('agent_kpis.owner_id'), true);

do $$
declare
  kpis record;
  direct_rows integer;
begin
  select * into kpis from public.get_agent_deal_kpis();
  if kpis.deals_last_30d <> 1
     or kpis.deals_paid_30d <> 1
     or kpis.avg_review_hours <> 48 then
    raise exception 'owner KPI values are incorrect: %', row_to_json(kpis);
  end if;

  select count(*) into direct_rows from public.agent_deal_kpis;
  if direct_rows <> 1 then
    raise exception 'security_invoker view did not preserve owner-only direct reads';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_kpis.other_id'), true);
do $$
declare
  kpis record;
begin
  select * into kpis from public.get_agent_deal_kpis();
  if kpis.deals_last_30d <> 1
     or kpis.deals_paid_30d <> 1
     or kpis.avg_review_hours <> 72 then
    raise exception 'other-owner KPI values are incorrect: %', row_to_json(kpis);
  end if;
  if exists (
    select 1 from public.agent_deal_kpis
    where agent_id = current_setting('agent_kpis.owner_id')::uuid
  ) then
    raise exception 'security_invoker view crossed owner boundaries';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('agent_kpis.suspended_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.get_agent_deal_kpis();
  exception when insufficient_privilege then
    if sqlerrm <> 'Active authenticated agent required' then raise; end if;
    rejected := true;
  end;
  if not rejected then
    raise exception 'suspended owner received KPI data';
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
    perform public.get_agent_deal_kpis();
  exception when insufficient_privilege then
    rejected := true;
  end;
  if not rejected then
    raise exception 'anonymous caller executed get_agent_deal_kpis';
  end if;
end;
$$;

rollback;
