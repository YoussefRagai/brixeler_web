-- Restore the owner-only profile update surface after a fresh Supabase
-- bootstrap's default table ACL grants UPDATE to anon/authenticated.
begin;

revoke update on table public.users_profile from anon, authenticated;

-- A table-level REVOKE does not remove older per-column ACL entries. Clear
-- every current column-level UPDATE grant before restoring the allowlist.
do $$
declare
  all_columns text;
begin
  select string_agg(format('%I', attribute.attname), ', ' order by attribute.attnum)
  into all_columns
  from pg_attribute attribute
  where attribute.attrelid = 'public.users_profile'::regclass
    and attribute.attnum > 0
    and not attribute.attisdropped;

  if all_columns is null then
    raise exception 'public.users_profile has no columns to protect';
  end if;

  execute format(
    'revoke update (%s) on table public.users_profile from anon, authenticated',
    all_columns
  );
end;
$$;

grant update (
  display_name,
  phone,
  bio,
  profile_picture_url,
  bank_name,
  bank_account_holder,
  bank_account_number,
  bank_iban,
  bank_swift_code,
  language_preference,
  notification_preferences,
  profile_visibility,
  show_earnings_on_profile,
  show_deal_count_on_profile
) on table public.users_profile to authenticated;

-- Fail closed if an existing relation or column ACL still exposes a protected
-- profile field. Default privileges are not changed globally: they cannot
-- retroactively alter this existing relation, while the ACLs above normalize it.
do $$
declare
  allowed_columns constant text[] := array[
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
  unexpected_anon_columns text[];
  unexpected_authenticated_columns text[];
  missing_authenticated_columns text[];
begin
  if has_table_privilege('anon', 'public.users_profile', 'UPDATE')
     or has_table_privilege('authenticated', 'public.users_profile', 'UPDATE') then
    raise exception 'anon/authenticated retain table-level UPDATE on users_profile';
  end if;

  select array_agg(expected.column_name order by expected.column_name)
  into missing_authenticated_columns
  from unnest(allowed_columns) as expected(column_name)
  where not has_column_privilege(
    'authenticated', 'public.users_profile', expected.column_name, 'UPDATE'
  );

  if missing_authenticated_columns is not null then
    raise exception 'Authenticated users_profile UPDATE allowlist is incomplete: %', missing_authenticated_columns;
  end if;

  select array_agg(profile_column.column_name order by profile_column.ordinal_position)
  into unexpected_anon_columns
  from information_schema.columns profile_column
  where profile_column.table_schema = 'public'
    and profile_column.table_name = 'users_profile'
    and has_column_privilege('anon', 'public.users_profile', profile_column.column_name, 'UPDATE');

  if unexpected_anon_columns is not null then
    raise exception 'Anon users_profile UPDATE columns remain: %', unexpected_anon_columns;
  end if;

  select array_agg(profile_column.column_name order by profile_column.ordinal_position)
  into unexpected_authenticated_columns
  from information_schema.columns profile_column
  where profile_column.table_schema = 'public'
    and profile_column.table_name = 'users_profile'
    and not (profile_column.column_name = any(allowed_columns))
    and has_column_privilege(
      'authenticated', 'public.users_profile', profile_column.column_name, 'UPDATE'
    );

  if unexpected_authenticated_columns is not null then
    raise exception 'Protected users_profile UPDATE columns remain: %', unexpected_authenticated_columns;
  end if;

  if not has_table_privilege('service_role', 'public.users_profile', 'UPDATE') then
    raise exception 'Service role must retain full users_profile UPDATE';
  end if;
end;
$$;

commit;
