begin;

-- Self-service profile completion for the email/password signup flow. Auth
-- confirmation is owned by Supabase Auth: this function only checks the
-- existing confirmation timestamp and never confirms or creates an Auth user.
create or replace function public.complete_agent_profile(
  p_first_name text,
  p_last_name text,
  p_phone text,
  p_referral_code text default null
)
returns table (
  id uuid,
  referral_code text
)
language plpgsql
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  actor uuid := auth.uid();
  confirmed_at timestamptz;
  first_name text := btrim(coalesce(p_first_name, ''));
  last_name text := btrim(coalesce(p_last_name, ''));
  phone text := btrim(coalesce(p_phone, ''));
  referral_input text := upper(btrim(coalesce(p_referral_code, '')));
  referred_by_id uuid;
  profile_referral_code text;
  attempt integer;
  violated_constraint text;
begin
  if actor is null or coalesce(auth.role(), '') <> 'authenticated' then
    raise exception 'Authenticated agent required' using errcode = '42501';
  end if;

  -- Lock the Auth row so concurrent completion attempts for the same account
  -- serialize before the profile existence check instead of racing into the
  -- users_profile primary key.
  select auth_user.email_confirmed_at
  into confirmed_at
  from auth.users auth_user
  where auth_user.id = actor
  for update;

  if not found then
    raise exception 'Authenticated agent required' using errcode = '42501';
  end if;

  if confirmed_at is null then
    raise exception 'Email confirmation required' using errcode = '42501';
  end if;

  -- The Auth user id is the only profile identity. An existing profile wins
  -- before argument validation so retries never mutate or reject a completed
  -- profile.
  select profile.id, profile.referral_code
  into id, profile_referral_code
  from public.users_profile profile
  where profile.id = actor;

  if found then
    referral_code := profile_referral_code;
    return next;
    return;
  end if;

  -- Dashboard identities never gain a mobile profile, even when inactive or
  -- revoked. Keep the error generic so callers cannot probe role membership.
  if exists (select 1 from public.admins admin where admin.id = actor)
     or exists (
       select 1
       from public.developer_accounts account
       where account.auth_user_id = actor
     ) then
    raise exception 'Insufficient privilege' using errcode = '42501';
  end if;

  if first_name = '' or last_name = ''
     or char_length(first_name) > 50 or char_length(last_name) > 50
     or first_name ~ '[[:cntrl:]]' or last_name ~ '[[:cntrl:]]' then
    raise exception 'First and last names must be between 1 and 50 characters';
  end if;

  if phone = '' or phone !~ '^\+[0-9]{10,15}$' then
    raise exception 'Phone must be in E.164 format';
  end if;

  if referral_input <> '' then
    if char_length(referral_input) > 20
       or referral_input !~ '^[A-Z0-9][A-Z0-9-]{0,19}$' then
      raise exception 'Referral code is invalid';
    end if;

    select referrer.id
    into referred_by_id
    from public.users_profile referrer
    where referrer.referral_code = referral_input;

    if not found then
      raise exception 'Referral code is invalid';
    end if;
  end if;

  for attempt in 1..10 loop
    profile_referral_code := 'BRX-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));

    begin
      insert into public.users_profile as profile(
        id,
        first_name_en,
        last_name_en,
        first_name_ar,
        last_name_ar,
        display_name,
        phone,
        referral_code,
        referred_by,
        phone_verified,
        phone_verified_at,
        verification_status
      ) values (
        actor,
        first_name,
        last_name,
        first_name,
        last_name,
        left(first_name || ' ' || last_name, 100),
        phone,
        profile_referral_code,
        referred_by_id,
        false,
        null,
        'pending'
      )
      returning profile.id, profile.referral_code
      into id, profile_referral_code;

      referral_code := profile_referral_code;
      return next;
      return;
    exception when unique_violation then
      get stacked diagnostics violated_constraint = constraint_name;

      if violated_constraint = 'users_profile_phone_key' then
        raise exception 'Phone number is already in use' using errcode = '23505';
      elsif violated_constraint <> 'users_profile_referral_code_key' then
        raise;
      end if;
    end;
  end loop;

  raise exception 'Unable to allocate a unique referral code' using errcode = '23505';
end;
$$;

revoke all on function public.complete_agent_profile(text, text, text, text) from public, anon, authenticated;
grant execute on function public.complete_agent_profile(text, text, text, text) to authenticated;

commit;
