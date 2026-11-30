-- Rollback-only contract for the private agent experience selections table.
begin;

select set_config('experience.owner_id', gen_random_uuid()::text, true);
select set_config('experience.other_id', gen_random_uuid()::text, true);
select set_config('experience.validation_id', gen_random_uuid()::text, true);

insert into auth.users (id)
values
  (current_setting('experience.owner_id')::uuid),
  (current_setting('experience.other_id')::uuid),
  (current_setting('experience.validation_id')::uuid);

do $$
declare
  rls_enabled boolean;
  rls_forced boolean;
begin
  select relrowsecurity, relforcerowsecurity
  into rls_enabled, rls_forced
  from pg_class
  where oid = 'public.agent_experience'::regclass;

  if not rls_enabled or not rls_forced then
    raise exception 'agent_experience must enable and force row-level security';
  end if;

  if (select count(*) from pg_policies
      where schemaname = 'public' and tablename = 'agent_experience') <> 3 then
    raise exception 'agent_experience must expose exactly three owner policies';
  end if;

  if exists (
    select 1
    from pg_policies
    where schemaname = 'public'
      and tablename = 'agent_experience'
      and roles && array['anon']::name[]
  ) then
    raise exception 'agent_experience must not expose policies to anon';
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'agent_experience'
      and policyname = 'agent_experience_owner_select'
      and cmd = 'SELECT' and roles = array['authenticated']::name[]
  ) or not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'agent_experience'
      and policyname = 'agent_experience_owner_insert'
      and cmd = 'INSERT' and roles = array['authenticated']::name[]
  ) or not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'agent_experience'
      and policyname = 'agent_experience_owner_update'
      and cmd = 'UPDATE' and roles = array['authenticated']::name[]
  ) then
    raise exception 'agent_experience owner policy contract is incomplete';
  end if;

  if not exists (
    select 1
    from pg_trigger trigger_row
    join pg_proc procedure_row on procedure_row.oid = trigger_row.tgfoid
    join pg_namespace namespace_row on namespace_row.oid = procedure_row.pronamespace
    where trigger_row.tgrelid = 'public.agent_experience'::regclass
      and trigger_row.tgisinternal = false
      and trigger_row.tgname = 'agent_experience_set_updated_at'
      and namespace_row.nspname = 'public'
      and procedure_row.proname = 'update_updated_at_column'
  ) then
    raise exception 'agent_experience must use the shared updated_at trigger';
  end if;

  if not has_table_privilege('authenticated', 'public.agent_experience', 'SELECT') then
    raise exception 'authenticated is missing agent_experience SELECT';
  end if;

  if has_table_privilege('authenticated', 'public.agent_experience', 'INSERT')
     or has_table_privilege('authenticated', 'public.agent_experience', 'UPDATE') then
    raise exception 'authenticated retains broad agent_experience INSERT/UPDATE';
  end if;

  if not has_column_privilege('authenticated', 'public.agent_experience', 'user_id', 'INSERT')
     or not has_column_privilege('authenticated', 'public.agent_experience', 'years', 'INSERT')
     or not has_column_privilege('authenticated', 'public.agent_experience', 'work_mode', 'INSERT')
     or has_column_privilege('authenticated', 'public.agent_experience', 'created_at', 'INSERT')
     or has_column_privilege('authenticated', 'public.agent_experience', 'updated_at', 'INSERT') then
    raise exception 'agent_experience INSERT column ACL is not minimal';
  end if;

  if not has_column_privilege('authenticated', 'public.agent_experience', 'years', 'UPDATE')
     or not has_column_privilege('authenticated', 'public.agent_experience', 'work_mode', 'UPDATE')
     or has_column_privilege('authenticated', 'public.agent_experience', 'user_id', 'UPDATE')
     or has_column_privilege('authenticated', 'public.agent_experience', 'created_at', 'UPDATE')
     or has_column_privilege('authenticated', 'public.agent_experience', 'updated_at', 'UPDATE') then
    raise exception 'agent_experience UPDATE column ACL is not minimal';
  end if;

  if has_any_column_privilege('anon', 'public.agent_experience', 'SELECT')
     or has_any_column_privilege('anon', 'public.agent_experience', 'INSERT')
     or has_any_column_privilege('anon', 'public.agent_experience', 'UPDATE')
     or has_table_privilege('anon', 'public.agent_experience', 'DELETE')
     or has_table_privilege('anon', 'public.agent_experience', 'TRUNCATE')
     or has_table_privilege('anon', 'public.agent_experience', 'REFERENCES')
     or has_table_privilege('anon', 'public.agent_experience', 'TRIGGER') then
    raise exception 'anon retains an agent_experience table privilege';
  end if;

  if has_table_privilege('authenticated', 'public.agent_experience', 'DELETE')
     or has_table_privilege('authenticated', 'public.agent_experience', 'TRUNCATE')
     or has_table_privilege('authenticated', 'public.agent_experience', 'REFERENCES')
     or has_table_privilege('authenticated', 'public.agent_experience', 'TRIGGER') then
    raise exception 'authenticated retains an unintended agent_experience privilege';
  end if;

  if (select count(*)
    from information_schema.columns
    where table_schema = 'public' and table_name = 'agent_experience'
      and column_name in ('user_id', 'years', 'work_mode', 'created_at', 'updated_at')) <> 5 then
    raise exception 'agent_experience must expose exactly five contract columns';
  end if;

  if not exists (
    select 1
    from information_schema.columns
    where table_schema = 'public' and table_name = 'agent_experience'
      and column_name = 'created_at'
      and data_type = 'timestamp with time zone'
      and is_nullable = 'NO'
      and column_default is not null
  ) or not exists (
    select 1
    from information_schema.columns
    where table_schema = 'public' and table_name = 'agent_experience'
      and column_name = 'updated_at'
      and data_type = 'timestamp with time zone'
      and is_nullable = 'NO'
      and column_default is not null
  ) then
    raise exception 'agent_experience timestamps must be non-null timestamptz defaults';
  end if;

  if not exists (
    select 1
    from pg_constraint constraint_row
    join pg_attribute child_column
      on child_column.attrelid = constraint_row.conrelid
     and child_column.attnum = constraint_row.conkey[1]
    join pg_attribute parent_column
      on parent_column.attrelid = constraint_row.confrelid
     and parent_column.attnum = constraint_row.confkey[1]
    where constraint_row.conrelid = 'public.agent_experience'::regclass
      and constraint_row.confrelid = 'auth.users'::regclass
      and constraint_row.contype = 'f'
      and constraint_row.confdeltype = 'c'
      and array_length(constraint_row.conkey, 1) = 1
      and child_column.attname = 'user_id'
      and parent_column.attname = 'id'
  ) then
    raise exception 'agent_experience must cascade from auth.users';
  end if;
