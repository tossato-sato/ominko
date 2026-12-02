-- =====================================================================
-- Ominko — Passo 5: atividades de amigos, reações, comentários e
-- notificações dentro do app.
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa dos passos 1 a 4. Pode rodar mais de uma vez.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Atividades: geradas pelo servidor quando um jogo é adicionado ou
-- muda de status. Guardam uma cópia do título/capa (se o jogo for
-- apagado depois, a atividade continua fazendo sentido).
-- ---------------------------------------------------------------------
create table if not exists public.activities (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  kind       text not null check (kind in ('added', 'playing', 'finished', 'dropped')),
  game_id    text not null,
  game_title text not null,
  cover_url  text,
  platform   text not null default '',
  rating     smallint,
  created_at timestamptz not null default now()
);

create index if not exists activities_user_created_idx
  on public.activities (user_id, created_at desc);
create index if not exists activities_created_idx
  on public.activities (created_at desc);

-- Quem pode ver a atividade: o autor e os amigos dele.
create or replace function public.can_see_activity(aid bigint)
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.activities a
     where a.id = aid
       and (a.user_id = auth.uid() or public.are_friends(auth.uid(), a.user_id))
  );
$$;

alter table public.activities enable row level security;
drop policy if exists "ver atividades de amigos" on public.activities;
create policy "ver atividades de amigos"
  on public.activities for select to authenticated
  using (user_id = auth.uid() or public.are_friends(auth.uid(), user_id));
grant select on public.activities to authenticated;

create or replace function public.activity_on_game()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  k text;
begin
  if tg_op = 'UPDATE' and new.status is not distinct from old.status then
    return new;
  end if;
  -- Jogos antigos que só estão subindo agora (primeira sincronização)
  -- não viram notícia.
  if tg_op = 'INSERT' and new.created_at < now() - interval '1 day' then
    return new;
  end if;

  k := case new.status
         when 'backlog' then 'added'
         else new.status
       end;
  -- Mudar de volta para "Na fila" não é notícia.
  if tg_op = 'UPDATE' and k = 'added' then return new; end if;

  insert into public.activities
    (user_id, kind, game_id, game_title, cover_url, platform, rating)
  values
    (new.user_id, k, new.id, new.title, new.cover_url, new.platform, new.rating);
  return new;
end;
$$;

drop trigger if exists games_activity on public.games;
create trigger games_activity
  after insert or update of status on public.games
  for each row execute function public.activity_on_game();

-- ---------------------------------------------------------------------
-- Reações (uma de cada tipo por pessoa).
-- ---------------------------------------------------------------------
create table if not exists public.activity_reactions (
  activity_id bigint not null references public.activities (id) on delete cascade,
  user_id     uuid not null default auth.uid()
              references auth.users (id) on delete cascade,
  reaction    text not null check (reaction in ('like', 'fire', 'love', 'haha', 'cry')),
  created_at  timestamptz not null default now(),
  primary key (activity_id, user_id, reaction)
);

alter table public.activity_reactions enable row level security;

drop policy if exists "ver reacoes" on public.activity_reactions;
create policy "ver reacoes"
  on public.activity_reactions for select to authenticated
  using (public.can_see_activity(activity_id));

drop policy if exists "reagir" on public.activity_reactions;
create policy "reagir"
  on public.activity_reactions for insert to authenticated
  with check (user_id = auth.uid() and public.can_see_activity(activity_id));

drop policy if exists "tirar reacao" on public.activity_reactions;
create policy "tirar reacao"
  on public.activity_reactions for delete to authenticated
  using (user_id = auth.uid());

grant select, insert, delete on public.activity_reactions to authenticated;

-- ---------------------------------------------------------------------
-- Comentários
-- ---------------------------------------------------------------------
create table if not exists public.activity_comments (
  id          bigint generated always as identity primary key,
  activity_id bigint not null references public.activities (id) on delete cascade,
  user_id     uuid not null default auth.uid()
              references auth.users (id) on delete cascade,
  body        text not null check (char_length(btrim(body)) between 1 and 500),
  created_at  timestamptz not null default now()
);

