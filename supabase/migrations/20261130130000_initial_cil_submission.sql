begin;

-- The existing mobile/table insert contract remains intentionally unchanged.
-- This nullable project link lets legacy rows continue to be read and written,
-- while the new initial-CIL RPC requires a current published project.
alter table public.deal_stage_entries
  add column if not exists project_id uuid;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.deal_stage_entries'::regclass
      and conname = 'deal_stage_entries_project_id_fkey'
  ) then
    alter table public.deal_stage_entries
      add constraint deal_stage_entries_project_id_fkey
      foreign key (project_id)
      references public.developer_projects(id)
      on delete set null;
  end if;
end;
$$;

create index if not exists deal_stage_entries_project_stage_idx
  on public.deal_stage_entries(project_id, stage, created_at desc)
  where project_id is not null;

-- A request UUID is an idempotency key, not a client-controlled deal id. The
-- receipt stores only a SHA-256 fingerprint so retries can detect changed
-- arguments without duplicating or retaining client PII in the receipt.
create table if not exists public.mobile_initial_cil_submission_receipts (
  request_id uuid primary key,
  agent_id uuid not null references auth.users(id) on delete cascade,
  submission_id uuid not null unique references public.deal_stage_entries(id) on delete cascade
    deferrable initially deferred,
  request_fingerprint text not null check (request_fingerprint ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now()
);

alter table public.mobile_initial_cil_submission_receipts enable row level security;
revoke all on public.mobile_initial_cil_submission_receipts from public, anon, authenticated;

-- Existing cil-docs/deal-docs/etc. buckets are public in some environments
-- and remain untouched for legacy clients. New initial-CIL documents, when
-- supplied, must use this separate private bucket and an owner-first path.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values (
  'cil-initial-docs',
  'cil-initial-docs',
  false,
  5242880,
  array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']::text[]
)
on conflict (id) do update
  set name = excluded.name,
      public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists initial_cil_docs_owner_insert on storage.objects;
create policy initial_cil_docs_owner_insert
on storage.objects
for insert to authenticated
with check (
  bucket_id = 'cil-initial-docs'
  and owner = (select auth.uid())
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists initial_cil_docs_owner_select on storage.objects;
create policy initial_cil_docs_owner_select
on storage.objects
for select to authenticated
using (
  bucket_id = 'cil-initial-docs'
  and owner = (select auth.uid())
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists initial_cil_docs_owner_update on storage.objects;
create policy initial_cil_docs_owner_update
on storage.objects
for update to authenticated
using (
  bucket_id = 'cil-initial-docs'
  and owner = (select auth.uid())
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'cil-initial-docs'
  and owner = (select auth.uid())
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists initial_cil_docs_owner_delete on storage.objects;
create policy initial_cil_docs_owner_delete
on storage.objects
for delete to authenticated
using (
  bucket_id = 'cil-initial-docs'
  and owner = (select auth.uid())
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

create or replace function public.submit_initial_cil(
  p_request_id uuid,
  p_project_id uuid,
  p_amount numeric,
  p_unit_code text,
  p_client_name text,
  p_client_phone text,
  p_notes text default null,
  p_document_paths text[] default '{}'::text[]
)
returns table (
  id uuid,
  project_id uuid,
  stage public.deal_stage_type,
  status text,
  created_at timestamptz,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  actor uuid := auth.uid();
  project_name text;
  developer_name text;
  profile_ok boolean;
  unit_code text := btrim(coalesce(p_unit_code, ''));
  client_name text := btrim(coalesce(p_client_name, ''));
  client_phone text := btrim(coalesce(p_client_phone, ''));
  notes text := nullif(btrim(coalesce(p_notes, '')), '');
  amount numeric(18,2);
  document_paths text[] := '{}'::text[];
  canonical_args jsonb;
  request_fingerprint text;
  submission_id uuid := gen_random_uuid();
  existing_agent_id uuid;
  existing_submission_id uuid;
  existing_fingerprint text;
  document_path text;
begin
  if coalesce(auth.role(), '') <> 'authenticated' or actor is null then
    raise exception 'Authenticated agent required' using errcode = '42501';
  end if;

  if not public.current_account_not_suspended() then
    raise exception 'Active authenticated account required' using errcode = '42501';
  end if;

  select exists (
    select 1
    from public.users_profile profile
    where profile.id = actor
      and profile.account_status = 'active'
      and profile.account_lifecycle_state = 'active'
      and profile.verification_status = 'verified'
  )
  into profile_ok;
  if not profile_ok then
    raise exception 'Active verified agent required' using errcode = '42501';
  end if;

  if p_request_id is null or p_project_id is null then
    raise exception 'Request and project are required';
  end if;

  if p_amount is null or p_amount <> round(p_amount, 2)
     or p_amount < 100000 or p_amount > 1000000000000 then
    raise exception 'Amount must be between 100000 and 1000000000000 with at most two decimals';
  end if;
  amount := round(p_amount, 2);

  if unit_code = '' or char_length(unit_code) > 100 or unit_code ~ '[[:cntrl:]]' then
    raise exception 'A valid unit code is required';
  end if;
  if client_name = '' or char_length(client_name) > 160 or client_name ~ '[[:cntrl:]]' then
    raise exception 'A valid client name is required';
  end if;
  if client_phone = '' or client_phone !~ '^\+?[0-9]{8,15}$' then
    raise exception 'A valid client phone is required';
  end if;
  if notes is not null and (char_length(notes) > 2000 or notes ~ '[[:cntrl:]]') then
    raise exception 'Notes are too long or invalid';
  end if;

  if coalesce(cardinality(p_document_paths), 0) > 5 then
    raise exception 'At most five private documents may be attached';
  end if;

  select coalesce(array_agg(distinct btrim(raw_path) order by btrim(raw_path)), '{}'::text[])
  into document_paths
  from unnest(coalesce(p_document_paths, '{}'::text[])) raw_path;

  canonical_args := jsonb_build_object(
    'project_id', p_project_id,
    'amount', amount,
    'unit_code', unit_code,
    'client_name', client_name,
    'client_phone', client_phone,
    'notes', notes,
    'document_paths', document_paths
  );
  request_fingerprint := encode(extensions.digest(canonical_args::text, 'sha256'), 'hex');

  -- Check the receipt before mutable project/inventory and object checks. An
  -- active verified agent retry must return its original safe row even if
  -- publication later changes or an attached object has since been removed.
  select receipt.agent_id, receipt.submission_id, receipt.request_fingerprint
  into existing_agent_id, existing_submission_id, existing_fingerprint
  from public.mobile_initial_cil_submission_receipts receipt
  where receipt.request_id = p_request_id
  for update;
  if found then
    if existing_agent_id is distinct from actor
       or existing_fingerprint is distinct from request_fingerprint then
      raise exception 'Submission request already used with different details';
    end if;
    submission_id := existing_submission_id;
    return query
    select entry.id, entry.project_id, entry.stage, entry.status,
           entry.created_at, entry.updated_at
    from public.deal_stage_entries entry
    where entry.id = submission_id
      and entry.agent_id = actor;
    if not found then
      raise exception 'CIL submission unavailable';
    end if;
    return;
  end if;

  if exists (
    select 1
    from unnest(coalesce(p_document_paths, '{}'::text[])) raw_path
    where raw_path is null or btrim(raw_path) = ''
  ) then
    raise exception 'Document paths must not be empty';
  end if;

  foreach document_path in array document_paths loop
    if char_length(document_path) > 1024
       or document_path ~ '[[:cntrl:]]'
       or document_path ~ '[?&#]'
       or document_path ~ '(^|/)\.\.?(/|$)'
       or (storage.foldername(document_path))[1] is distinct from actor::text
       or not exists (
         select 1
         from storage.objects object_row
         where object_row.bucket_id = 'cil-initial-docs'
           and object_row.name = document_path
           and object_row.owner = actor
       ) then
      raise exception 'Private document path is unavailable';
    end if;
  end loop;

  select project.name, developer.name
  into project_name, developer_name
  from public.developer_projects project
  join public.developers developer on developer.id = project.developer_id
  where project.id = p_project_id
    and project.approval_status = 'approved'
    and project.lifecycle_state = 'published'
    and project.published_at is not null
    and project.publication_status = 'published'
    and not coalesce(project.is_demo, false)
    and developer.is_active
    and developer.lifecycle_state = 'published'
    and developer.published_at is not null
    and not coalesce(developer.is_demo, false);
  if not found then
    raise exception 'Published project unavailable';
  end if;

  -- A CIL may use a human-readable unit code rather than a property UUID,
  -- but its project must expose at least one current published inventory type.
  if not exists (
    select 1
    from public.project_unit_types unit_type
    left join public.developer_project_phases phase on phase.id = unit_type.phase_id
    where unit_type.project_id = p_project_id
      and unit_type.archived_at is null
      and (
        unit_type.phase_id is null
        or (
          phase.archived_at is null
          and phase.approval_status = 'approved'
          and phase.lifecycle_state = 'published'
          and phase.published_at is not null
        )
      )
  ) then
    raise exception 'Project has no published inventory';
  end if;

  insert into public.mobile_initial_cil_submission_receipts as receipt(
    request_id, agent_id, submission_id, request_fingerprint
  ) values (
    p_request_id, actor, submission_id, request_fingerprint
  )
  on conflict (request_id) do nothing
  returning receipt.submission_id
    into existing_submission_id;

  if not found then
    select receipt.agent_id, receipt.submission_id, receipt.request_fingerprint
    into existing_agent_id, existing_submission_id, existing_fingerprint
    from public.mobile_initial_cil_submission_receipts receipt
    where receipt.request_id = p_request_id
    for update;

    if existing_agent_id is distinct from actor
       or existing_fingerprint is distinct from request_fingerprint then
      raise exception 'Submission request already used with different details';
    end if;
    submission_id := existing_submission_id;
  else
    submission_id := existing_submission_id;
    insert into public.deal_stage_entries(
      id,
      agent_id,
      project_id,
      stage,
      property_name,
      developer_name,
      status,
      attachments,
      payload,
      source_entry_id,
      payment_method,
      fast_payment_acknowledged,
      sales_claim_document
    ) values (
      submission_id,
      actor,
      p_project_id,
      'CIL'::public.deal_stage_type,
      project_name,
      developer_name,
      'Submitted',
      document_paths,
      jsonb_build_object(
        'projectId', p_project_id,
        'saleAmount', amount,
        'unitCode', unit_code,
        'clientName', client_name,
        'clientPhone', client_phone,
        'notes', notes
      ),
      null,
      'bank_transfer',
      false,
      null
    );
  end if;

  return query
  select entry.id, entry.project_id, entry.stage, entry.status,
         entry.created_at, entry.updated_at
  from public.deal_stage_entries entry
  where entry.id = submission_id
    and entry.agent_id = actor;
  if not found then
    raise exception 'CIL submission unavailable';
  end if;
end;
$$;

revoke all on function public.submit_initial_cil(uuid, uuid, numeric, text, text, text, text, text[]) from public, anon, authenticated;
grant execute on function public.submit_initial_cil(uuid, uuid, numeric, text, text, text, text, text[]) to authenticated;

commit;
