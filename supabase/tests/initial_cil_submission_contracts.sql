begin;

select set_config('initial_cil.owner_id', '97000000-0000-0000-0000-000000000101', true);
select set_config('initial_cil.other_id', '97000000-0000-0000-0000-000000000102', true);
select set_config('initial_cil.developer_id', '97000000-0000-0000-0000-000000000111', true);
select set_config('initial_cil.project_id', '97000000-0000-0000-0000-000000000121', true);
select set_config('initial_cil.draft_project_id', '97000000-0000-0000-0000-000000000122', true);
select set_config('initial_cil.phase_id', '97000000-0000-0000-0000-000000000131', true);
select set_config('initial_cil.unit_type_id', '97000000-0000-0000-0000-000000000141', true);
select set_config('initial_cil.request_id', '97000000-0000-0000-0000-000000000151', true);
select set_config('initial_cil.admin_id', '97000000-0000-0000-0000-000000000103', true);

insert into auth.users(id)
values
  (current_setting('initial_cil.owner_id')::uuid),
  (current_setting('initial_cil.other_id')::uuid),
  (current_setting('initial_cil.admin_id')::uuid);

insert into public.admins(id, role, roles, is_active)
values (
  current_setting('initial_cil.admin_id')::uuid,
  'super_admin',
  array['super_admin'::public.admin_role],
  true
);

insert into public.users_profile(
  id, first_name_en, last_name_en, first_name_ar, last_name_ar, phone,
  referral_code, account_status, account_lifecycle_state, verification_status
)
values
  (
    current_setting('initial_cil.owner_id')::uuid,
    'Initial', 'CIL', 'Initial', 'CIL', '+20109700101', 'ICIL970101',
    'active', 'active', 'verified'
  ),
  (
    current_setting('initial_cil.other_id')::uuid,
    'Other', 'Agent', 'Other', 'Agent', '+20109700102', 'ICIL970102',
    'active', 'active', 'verified'
  );

insert into public.developers(
  id, name, is_active, lifecycle_state, published_at, is_demo
)
values (
  current_setting('initial_cil.developer_id')::uuid,
  'Initial CIL Developer', true, 'published', now(), false
);

insert into public.developer_projects(
  id, developer_id, name, description, hero_media, location,
  approval_status, lifecycle_state, published_at, publication_status, is_demo
)
values
  (
    current_setting('initial_cil.project_id')::uuid,
    current_setting('initial_cil.developer_id')::uuid,
    'Initial CIL Project',
    'A complete project fixture for the initial CIL contract.',
    '{"heroImageUrl":"https://example.invalid/initial-cil-hero.png"}'::jsonb,
    'Initial CIL City',
    'pending', 'draft', null, 'draft', false
  ),
  (
    current_setting('initial_cil.draft_project_id')::uuid,
    current_setting('initial_cil.developer_id')::uuid,
    'Unpublished CIL Project',
    'An unpublished project fixture.',
    '{"heroImageUrl":"https://example.invalid/unpublished-cil-hero.png"}'::jsonb,
    'Unpublished CIL City',
    'pending', 'draft', null, 'draft', false
  );

insert into public.developer_project_phases(
  id, project_id, name, phase_order, is_default,
  lifecycle_state, approval_status, published_at, archived_at
)
values (
  current_setting('initial_cil.phase_id')::uuid,
  current_setting('initial_cil.project_id')::uuid,
  'Initial Phase', 90, false, 'draft', 'pending', null, null
);

insert into public.project_unit_types(
  id, project_id, phase_id, label, min_price
)
values (
  current_setting('initial_cil.unit_type_id')::uuid,
  current_setting('initial_cil.project_id')::uuid,
  current_setting('initial_cil.phase_id')::uuid,
  'Apartment', 100000
);

-- Inventory writes leave the project in review. Use the real service review
-- boundary to approve it; its publication triggers then publish the active
-- phase that owns the seeded unit type.
set local role service_role;
select set_config('request.jwt.claim.role', 'service_role', true);
select public.review_developer_project(
  current_setting('initial_cil.project_id')::uuid,
  current_setting('initial_cil.admin_id')::uuid,
  'approved',
  null
);
reset role;