create index if not exists activity_comments_activity_idx
  on public.activity_comments (activity_id, created_at);

alter table public.activity_comments enable row level security;

drop policy if exists "ver comentarios" on public.activity_comments;
create policy "ver comentarios"
  on public.activity_comments for select to authenticated
  using (public.can_see_activity(activity_id));

drop policy if exists "comentar" on public.activity_comments;
create policy "comentar"
  on public.activity_comments for insert to authenticated
  with check (user_id = auth.uid() and public.can_see_activity(activity_id));

-- Apaga quem escreveu ou o dono da atividade.
drop policy if exists "apagar comentario" on public.activity_comments;
create policy "apagar comentario"
  on public.activity_comments for delete to authenticated
  using (
    user_id = auth.uid()
    or exists (select 1 from public.activities a
                where a.id = activity_id and a.user_id = auth.uid())
  );

grant select, insert, delete on public.activity_comments to authenticated;

-- ---------------------------------------------------------------------
-- Notificações (dentro do app)
-- ---------------------------------------------------------------------
create table if not exists public.notifications (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references auth.users (id) on delete cascade, -- quem recebe
  actor_id    uuid not null references auth.users (id) on delete cascade, -- quem fez
  kind        text not null
              check (kind in ('friend_request', 'friend_accepted', 'reaction', 'comment')),
  activity_id bigint references public.activities (id) on delete cascade,
  detail      text,          -- reação ou trecho do comentário
  read        boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists notifications_user_idx
  on public.notifications (user_id, created_at desc);

alter table public.notifications enable row level security;

drop policy if exists "ver as proprias notificacoes" on public.notifications;
create policy "ver as proprias notificacoes"
  on public.notifications for select to authenticated
  using (user_id = auth.uid());

drop policy if exists "marcar como lida" on public.notifications;
create policy "marcar como lida"
  on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select on public.notifications to authenticated;
grant update (read) on public.notifications to authenticated;

create or replace function public.notify(
  recipient uuid, actor uuid, what text, aid bigint, info text)
returns void language sql security definer set search_path = public
as $$
  insert into public.notifications (user_id, actor_id, kind, activity_id, detail)
  select recipient, actor, what, aid, info
   where recipient is distinct from actor;
$$;
revoke all on function public.notify(uuid, uuid, text, bigint, text)
  from public, anon, authenticated;

-- Pedidos e amizades aceitas
create or replace function public.notify_on_friendship()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    perform public.notify(new.addressee, new.requester, 'friend_request', null, null);
  elsif new.status = 'accepted'
        and (tg_op = 'INSERT' or old.status is distinct from 'accepted') then
    perform public.notify(new.requester, new.addressee, 'friend_accepted', null, null);
    -- O pedido atendido não precisa mais ficar como "novo".
    update public.notifications set read = true
     where user_id = new.addressee and actor_id = new.requester
       and kind = 'friend_request';
  end if;
  return new;
end;
$$;

drop trigger if exists friendships_notify on public.friendships;
create trigger friendships_notify
  after insert or update of status on public.friendships
  for each row execute function public.notify_on_friendship();

-- Reações
create or replace function public.notify_on_reaction()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  perform public.notify(
    (select user_id from public.activities where id = new.activity_id),
    new.user_id, 'reaction', new.activity_id, new.reaction);
  return new;
end;
$$;

drop trigger if exists reactions_notify on public.activity_reactions;
create trigger reactions_notify
  after insert on public.activity_reactions
  for each row execute function public.notify_on_reaction();

-- Comentários: avisa o dono da atividade e quem já comentou nela.
create or replace function public.notify_on_comment()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  owner uuid;
  other uuid;
  snippet text := left(new.body, 80);
begin
  select user_id into owner from public.activities where id = new.activity_id;
  perform public.notify(owner, new.user_id, 'comment', new.activity_id, snippet);
  for other in
    select distinct c.user_id from public.activity_comments c
     where c.activity_id = new.activity_id
       and c.user_id not in (owner, new.user_id)
  loop
    perform public.notify(other, new.user_id, 'comment', new.activity_id, snippet);
  end loop;
  return new;
end;
$$;

drop trigger if exists comments_notify on public.activity_comments;
create trigger comments_notify
  after insert on public.activity_comments
  for each row execute function public.notify_on_comment();

-- Tempo real: o app é avisado na hora quando chega notificação nova.
do $$
begin
  alter publication supabase_realtime add table public.notifications;
exception when duplicate_object then null;
end $$;

-- ---------------------------------------------------------------------
-- Leitura pronta para o app (com autor, reações e nº de comentários)
-- ---------------------------------------------------------------------
create or replace function public.profile_card(uid uuid)
returns jsonb language sql stable security definer set search_path = public
as $$
  select jsonb_build_object(
    'id', p.id, 'username', p.username, 'name', p.name,
    'avatar_url', p.avatar_url, 'border_color', p.border_color,
    'border_item', p.border_item, 'badge_item', p.badge_item)
  from public.profiles p where p.id = uid;
$$;

drop function if exists public.activity_feed(timestamptz, integer, bigint);
create or replace function public.activity_feed(
  before timestamptz default null,
  lim integer default 20,
  only_id bigint default null)
returns table (
  id bigint, user_id uuid, kind text, game_title text, cover_url text,
  platform text, rating smallint, created_at timestamptz,
  author jsonb, reactions jsonb, my_reactions text[], comment_count integer)
language sql stable security definer set search_path = public
as $$
  select a.id, a.user_id, a.kind, a.game_title, a.cover_url, a.platform,
         a.rating, a.created_at,
         public.profile_card(a.user_id),
         coalesce((select jsonb_object_agg(x.reaction, x.n) from (
                     select r.reaction, count(*) as n
                       from public.activity_reactions r
                      where r.activity_id = a.id group by r.reaction) x),
                  '{}'::jsonb),
         coalesce((select array_agg(r.reaction) from public.activity_reactions r
                    where r.activity_id = a.id and r.user_id = auth.uid()),
                  '{}'::text[]),
         (select count(*)::int from public.activity_comments c
           where c.activity_id = a.id)
    from public.activities a
   where (a.user_id = auth.uid() or public.are_friends(auth.uid(), a.user_id))
     and (before is null or a.created_at < before)
     and (only_id is null or a.id = only_id)
   order by a.created_at desc
   limit least(greatest(lim, 1), 50);
$$;

drop function if exists public.activity_comment_list(bigint);
create or replace function public.activity_comment_list(aid bigint)
returns table (id bigint, user_id uuid, body text, created_at timestamptz, author jsonb)
language sql stable security definer set search_path = public
as $$
  select c.id, c.user_id, c.body, c.created_at, public.profile_card(c.user_id)
    from public.activity_comments c
   where c.activity_id = aid and public.can_see_activity(aid)
   order by c.created_at;
$$;

drop function if exists public.my_notifications(integer);
create or replace function public.my_notifications(lim integer default 50)
returns table (
  id bigint, kind text, activity_id bigint, detail text, read boolean,
  created_at timestamptz, actor jsonb, game_title text)
language sql stable security definer set search_path = public
as $$
  select n.id, n.kind, n.activity_id, n.detail, n.read, n.created_at,
         public.profile_card(n.actor_id), a.game_title
    from public.notifications n
    left join public.activities a on a.id = n.activity_id
   where n.user_id = auth.uid()
   order by n.created_at desc
   limit least(greatest(lim, 1), 100);
$$;

revoke all on function public.can_see_activity(bigint) from public, anon;
revoke all on function public.profile_card(uuid) from public, anon;
revoke all on function public.activity_feed(timestamptz, integer, bigint) from public, anon;
revoke all on function public.activity_comment_list(bigint) from public, anon;
revoke all on function public.my_notifications(integer) from public, anon;
grant execute on function public.can_see_activity(bigint) to authenticated;
grant execute on function public.profile_card(uuid) to authenticated;
grant execute on function public.activity_feed(timestamptz, integer, bigint) to authenticated;
grant execute on function public.activity_comment_list(bigint) to authenticated;
grant execute on function public.my_notifications(integer) to authenticated;
