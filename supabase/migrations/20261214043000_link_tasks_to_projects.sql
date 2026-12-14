alter table public.tasks
  add column if not exists project_id uuid references public.projects(id) on delete set null;

create index if not exists tasks_project_id_idx on public.tasks(project_id);

comment on column public.tasks.project_id is 'Optional project this task belongs to.';
