begin;

-- Read the referral network through a narrow, owner-bound SECURITY DEFINER
-- boundary. The existing agent_referral_stats view is security-invoker and
-- therefore cannot see referred profiles behind owner-only RLS.
create or replace function public.get_agent_network_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = public, extensions, pg_temp
as $$
declare
  actor_id uuid := auth.uid();
  metrics jsonb;
  members jsonb;
begin
  if coalesce(auth.role(), '') <> 'authenticated'
     or actor_id is null
     or not exists (
       select 1
       from public.users_profile owner_profile
       where owner_profile.id = actor_id
         and owner_profile.account_status = 'active'
         and owner_profile.account_lifecycle_state = 'active'
     )
     or exists (
       select 1
       from public.admins dashboard_identity
       where dashboard_identity.id = actor_id
     )
     or exists (
       select 1
       from public.developer_accounts developer_identity
       where developer_identity.auth_user_id = actor_id
     ) then
    raise exception 'Active authenticated agent required' using errcode = '42501';
  end if;

  with eligible_members as (
    select
      member_profile.id,
      coalesce(
        nullif(btrim(member_profile.display_name), ''),
        nullif(btrim(concat_ws(' ', member_profile.first_name_en, member_profile.last_name_en)), ''),
        'New agent'
      ) as display_name,
      coalesce(member_profile.verification_status::text, 'pending') as verification_status,
      greatest(coalesce(member_profile.total_deals, 0), 0) as total_deals,
      member_profile.account_created_at
    from public.users_profile member_profile
    where member_profile.referred_by = actor_id
      and member_profile.account_status = 'active'
      and member_profile.account_lifecycle_state = 'active'
  ),
  network_metrics as (
    select
      count(*)::integer as total_referrals,
      count(*) filter (where eligible.verification_status = 'verified')::integer as verified_referrals,
      count(*) filter (where eligible.total_deals > 0)::integer as referrals_with_first_deal
    from eligible_members eligible
  ),
  capped_members as (
    select eligible.*
    from eligible_members eligible
    order by eligible.account_created_at desc nulls last, eligible.id asc
    limit 15
  )
  select
    jsonb_build_object(
      'total_referrals', network_metrics.total_referrals,
      'verified_referrals', network_metrics.verified_referrals,
      'referrals_with_first_deal', network_metrics.referrals_with_first_deal
    ),
    coalesce(
      (
        select jsonb_agg(
          jsonb_build_object(
            'id', capped.id,
            'display_name', capped.display_name,
            'verification_status', capped.verification_status,
            'total_deals', capped.total_deals,
            'account_created_at', capped.account_created_at
          )
          order by capped.account_created_at desc nulls last, capped.id asc
        )
        from capped_members capped
      ),
      '[]'::jsonb
    )
  into metrics, members
  from network_metrics;

  return jsonb_build_object('metrics', metrics, 'members', members);
end;
$$;

revoke all on function public.get_agent_network_summary() from public, anon, service_role;
grant execute on function public.get_agent_network_summary() to authenticated;

commit;
