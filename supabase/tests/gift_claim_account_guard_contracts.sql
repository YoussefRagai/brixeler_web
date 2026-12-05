-- Rollback-only contract for the authenticated Growth gift-claim boundary.
begin;

select set_config('gift_claim_guard.owner_id', '97000000-0000-0000-0000-000000000201', true);
select set_config('gift_claim_guard.other_id', '97000000-0000-0000-0000-000000000202', true);
select set_config('gift_claim_guard.suspended_id', '97000000-0000-0000-0000-000000000203', true);
select set_config('gift_claim_guard.gift_id', '97000000-0000-0000-0000-000000000211', true);

insert into auth.users(id)
values
  (current_setting('gift_claim_guard.owner_id')::uuid),
  (current_setting('gift_claim_guard.other_id')::uuid),
  (current_setting('gift_claim_guard.suspended_id')::uuid);

insert into public.users_profile(
  id, first_name_en, last_name_en, first_name_ar, last_name_ar, phone,
  referral_code, account_status, account_lifecycle_state, verification_status
)
values
  (
    current_setting('gift_claim_guard.owner_id')::uuid,
    'Gift', 'Owner', 'Gift', 'Owner', '+20109700201', 'GIFT970201',
    'active', 'active', 'verified'
  ),
  (
    current_setting('gift_claim_guard.other_id')::uuid,
    'Gift', 'Other', 'Gift', 'Other', '+20109700202', 'GIFT970202',
    'active', 'active', 'verified'
  ),
  (
    current_setting('gift_claim_guard.suspended_id')::uuid,
    'Gift', 'Suspended', 'Gift', 'Suspended', '+20109700203', 'GIFT970203',
    'suspended', 'suspended', 'verified'
  );

insert into public.gifts(
  id, title, is_active, lifecycle_state, approval_status, requires_approval
)
values (
  current_setting('gift_claim_guard.gift_id')::uuid,
  'Gift claim guard contract', true, 'active', 'approved', false
);

insert into public.gift_eligibilities(gift_id, agent_id, status)
values
  (current_setting('gift_claim_guard.gift_id')::uuid, current_setting('gift_claim_guard.owner_id')::uuid, 'eligible'),
  (current_setting('gift_claim_guard.gift_id')::uuid, current_setting('gift_claim_guard.other_id')::uuid, 'eligible'),
  (current_setting('gift_claim_guard.gift_id')::uuid, current_setting('gift_claim_guard.suspended_id')::uuid, 'eligible');

do $$
declare
  wrapper_definition text;
begin
  select pg_get_functiondef('public.create_gift_claim(uuid,uuid)'::regprocedure)
  into wrapper_definition;

  if wrapper_definition not like '%current_account_not_suspended()%' then
    raise exception 'Gift claim wrapper lost its active-account guard';
  end if;
  if wrapper_definition not like '%create_gift_claim_active_impl%' then
    raise exception 'Gift claim wrapper is not delegating to the Growth implementation';
  end if;
  if not has_function_privilege('authenticated', 'public.create_gift_claim(uuid,uuid)', 'execute')
     or not has_function_privilege('service_role', 'public.create_gift_claim(uuid,uuid)', 'execute') then
    raise exception 'Authenticated/service gift claim grants are incomplete';
  end if;
  if has_function_privilege('anon', 'public.create_gift_claim(uuid,uuid)', 'execute') then
    raise exception 'Anonymous role can execute the gift claim RPC';
  end if;
  if has_function_privilege('authenticated', 'public.create_gift_claim_active_impl(uuid,uuid)', 'execute') then
    raise exception 'Authenticated role can bypass the gift claim wrapper';
  end if;
end;
$$;

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', '', true);

do $$
begin
  begin
    perform public.create_gift_claim(
      current_setting('gift_claim_guard.gift_id')::uuid,
      current_setting('gift_claim_guard.owner_id')::uuid
    );
    raise exception 'Unauthenticated gift claim was allowed';
  exception when others then
    if sqlerrm <> 'Active account required' then
      raise;
    end if;
  end;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('gift_claim_guard.owner_id'), true);

do $$
declare
  claim_id uuid;
begin
  select public.create_gift_claim(
    current_setting('gift_claim_guard.gift_id')::uuid,
    current_setting('gift_claim_guard.owner_id')::uuid
  ) into claim_id;

  if claim_id is null then
    raise exception 'Active owner claim returned no id';
  end if;
  if not exists (
    select 1 from public.gift_claims claim
    where claim.id = claim_id
      and claim.gift_id = current_setting('gift_claim_guard.gift_id')::uuid
      and claim.agent_id = current_setting('gift_claim_guard.owner_id')::uuid
      and claim.status = 'approved'
  ) then
    raise exception 'Active owner claim did not preserve Growth claim semantics';
  end if;
  if not exists (
    select 1 from public.gift_eligibilities eligibility
    where eligibility.gift_id = current_setting('gift_claim_guard.gift_id')::uuid
      and eligibility.agent_id = current_setting('gift_claim_guard.owner_id')::uuid
      and eligibility.status = 'claimed'
  ) then
    raise exception 'Active owner eligibility was not consumed';
  end if;
end;
$$;

do $$
begin
  begin
    perform public.create_gift_claim(
      current_setting('gift_claim_guard.gift_id')::uuid,
      current_setting('gift_claim_guard.other_id')::uuid
    );
    raise exception 'Cross-account gift claim was allowed';
  exception when others then
    if sqlerrm <> 'Cannot claim a gift for another agent' then
      raise;
    end if;
  end;
end;
$$;

reset role;
update public.users_profile
set account_status = 'suspended', account_lifecycle_state = 'suspended'
where id = current_setting('gift_claim_guard.suspended_id')::uuid;

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('gift_claim_guard.suspended_id'), true);

do $$
begin
  begin
    perform public.create_gift_claim(
      current_setting('gift_claim_guard.gift_id')::uuid,
      current_setting('gift_claim_guard.suspended_id')::uuid
    );
    raise exception 'Suspended account claimed a gift';
  exception when others then
    if sqlerrm <> 'Active account required' then
      raise;
    end if;
  end;
end;
$$;

reset role;
do $$
begin
  if exists (
    select 1 from public.gift_claims claim
    where claim.gift_id = current_setting('gift_claim_guard.gift_id')::uuid
      and claim.agent_id = current_setting('gift_claim_guard.suspended_id')::uuid
  ) then
    raise exception 'Suspended account claim was persisted';
  end if;
  if not exists (
    select 1 from public.gift_eligibilities eligibility
    where eligibility.gift_id = current_setting('gift_claim_guard.gift_id')::uuid
      and eligibility.agent_id = current_setting('gift_claim_guard.suspended_id')::uuid
      and eligibility.status = 'eligible'
  ) then
    raise exception 'Suspended denial changed eligibility state';
  end if;
end;
$$;

rollback;
