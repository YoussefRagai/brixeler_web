-- Rollback-only behavioral contract for the users_profile UPDATE boundary.
begin;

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
  protected_column record;
  allowed_column text;
begin
  if has_table_privilege('anon', 'public.users_profile', 'UPDATE')
     or has_table_privilege('authenticated', 'public.users_profile', 'UPDATE') then
    raise exception 'anon/authenticated must not have table-level users_profile UPDATE';
  end if;

  foreach allowed_column in array allowed_columns loop
    if not has_column_privilege(
      'authenticated', 'public.users_profile', allowed_column, 'UPDATE'
    ) then
      raise exception 'authenticated is missing users_profile UPDATE on %', allowed_column;
    end if;
    if has_column_privilege('anon', 'public.users_profile', allowed_column, 'UPDATE') then
      raise exception 'anon must not UPDATE users_profile column %', allowed_column;
    end if;
  end loop;

  for protected_column in
    select columns.column_name
    from information_schema.columns columns
    where columns.table_schema = 'public'
      and columns.table_name = 'users_profile'
      and not (columns.column_name = any(allowed_columns))
  loop
    if has_column_privilege(
      'anon', 'public.users_profile', protected_column.column_name, 'UPDATE'
    ) or has_column_privilege(
      'authenticated', 'public.users_profile', protected_column.column_name, 'UPDATE'
    ) then
      raise exception 'Protected users_profile column remains updateable: %', protected_column.column_name;
    end if;
  end loop;

  if not has_table_privilege('service_role', 'public.users_profile', 'UPDATE') then
    raise exception 'service_role must retain users_profile UPDATE';
  end if;
end;
$$;

rollback;
