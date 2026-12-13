create or replace function private.claim_vibecraft_invite(invite_code text)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  invite public.team_invites%rowtype;
  user_email text;
  confirmed_at timestamptz;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select u.email, u.email_confirmed_at into user_email, confirmed_at
  from auth.users u where u.id = auth.uid();
  if user_email is null or confirmed_at is null then raise exception 'Verified email required'; end if;
  if invite_code is null or invite_code !~ '^[A-Fa-f0-9]{48}$' then raise exception 'Invalid invitation'; end if;
  if exists (select 1 from public.team_members tm where tm.user_id = auth.uid()) then
    raise exception 'User already has team access';
  end if;
  select * into invite from public.team_invites
  where token_hash = encode(extensions.digest(invite_code, 'sha256'), 'hex')
    and used_at is null and expires_at > now()
  for update;
  if not found then raise exception 'Invalid or expired invitation'; end if;
  insert into public.team_members(user_id, email, display_name, role, is_active)
  values(auth.uid(), user_email, split_part(user_email, '@', 1), invite.role, true);
  update public.team_invites set used_at = now() where id = invite.id;
  return jsonb_build_object('ok', true, 'role', invite.role);
end;
$$;
revoke all on function private.claim_vibecraft_invite(text) from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.claim_vibecraft_invite(text) to authenticated;

drop function public.claim_vibecraft_invite(text);
create function public.claim_vibecraft_invite(invite_code text)
returns jsonb language sql security invoker set search_path = ''
as $$ select private.claim_vibecraft_invite(invite_code); $$;
revoke all on function public.claim_vibecraft_invite(text) from public, anon;
grant execute on function public.claim_vibecraft_invite(text) to authenticated;