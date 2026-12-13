alter table public.orders
  add column if not exists client_token_hash text,
  add column if not exists client_access_expires_at timestamptz not null default (now() + interval '90 days'),
  add column if not exists client_message text;

alter table public.orders
  drop constraint if exists orders_client_token_hash_check;
alter table public.orders
  add constraint orders_client_token_hash_check
  check (client_token_hash is null or client_token_hash ~ '^[a-f0-9]{64}$');

drop policy if exists "public can submit valid orders" on public.orders;
create policy "public can submit valid orders" on public.orders
for insert to anon, authenticated
with check (
  char_length(trim(name)) between 2 and 100
  and email is not null
  and email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+[.][A-Z]{2,}$'
  and contact = email
  and char_length(contact) between 5 and 180
  and char_length(trim(details)) between 30 and 5000
  and status = 'new'
  and source = 'website'
  and internal_note is null
  and (service is null or char_length(service) between 2 and 100)
  and (budget is null or char_length(budget) <= 100)
  and pipeline_status = 'queued'
  and pipeline_attempts = 0
  and pipeline_started_at is null
  and deadline_at <= now() + interval '24 hours 5 minutes'
  and deadline_at >= now() + interval '23 hours 55 minutes'
  and preview_url is null
  and delivery_url is null
  and generated_commit is null
  and generation_error is null
  and generation_report = '{}'::jsonb
  and requirements = '{}'::jsonb
  and last_processed_at is null
  and client_token_hash ~ '^[a-f0-9]{64}$'
  and client_access_expires_at <= now() + interval '90 days 5 minutes'
  and client_access_expires_at >= now() + interval '89 days 55 minutes'
  and client_message is null
);