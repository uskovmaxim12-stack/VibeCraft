alter table public.orders
  add column if not exists pipeline_status text not null default 'queued',
  add column if not exists pipeline_attempts integer not null default 0,
  add column if not exists pipeline_started_at timestamptz,
  add column if not exists deadline_at timestamptz not null default (now() + interval '24 hours'),
  add column if not exists preview_url text,
  add column if not exists delivery_url text,
  add column if not exists generated_commit text,
  add column if not exists generation_error text,
  add column if not exists generation_report jsonb not null default '{}'::jsonb,
  add column if not exists requirements jsonb not null default '{}'::jsonb,
  add column if not exists last_processed_at timestamptz;

alter table public.orders
  drop constraint if exists orders_pipeline_status_check;
alter table public.orders
  add constraint orders_pipeline_status_check
  check (pipeline_status in ('queued','analyzing','building','testing','preview_ready','delivered','needs_info','blocked'));

alter table public.orders
  drop constraint if exists orders_pipeline_attempts_check;
alter table public.orders
  add constraint orders_pipeline_attempts_check check (pipeline_attempts between 0 and 10);

create index if not exists orders_pipeline_queue_idx
  on public.orders (pipeline_status, created_at)
  where pipeline_status in ('queued','analyzing','building','testing','needs_info','blocked');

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
);