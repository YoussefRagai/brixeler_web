begin;

-- The Growth migration replaced the guarded public wrapper with its full
-- SECURITY DEFINER implementation. Keep that implementation byte-for-byte
-- intact behind the existing internal name, then restore the caller boundary
-- at the authenticated RPC that mobile invokes.
alter function public.create_gift_claim_active_impl(uuid, uuid)
  rename to create_gift_claim_legacy_impl;
alter function public.create_gift_claim(uuid, uuid)
  rename to create_gift_claim_active_impl;

revoke all on function public.create_gift_claim_active_impl(uuid, uuid)
  from public, anon, authenticated;

create function public.create_gift_claim(p_gift_id uuid, p_agent_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  service_call boolean := coalesce(auth.role(), '') = 'service_role'
    or coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role';
begin
  if not service_call and not public.current_account_not_suspended() then
    raise exception 'Active account required';
  end if;
  return public.create_gift_claim_active_impl(p_gift_id, p_agent_id);
end;
$$;

revoke all on function public.create_gift_claim(uuid, uuid) from public, anon;
grant execute on function public.create_gift_claim(uuid, uuid) to authenticated, service_role;

commit;