end;
$$;

set local role authenticated;
select set_config('request.jwt.claim.sub', current_setting('experience.owner_id'), true);

insert into public.agent_experience (user_id, years, work_mode)
values (current_setting('experience.owner_id')::uuid, 'under1', 'fulltime');

do $$
declare
  visible_rows integer;
  updated_rows integer;
  before_created_at timestamptz;
  before_updated_at timestamptz;
  after_created_at timestamptz;
  after_updated_at timestamptz;
begin
  select count(*) into visible_rows from public.agent_experience;
  if visible_rows <> 1 then
    raise exception 'owner cannot read exactly one own experience row';
  end if;

  if exists (
    select 1 from public.agent_experience
    where created_at is null or updated_at is null
  ) then
    raise exception 'agent_experience timestamp defaults did not populate';
  end if;

  select created_at, updated_at
  into before_created_at, before_updated_at
  from public.agent_experience
  where user_id = current_setting('experience.owner_id')::uuid;

  begin
    update public.agent_experience
    set created_at = clock_timestamp()
    where user_id = current_setting('experience.owner_id')::uuid;
    raise exception 'owner can directly update protected created_at';
  exception when insufficient_privilege then
    null;
  end;

  begin
    update public.agent_experience
    set updated_at = clock_timestamp()
    where user_id = current_setting('experience.owner_id')::uuid;
    raise exception 'owner can directly update protected updated_at';
  exception when insufficient_privilege then
    null;
  end;

  begin
    update public.agent_experience
    set user_id = current_setting('experience.other_id')::uuid
    where user_id = current_setting('experience.owner_id')::uuid;
    raise exception 'owner can directly update protected user_id';
  exception when insufficient_privilege then
    null;
  end;

  update public.agent_experience
  set years = '1to3', work_mode = 'alongside'
  where user_id = current_setting('experience.owner_id')::uuid;
  get diagnostics updated_rows = row_count;
  if updated_rows <> 1 then
    raise exception 'owner cannot update the own experience row';
  end if;

  select created_at, updated_at
  into after_created_at, after_updated_at
  from public.agent_experience
  where user_id = current_setting('experience.owner_id')::uuid;
  if after_created_at is distinct from before_created_at
     or after_updated_at is null or after_updated_at <> transaction_timestamp()
     or after_updated_at < before_updated_at then
    raise exception 'updated_at trigger did not set the server timestamp';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('experience.validation_id'), true);
do $$
begin
  begin
    insert into public.agent_experience (user_id, years, work_mode)
    values (current_setting('experience.validation_id')::uuid, 'invalid', 'fulltime');
    raise exception 'invalid years value was accepted';
  exception when check_violation then
    null;
  end;

  begin
    insert into public.agent_experience (user_id, years, work_mode)
    values (current_setting('experience.validation_id')::uuid, '4to6', 'invalid');
    raise exception 'invalid work_mode value was accepted';
  exception when check_violation then
    null;
  end;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('experience.other_id'), true);

do $$
declare
  visible_rows integer;
  updated_rows integer;
begin
  select count(*) into visible_rows from public.agent_experience;
  if visible_rows <> 0 then
    raise exception 'authenticated user can read another owner''s experience';
  end if;

  begin
    insert into public.agent_experience (user_id, years, work_mode)
    values (current_setting('experience.validation_id')::uuid, '4to6', 'past');
    raise exception 'authenticated user inserted another owner''s experience';
  exception when insufficient_privilege then
    null;
  end;

  update public.agent_experience
  set work_mode = 'past'
  where user_id = current_setting('experience.owner_id')::uuid;
  get diagnostics updated_rows = row_count;
  if updated_rows <> 0 then
    raise exception 'authenticated user updated another owner''s experience';
  end if;
end;
$$;

select set_config('request.jwt.claim.sub', current_setting('experience.owner_id'), true);
do $$
begin
  if not exists (
    select 1
    from public.agent_experience
    where user_id = current_setting('experience.owner_id')::uuid
      and years = '1to3'
      and work_mode = 'alongside'
  ) then
    raise exception 'cross-owner update changed the owner''s experience';
  end if;
end;
$$;

reset role;
delete from auth.users where id = current_setting('experience.owner_id')::uuid;
do $$
begin
  if exists (
    select 1 from public.agent_experience
    where user_id = current_setting('experience.owner_id')::uuid
  ) then
    raise exception 'agent_experience did not cascade on auth.users delete';
  end if;
end;
$$;

-- Every fixture row and the cascade probe are restored by this rollback.
rollback;
