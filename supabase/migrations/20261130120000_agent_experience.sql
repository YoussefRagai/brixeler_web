-- Private, one-row-per-agent experience selections for the mobile profile flow.
begin;

create table public.agent_experience (
  user_id uuid primary key references auth.users(id) on delete cascade,
  years text not null check (years in ('under1', '1to3', '4to6', '7to10', '11plus')),
  work_mode text not null check (work_mode in ('fulltime', 'alongside', 'past', 'new')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.agent_experience enable row level security;
alter table public.agent_experience force row level security;

-- Fresh-bootstrap defaults can grant broad relation ACLs. Normalize this new
-- relation before granting the three authenticated operations it needs.
revoke all on table public.agent_experience from public, anon, authenticated;
grant select on table public.agent_experience to authenticated;
grant insert (user_id, years, work_mode) on table public.agent_experience to authenticated;
grant update (years, work_mode) on table public.agent_experience to authenticated;

create trigger agent_experience_set_updated_at
before update on public.agent_experience
for each row execute function public.update_updated_at_column();

create policy agent_experience_owner_select
on public.agent_experience
for select to authenticated
using ((select auth.uid()) = user_id);

create policy agent_experience_owner_insert
on public.agent_experience
for insert to authenticated
with check ((select auth.uid()) = user_id);

create policy agent_experience_owner_update
on public.agent_experience
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

commit;
