revoke all on public.team_members, public.team_invites, public.projects, public.tasks, public.activity_log from anon;
revoke select, update, delete on public.orders, public.applications from anon;
grant insert on public.orders, public.applications to anon;
revoke all on public.team_invites from authenticated;