do $$
begin
  if not exists (
    select 1
    from public.developer_projects project
    where project.id = current_setting('initial_cil.project_id')::uuid
      and project.approval_status = 'approved'
      and project.lifecycle_state = 'published'
      and project.published_at is not null
      and project.publication_status = 'published'
  ) or not exists (
    select 1
    from public.developer_project_phases phase
    where phase.id = current_setting('initial_cil.phase_id')::uuid
      and phase.approval_status = 'approved'
      and phase.lifecycle_state = 'published'
      and phase.published_at is not null
      and phase.publication_status = 'published'
      and phase.archived_at is null
  ) then
    raise exception 'Review approval did not publish the CIL project and active phase';
  end if;
end;
$$;

do $$
declare
  function_result text;
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'deal_stage_entries'
      and column_name = 'project_id' and is_nullable = 'YES'
  ) then
    raise exception 'deal_stage_entries.project_id must be a nullable compatibility column';
  end if;

  if not exists (
    select 1
    from pg_constraint constraint_row
    where constraint_row.conrelid = 'public.deal_stage_entries'::regclass
      and constraint_row.conname = 'deal_stage_entries_project_id_fkey'
      and constraint_row.confrelid = 'public.developer_projects'::regclass
      and constraint_row.contype = 'f'
      and constraint_row.confdeltype = 'n'
  ) then
    raise exception 'project_id FK must preserve deal rows when projects are deleted';
  end if;

  if not exists (
    select 1 from pg_indexes
    where schemaname = 'public' and tablename = 'deal_stage_entries'
      and indexname = 'deal_stage_entries_project_stage_idx'
  ) then
    raise exception 'project/stage index is missing';
  end if;

  if not exists (
    select 1 from storage.buckets
    where id = 'cil-initial-docs' and public = false
      and file_size_limit = 5242880
      and allowed_mime_types = array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']::text[]
  ) then
    raise exception 'initial CIL document bucket must be private and bounded';
  end if;

  if (select count(*) from pg_policies where schemaname = 'storage' and tablename = 'objects'
      and policyname like 'initial_cil_docs_owner_%') <> 4 then
    raise exception 'initial CIL document ownership policies are incomplete';
  end if;

  if has_function_privilege('anon', 'public.submit_initial_cil(uuid,uuid,numeric,text,text,text,text,text[])', 'EXECUTE')
     or not has_function_privilege('authenticated', 'public.submit_initial_cil(uuid,uuid,numeric,text,text,text,text,text[])', 'EXECUTE') then
    raise exception 'initial CIL RPC grant boundary is incorrect';
  end if;
  if not has_function_privilege('authenticated', 'public.current_account_not_suspended()', 'EXECUTE') then
    raise exception 'initial CIL RPC requires the active-account guard';
  end if;
  if has_table_privilege('authenticated', 'public.mobile_initial_cil_submission_receipts', 'SELECT')
     or has_table_privilege('authenticated', 'public.mobile_initial_cil_submission_receipts', 'INSERT') then
    raise exception 'clients can access idempotency receipts';
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.mobile_initial_cil_submission_receipts'::regclass
      and conname = 'mobile_initial_cil_submission_receipts_submission_id_fkey'
      and contype = 'f' and condeferrable and condeferred
  ) then
    raise exception 'receipt FK must defer until the entry write completes';
  end if;

  select pg_get_function_result(
    'public.submit_initial_cil(uuid,uuid,numeric,text,text,text,text,text[])'::regprocedure
  ) into function_result;
  if function_result ~* '(payload|attachment|client_phone|client_name)' then
    raise exception 'initial CIL RPC exposes PII or document fields in its result';
  end if;

end;
$$;

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('initial_cil.owner_id'), true);
do $$
declare
  first_id uuid;
  retry_id uuid;
  changed_rejected boolean := false;
  unpublished_rejected boolean := false;
  public_path_rejected boolean := false;
