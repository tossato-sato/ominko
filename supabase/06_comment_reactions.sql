-- =====================================================================
-- Ominko — Passo 5b: reações em comentários
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa do 05_feed.sql. Pode rodar mais de uma vez.
-- =====================================================================

create table if not exists public.comment_reactions (
  comment_id bigint not null references public.activity_comments (id) on delete cascade,
  user_id    uuid not null default auth.uid()
             references auth.users (id) on delete cascade,
  reaction   text not null check (reaction in ('like', 'fire', 'love', 'haha', 'cry')),
  created_at timestamptz not null default now(),
  primary key (comment_id, user_id, reaction)
);

-- Quem pode ver o comentário (e reagir a ele).
create or replace function public.can_see_comment(cid bigint)
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.activity_comments c
     where c.id = cid and public.can_see_activity(c.activity_id)
  );
$$;

alter table public.comment_reactions enable row level security;

drop policy if exists "ver reacoes de comentarios" on public.comment_reactions;
create policy "ver reacoes de comentarios"
  on public.comment_reactions for select to authenticated
  using (public.can_see_comment(comment_id));

drop policy if exists "reagir a comentario" on public.comment_reactions;
create policy "reagir a comentario"
  on public.comment_reactions for insert to authenticated
  with check (user_id = auth.uid() and public.can_see_comment(comment_id));

drop policy if exists "tirar reacao de comentario" on public.comment_reactions;
create policy "tirar reacao de comentario"
  on public.comment_reactions for delete to authenticated
  using (user_id = auth.uid());

grant select, insert, delete on public.comment_reactions to authenticated;

-- Notificação para quem escreveu o comentário.
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check
  check (kind in ('friend_request', 'friend_accepted', 'reaction', 'comment',
                  'comment_reaction'));

create or replace function public.notify_on_comment_reaction()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  c record;
begin
  select user_id, activity_id into c
    from public.activity_comments where id = new.comment_id;
  perform public.notify(c.user_id, new.user_id, 'comment_reaction',
                        c.activity_id, new.reaction);
  return new;
end;
$$;

drop trigger if exists comment_reactions_notify on public.comment_reactions;
create trigger comment_reactions_notify
  after insert on public.comment_reactions
  for each row execute function public.notify_on_comment_reaction();

-- Lista de comentários agora traz as reações de cada um.
drop function if exists public.activity_comment_list(bigint);
create or replace function public.activity_comment_list(aid bigint)
returns table (
  id bigint, user_id uuid, body text, created_at timestamptz, author jsonb,
  reactions jsonb, my_reactions text[])
language sql stable security definer set search_path = public
as $$
  select c.id, c.user_id, c.body, c.created_at, public.profile_card(c.user_id),
         coalesce((select jsonb_object_agg(x.reaction, x.n) from (
                     select r.reaction, count(*) as n
                       from public.comment_reactions r
                      where r.comment_id = c.id group by r.reaction) x),
                  '{}'::jsonb),
         coalesce((select array_agg(r.reaction) from public.comment_reactions r
                    where r.comment_id = c.id and r.user_id = auth.uid()),
                  '{}'::text[])
    from public.activity_comments c
   where c.activity_id = aid and public.can_see_activity(aid)
   order by c.created_at;
$$;

revoke all on function public.can_see_comment(bigint) from public, anon;
revoke all on function public.activity_comment_list(bigint) from public, anon;
grant execute on function public.can_see_comment(bigint) to authenticated;
grant execute on function public.activity_comment_list(bigint) to authenticated;
