begin;

-- Owner-only settings write for the mobile profile screen. The target profile is
-- always derived from auth.uid(); callers cannot select another agent. This is
-- additive: the existing direct users_profile UPDATE allowlist remains intact
-- for legacy mobile flows while callers migrate to this owner-bound RPC.
create or replace function public.update_agent_profile_settings(
  p_notification_patch jsonb,
  p_profile_visibility text,
  p_show_earnings_on_profile boolean,
  p_show_deal_count_on_profile boolean
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, extensions
as $$
declare
  actor_id uuid := auth.uid();
  notification_keys constant text[] := array[
    'push',
    'email',
    'sms',
    'deal_updates',
    'property_updates',
    'referral_updates',
    'badge_updates',
    'marketing'
  ];
  current_notification_preferences jsonb;
  merged_notification_preferences jsonb;
  invalid_notification_key text;
  current_profile_visibility text;
  current_show_earnings_on_profile boolean;
  current_show_deal_count_on_profile boolean;
  leave_privacy_unchanged boolean :=
    p_profile_visibility is null
    and p_show_earnings_on_profile is null
    and p_show_deal_count_on_profile is null;
  next_profile_visibility text := p_profile_visibility;
  next_show_earnings_on_profile boolean := p_show_earnings_on_profile;
  next_show_deal_count_on_profile boolean := p_show_deal_count_on_profile;
begin
  if actor_id is null
     or coalesce(auth.role(), '') <> 'authenticated'
     or not public.current_account_not_suspended() then
    raise exception 'Active authenticated agent required' using errcode = '42501';
  end if;

  if p_notification_patch is null
     or jsonb_typeof(p_notification_patch) <> 'object' then
    raise exception 'Notification preferences patch must be a JSON object'
      using errcode = '22023';
  end if;

  select notification_entry.key
  into invalid_notification_key
  from jsonb_each(p_notification_patch) as notification_entry(key, value)
  where not (notification_entry.key = any(notification_keys))
     or jsonb_typeof(notification_entry.value) <> 'boolean'
  limit 1;

  if found then
    raise exception 'Notification preferences patch contains an unsupported key or non-boolean value: %',
      invalid_notification_key
      using errcode = '22023';
  end if;

  if leave_privacy_unchanged then
    null;
  elsif p_profile_visibility is null
     or p_show_earnings_on_profile is null
     or p_show_deal_count_on_profile is null then
    raise exception 'Privacy settings must be provided together'
      using errcode = '22023';
  elsif p_profile_visibility not in ('agents_only', 'public') then
    raise exception 'Profile visibility must be agents_only or public'
      using errcode = '22023';
  end if;

  -- Lock the owner row before reading and merging so concurrent settings writes
  -- cannot lose an existing notification key or overwrite newer privacy values.
  select profile.notification_preferences,
         profile.profile_visibility,
         profile.show_earnings_on_profile,
         profile.show_deal_count_on_profile
  into current_notification_preferences,
       current_profile_visibility,
       current_show_earnings_on_profile,
       current_show_deal_count_on_profile
  from public.users_profile profile
  where profile.id = actor_id
  for update;

  if not found then
    raise exception 'Owner profile not found' using errcode = 'P0002';
  end if;

  if current_notification_preferences is not null
     and jsonb_typeof(current_notification_preferences) <> 'object' then
    raise exception 'Existing notification preferences must be a JSON object or null'
      using errcode = '22023';
  end if;

  if leave_privacy_unchanged then
    next_profile_visibility := current_profile_visibility;
    next_show_earnings_on_profile := current_show_earnings_on_profile;
    next_show_deal_count_on_profile := current_show_deal_count_on_profile;
  end if;

  merged_notification_preferences :=
    coalesce(current_notification_preferences, '{}'::jsonb) || p_notification_patch;

  update public.users_profile profile
  set notification_preferences = merged_notification_preferences,
      profile_visibility = next_profile_visibility,
      show_earnings_on_profile = next_show_earnings_on_profile,
      show_deal_count_on_profile = next_show_deal_count_on_profile
  where profile.id = actor_id;
end;
$$;

revoke all on function public.update_agent_profile_settings(jsonb, text, boolean, boolean)
  from public, anon;
grant execute on function public.update_agent_profile_settings(jsonb, text, boolean, boolean)
  to authenticated;

commit;