begin
  select id into first_id from public.submit_initial_cil(
    current_setting('initial_cil.request_id')::uuid,
    current_setting('initial_cil.project_id')::uuid,
    2500000.00,
    'A-101',
    'Private Client',
    '+201011122233',
    'Initial CIL notes'
  );
  if first_id is null then
    raise exception 'initial CIL RPC did not return a safe submission id';
  end if;

  if (select count(*) from public.deal_stage_entries
      where id = first_id and agent_id = current_setting('initial_cil.owner_id')::uuid
        and project_id = current_setting('initial_cil.project_id')::uuid
        and stage = 'CIL'::public.deal_stage_type
        and status = 'Submitted'
        and property_name = 'Initial CIL Project'
        and developer_name = 'Initial CIL Developer'
        and source_entry_id is null
        and payment_method = 'bank_transfer'
        and fast_payment_acknowledged = false
        and sales_claim_document is null
        and attachments = '{}'::text[]
        and payload->>'clientName' = 'Private Client'
        and payload->>'clientPhone' = '+201011122233'
        and payload->>'unitCode' = 'A-101'
        and (payload->>'saleAmount')::numeric = 2500000) <> 1 then
    raise exception 'initial CIL RPC did not set server-owned row fields';
  end if;

  select id into retry_id from public.submit_initial_cil(
    current_setting('initial_cil.request_id')::uuid,
    current_setting('initial_cil.project_id')::uuid,
    2500000,
    '  A-101  ',
    ' Private Client ',
    '+201011122233',
    ' Initial CIL notes '
  );
  if retry_id <> first_id then
    raise exception 'idempotent retry did not return the original row';
  end if;
  if (select count(*) from public.deal_stage_entries
      where agent_id = current_setting('initial_cil.owner_id')::uuid
        and project_id = current_setting('initial_cil.project_id')::uuid
        and stage = 'CIL'::public.deal_stage_type) <> 1 then
    raise exception 'idempotent retry duplicated initial CIL';
  end if;

  begin
    perform public.submit_initial_cil(
      current_setting('initial_cil.request_id')::uuid,
      current_setting('initial_cil.project_id')::uuid,
      2600000,
      'A-101',
      'Private Client',
      '+201011122233',
      'Initial CIL notes'
    );
  exception when raise_exception then
    if sqlerrm = 'Submission request already used with different details' then
      changed_rejected := true;
    else
      raise;
    end if;
  end;
  if not changed_rejected then
    raise exception 'changed request payload was accepted';
  end if;

  begin
    perform public.submit_initial_cil(
      gen_random_uuid(),
      current_setting('initial_cil.draft_project_id')::uuid,
      2500000,
      'A-101',
      'Private Client',
      '+201011122233'
    );
  exception when raise_exception then
    if sqlerrm = 'Published project unavailable' then
      unpublished_rejected := true;
    else
      raise;
    end if;
  end;
  if not unpublished_rejected then
    raise exception 'unpublished project was accepted';
  end if;

  begin
    perform public.submit_initial_cil(
      gen_random_uuid(),
      current_setting('initial_cil.project_id')::uuid,
      2500000,
      'A-101',
      'Private Client',
      '+201011122233',
      null,
      array['https://example.invalid/public.pdf']
    );
  exception when raise_exception then
    if sqlerrm = 'Private document path is unavailable' then
      public_path_rejected := true;
    else
      raise;
    end if;
  end;
  if not public_path_rejected then
    raise exception 'public document URL was accepted';
  end if;
end;
$$;
reset role;

-- Idempotent retries are checked before mutable publication state. A project
-- can leave mobile visibility after the first submit without breaking the
-- client's retry reconciliation.
update public.developer_projects
set approval_status = 'pending', lifecycle_state = 'draft',
    published_at = null, publication_status = 'draft'
where id = current_setting('initial_cil.project_id')::uuid;
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('initial_cil.owner_id'), true);
do $$
declare
  retry_id uuid;
begin
  select id into retry_id from public.submit_initial_cil(
    current_setting('initial_cil.request_id')::uuid,
    current_setting('initial_cil.project_id')::uuid,
    2500000,
    'A-101',
    'Private Client',
    '+201011122233',
    'Initial CIL notes'
  );
  if retry_id is null then
    raise exception 'retry after project publication change returned no row';
  end if;
end;
$$;
reset role;
update public.developer_projects
set approval_status = 'approved', lifecycle_state = 'published',
    published_at = now(), publication_status = 'published'
where id = current_setting('initial_cil.project_id')::uuid;

