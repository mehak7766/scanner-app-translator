-- Run this once in Supabase Dashboard -> SQL Editor.

create table if not exists public.history (
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id         text not null,
  source     text not null,
  translated text not null,
  from_lang  text not null,
  to_lang    text not null,
  favorite   boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (user_id, id)
);
create index if not exists history_user_time on public.history (user_id, created_at desc);

create table if not exists public.settings (
  user_id    uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- Row Level Security: each user can read/write only their own rows.
alter table public.history  enable row level security;
alter table public.settings enable row level security;

drop policy if exists "own history"  on public.history;
drop policy if exists "own settings" on public.settings;

create policy "own history" on public.history
  for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "own settings" on public.settings
  for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Newer Supabase projects do not expose new tables automatically, so grant explicitly.
revoke all on table public.history, public.settings from anon;
grant select, insert, update, delete on table public.history  to authenticated;
grant select, insert, update, delete on table public.settings to authenticated;
