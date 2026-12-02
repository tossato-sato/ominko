-- =====================================================================
-- Game Backlog — Passo 1: contas e perfil na nuvem
-- Rode este arquivo inteiro no Supabase: SQL Editor > New query > Run.
-- Pode rodar mais de uma vez sem problema.
-- =====================================================================

create extension if not exists citext;

-- ---------------------------------------------------------------------
-- Perfis (um por usuário). O id é o mesmo da conta (auth.users).
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id                uuid primary key references auth.users (id) on delete cascade,
  -- @apelido único, sem diferenciar maiúsculas ("Tossato" = "tossato").
  username          citext unique not null
                    check (username ~ '^[a-zA-Z0-9_.]{3,20}$'),
  name              text not null default '',
  bio               text not null default '',
  favorite_platform text not null default '',
  favorite_genre    text not null default '',
  border_color      bigint,          -- cor ARGB; nulo = cor do tema
  avatar_url        text,
  banner_url        text,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Projetos novos do Supabase não liberam tabelas automaticamente para o app.
-- Isto só dá acesso à tabela; QUEM pode ver/editar o quê continua sendo
-- decidido pelas regras (policies) abaixo.
grant select, update on public.profiles to authenticated;

-- Qualquer usuário logado pode ver perfis (necessário para achar amigos).
-- No passo das amizades isso ganha regras de privacidade.
drop policy if exists "perfis visiveis para logados" on public.profiles;
create policy "perfis visiveis para logados"
  on public.profiles for select
  to authenticated
  using (true);

-- Cada um só altera o próprio perfil.
drop policy if exists "editar o proprio perfil" on public.profiles;
create policy "editar o proprio perfil"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Atualiza updated_at automaticamente.
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch
  before update on public.profiles
  for each row execute function public.touch_updated_at();

-- Cria o perfil automaticamente quando a conta é criada, usando o
-- nome e o @apelido enviados no cadastro.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, username, name)
  values (
    new.id,
    new.raw_user_meta_data ->> 'username',
    coalesce(new.raw_user_meta_data ->> 'name', '')
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Permite checar se um @apelido está livre ANTES de criar a conta
-- (quem ainda não tem conta não pode ler a tabela de perfis).
create or replace function public.username_available(candidate text)
returns boolean language sql security definer set search_path = public stable as $$
  select not exists (
    select 1 from public.profiles where username = candidate::citext
  );
$$;

grant execute on function public.username_available(text) to anon, authenticated;

-- ---------------------------------------------------------------------
-- Imagens do perfil (foto e banner).
-- Leitura pública; cada usuário só grava na própria pasta: <id>/arquivo
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('profile-images', 'profile-images', true)
on conflict (id) do nothing;

drop policy if exists "enviar imagens na propria pasta" on storage.objects;
create policy "enviar imagens na propria pasta"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "apagar imagens da propria pasta" on storage.objects;
create policy "apagar imagens da propria pasta"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
