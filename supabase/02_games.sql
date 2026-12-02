-- =====================================================================
-- Ominko — Passo 2: jogos na nuvem
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa do schema.sql (passo 1) já aplicado. Pode rodar mais de uma vez.
-- =====================================================================

create table if not exists public.games (
  user_id    uuid not null default auth.uid()
             references auth.users (id) on delete cascade,
  id         text not null,               -- gerado no aparelho
  title      text not null,
  platform   text not null default '',
  status     text not null default 'backlog'
             check (status in ('backlog', 'playing', 'finished', 'dropped')),
  rating     smallint check (rating between 1 and 5),
  notes      text not null default '',
  cover_url  text,
  rawg_id    integer,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

create index if not exists games_user_created_idx
  on public.games (user_id, created_at desc);

alter table public.games enable row level security;

-- Por enquanto cada um vê só os próprios jogos (amigos: passo 3).
drop policy if exists "ver os proprios jogos" on public.games;
create policy "ver os proprios jogos"
  on public.games for select to authenticated
  using (user_id = auth.uid());

drop policy if exists "criar os proprios jogos" on public.games;
create policy "criar os proprios jogos"
  on public.games for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists "editar os proprios jogos" on public.games;
create policy "editar os proprios jogos"
  on public.games for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "apagar os proprios jogos" on public.games;
create policy "apagar os proprios jogos"
  on public.games for delete to authenticated
  using (user_id = auth.uid());

grant select, insert, update, delete on public.games to authenticated;

drop trigger if exists games_touch_updated_at on public.games;
create trigger games_touch_updated_at
  before update on public.games
  for each row execute function public.touch_updated_at();
