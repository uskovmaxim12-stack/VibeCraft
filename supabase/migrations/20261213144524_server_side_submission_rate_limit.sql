create table if not exists private.submission_rate_limits (
  bucket text not null,
  identity_hash text not null,
  last_submission_at timestamptz not null default now(),
  primary key (bucket, identity_hash)
);
alter table private.submission_rate_limits enable row level security;
revoke all on private.submission_rate_limits from public, anon, authenticated;

create or replace function private.enforce_submission_rate_limit()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  identity_value text;
  affected integer;
begin
  if tg_table_name = 'orders' then
    identity_value := lower(trim(coalesce(new.email, '')));
  else
    identity_value := lower(trim(coalesce(new.email, new.telegram, new.phone, '')));
  end if;
  if identity_value = '' then raise exception 'A contact method is required'; end if;

  delete from private.submission_rate_limits
  where last_submission_at < now() - interval '1 day';

  insert into private.submission_rate_limits(bucket, identity_hash, last_submission_at)
  values (tg_table_name, encode(extensions.digest(identity_value, 'sha256'), 'hex'), now())
  on conflict (bucket, identity_hash)
  do update set last_submission_at = excluded.last_submission_at
  where private.submission_rate_limits.last_submission_at <= now() - interval '10 minutes';

  get diagnostics affected = row_count;
  if affected = 0 then raise exception 'Please wait before submitting another request'; end if;
  return new;
end;
$$;
revoke all on function private.enforce_submission_rate_limit() from public, anon, authenticated;

drop trigger if exists enforce_order_submission_rate_limit on public.orders;
create trigger enforce_order_submission_rate_limit before insert on public.orders
for each row execute function private.enforce_submission_rate_limit();

drop trigger if exists enforce_application_submission_rate_limit on public.applications;
create trigger enforce_application_submission_rate_limit before insert on public.applications
for each row execute function private.enforce_submission_rate_limit();