-- Receipt reconciliation must not bypass the active-account boundary. The
-- same request is still a valid idempotent retry, but suspension wins before
-- any receipt row can be returned.
update public.users_profile
set account_status = 'suspended', account_lifecycle_state = 'suspended'
where id = current_setting('initial_cil.owner_id')::uuid;
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('initial_cil.owner_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.submit_initial_cil(
      current_setting('initial_cil.request_id')::uuid,
      current_setting('initial_cil.project_id')::uuid,
      2500000,
      'A-101',
      'Private Client',
      '+201011122233',
      'Initial CIL notes'
    );
  exception when others then
    if sqlerrm = 'Active authenticated account required' then
      rejected := true;
    else
      raise;
    end if;
  end;
  if not rejected then
    raise exception 'suspended retry bypassed active-account guard';
  end if;
end;
$$;
reset role;
update public.users_profile
set account_status = 'active', account_lifecycle_state = 'active'
where id = current_setting('initial_cil.owner_id')::uuid;

-- The RPC never trusts a caller-supplied agent field: its row and receipt are
-- both bound to auth.uid(). A second authenticated actor cannot reuse the key.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('initial_cil.owner_id'), true);
do $$
declare
  result_id uuid;
begin
  select id into result_id from public.submit_initial_cil(
    '97000000-0000-0000-0000-000000000152'::uuid,
    current_setting('initial_cil.project_id')::uuid,
    2500000,
    'A-102',
    'Spoof Test',
    '+201011122234'
  );
  if (select agent_id from public.deal_stage_entries where id = result_id)
      <> current_setting('initial_cil.owner_id')::uuid then
    raise exception 'RPC trusted a spoofed agent identity';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('initial_cil.other_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.submit_initial_cil(
      '97000000-0000-0000-0000-000000000152'::uuid,
      current_setting('initial_cil.project_id')::uuid,
      2500000,
      'A-102',
      'Spoof Test',
      '+201011122234'
    );
  exception when raise_exception then
    if sqlerrm = 'Submission request already used with different details' then
      rejected := true;
    else
      raise;
    end if;
  end;
  if not rejected then
    raise exception 'other actor reused an owner request UUID';
  end if;
end;
$$;

reset role;

-- Existing direct legacy inserts still work when project_id is omitted.
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('initial_cil.owner_id'), true);
insert into public.deal_stage_entries(
  id, agent_id, stage, property_name, developer_name, status, payload
)
values (
  '97000000-0000-0000-0000-000000000161'::uuid,
  current_setting('initial_cil.owner_id')::uuid,
  'CIL', 'Legacy direct row', 'Legacy developer', 'Submitted', '{}'::jsonb
);
reset role;

do $$
begin
  if not exists (
    select 1 from public.deal_stage_entries
    where id = '97000000-0000-0000-0000-000000000161'
      and project_id is null
  ) then
    raise exception 'legacy direct insert no longer permits a null project_id';
  end if;
end;
$$;

-- Inject a failure after the new entry write and prove both the entry and its
-- idempotency receipt roll back together.
create function public.initial_cil_test_failure() returns trigger
language plpgsql as $$
begin
  if new.payload->>'unitCode' = 'ROLLBACK' then
    raise exception 'injected initial CIL failure';
  end if;
  return new;
end;
$$;
create trigger initial_cil_test_failure
before insert on public.deal_stage_entries
for each row execute function public.initial_cil_test_failure();

set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', current_setting('initial_cil.owner_id'), true);
do $$
declare
  rejected boolean := false;
begin
  begin
    perform public.submit_initial_cil(
      '97000000-0000-0000-0000-000000000171'::uuid,
      current_setting('initial_cil.project_id')::uuid,
      2500000,
      'ROLLBACK',
      'Rollback CIL',
      '+201011122235'
    );
  exception when raise_exception then
    if sqlerrm = 'injected initial CIL failure' then
      rejected := true;
    else
      raise;
    end if;
  end;
  if not rejected then
    raise exception 'failure injection did not run';
  end if;
end;
$$;
reset role;

do $$
begin
  if exists (
    select 1 from public.mobile_initial_cil_submission_receipts
    where request_id = '97000000-0000-0000-0000-000000000171'
  ) or exists (
    select 1 from public.deal_stage_entries
    where payload->>'unitCode' = 'ROLLBACK'
  ) then
    raise exception 'failed initial CIL left partial state';
  end if;
end;
$$;

rollback;
