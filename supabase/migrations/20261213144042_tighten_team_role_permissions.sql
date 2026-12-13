create or replace function private.is_vibecraft_manager()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.team_members tm
    where tm.user_id = (select auth.uid())
      and tm.is_active = true
      and tm.role in ('owner', 'manager')
  );
$$;
revoke all on function private.is_vibecraft_manager() from public, anon;
grant execute on function private.is_vibecraft_manager() to authenticated;

drop policy if exists "team reads orders" on public.orders;
drop policy if exists "team updates orders" on public.orders;
drop policy if exists "team deletes orders" on public.orders;
create policy "managers read orders" on public.orders for select to authenticated using (private.is_vibecraft_manager());
create policy "managers update orders" on public.orders for update to authenticated using (private.is_vibecraft_manager()) with check (private.is_vibecraft_manager());
create policy "managers delete orders" on public.orders for delete to authenticated using (private.is_vibecraft_manager());

drop policy if exists "team reads applications" on public.applications;
drop policy if exists "team updates applications" on public.applications;
drop policy if exists "team deletes applications" on public.applications;
create policy "managers read applications" on public.applications for select to authenticated using (private.is_vibecraft_manager());
create policy "managers update applications" on public.applications for update to authenticated using (private.is_vibecraft_manager()) with check (private.is_vibecraft_manager());
create policy "managers delete applications" on public.applications for delete to authenticated using (private.is_vibecraft_manager());

drop policy if exists "team manages projects" on public.projects;
create policy "team reads projects" on public.projects for select to authenticated using (private.is_vibecraft_team());
create policy "managers create projects" on public.projects for insert to authenticated with check (private.is_vibecraft_manager());
create policy "managers update projects" on public.projects for update to authenticated using (private.is_vibecraft_manager()) with check (private.is_vibecraft_manager());
create policy "managers delete projects" on public.projects for delete to authenticated using (private.is_vibecraft_manager());

drop policy if exists "team manages tasks" on public.tasks;
create policy "team reads tasks" on public.tasks for select to authenticated using (private.is_vibecraft_team());
create policy "team creates tasks" on public.tasks for insert to authenticated with check (private.is_vibecraft_team());
create policy "team updates tasks" on public.tasks for update to authenticated using (private.is_vibecraft_team()) with check (private.is_vibecraft_team());
create policy "managers delete tasks" on public.tasks for delete to authenticated using (private.is_vibecraft_manager());

drop policy if exists "published posts visible to public and team" on public.posts;
drop policy if exists "team inserts posts" on public.posts;
drop policy if exists "team updates posts" on public.posts;
drop policy if exists "team deletes posts" on public.posts;
create policy "published posts and team can read" on public.posts for select to anon, authenticated using (status = 'published' or private.is_vibecraft_team());
create policy "managers create posts" on public.posts for insert to authenticated with check (private.is_vibecraft_manager());
create policy "managers update posts" on public.posts for update to authenticated using (private.is_vibecraft_manager()) with check (private.is_vibecraft_manager());
create policy "managers delete posts" on public.posts for delete to authenticated using (private.is_vibecraft_manager());