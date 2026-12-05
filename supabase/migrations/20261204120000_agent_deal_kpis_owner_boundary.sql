begin;

-- The redesigned mobile Insights surface must not supply an agent id to a
-- server-side KPI query. Derive the owner from auth.uid() and expose only the
-- three KPI fields that the current agent_deal_kpis projection already uses.
create or replace function public.get_agent_deal_kpis()
returns table (
  deals_last_30d bigint,
  deals_paid_30d bigint,
  avg_review_hours numeric
)
language plpgsql
stable
security definer
set search_path = pg_catalog, public, extensions, pg_temp
as $function$
declare
  actor_id uuid := auth.uid();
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

  return query
  select
    count(*) filter (
      where deal.submitted_at >= (now() - interval '30 days')
    )::bigint,
    count(*) filter (
      where deal.status = 'paid'::public.deal_status
        and deal.paid_at >= (now() - interval '30 days')
    )::bigint,
    avg(
      extract(epoch from deal.approved_at - deal.submitted_at) / 3600::numeric
    ) filter (where deal.approved_at is not null)::numeric
  from public.deals deal
  where deal.agent_id = actor_id;
end;
$function$;

-- This is deliberately authenticated-only. In particular, service_role keeps
-- its existing authorized deals/reporting paths rather than receiving this
-- mobile owner boundary as a second admin API.
revoke all on function public.get_agent_deal_kpis() from public, anon, authenticated, service_role;
grant execute on function public.get_agent_deal_kpis() to authenticated;

-- Keep the legacy app's authenticated view read working until that caller is
-- retired. security_invoker makes the existing deals RLS policies apply to
-- authenticated view reads, while the anonymous/public ACL is removed now.
alter view public.agent_deal_kpis set (security_invoker = true);

-- Do not silently preserve a view that can no longer evaluate its underlying
-- owner/admin RLS boundary. The old caller requires this existing grant.
do $$
begin
  if not has_table_privilege('authenticated', 'public.deals', 'SELECT') then
    raise exception 'authenticated must retain public.deals SELECT before legacy KPI view hardening';
  end if;
end;
$$;

revoke all on public.agent_deal_kpis from public, anon;
grant select on public.agent_deal_kpis to authenticated;

commit;
