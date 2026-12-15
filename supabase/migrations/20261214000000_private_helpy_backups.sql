create table public.helpy_backups (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null check (
    jsonb_typeof(payload) = 'object'
    and payload @> '{"version":1}'::jsonb
    and pg_column_size(payload) <= 8 * 1024 * 1024
  ),
  updated_at timestamptz not null default now()
);

alter table public.helpy_backups enable row level security;
revoke all on public.helpy_backups from public, anon, authenticated;
grant select, insert, update, delete on public.helpy_backups to authenticated;

create policy helpy_backup_owner on public.helpy_backups
  for all to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);
