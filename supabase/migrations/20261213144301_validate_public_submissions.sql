drop policy if exists "public can submit orders" on public.orders;
create policy "public can submit valid orders" on public.orders
for insert to anon, authenticated
with check (
  char_length(trim(name)) between 2 and 100
  and email is not null
  and email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+[.][A-Z]{2,}$'
  and contact = email
  and char_length(contact) between 5 and 180
  and char_length(trim(details)) between 30 and 5000
  and status = 'new' and source = 'website' and internal_note is null
  and (service is null or char_length(service) between 2 and 100)
);
drop policy if exists "public can submit applications" on public.applications;
create policy "public can submit valid applications" on public.applications
for insert to anon, authenticated
with check (
  char_length(trim(name)) between 2 and 100
  and role is not null and char_length(trim(role)) between 2 and 100
  and message is not null and char_length(trim(message)) between 5 and 3000
  and char_length(coalesce(skills, '')) <= 500
  and (email is null or (char_length(email) <= 180 and email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+[.][A-Z]{2,}$'))
  and (phone is null or char_length(phone) between 5 and 40)
  and (telegram is null or char_length(telegram) between 3 and 40)
  and (email is not null or phone is not null or telegram is not null)
  and status = 'new' and internal_note is null
);