-- =====================================================================
-- Ominko — Passo 3: amigos
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa dos passos 1 e 2 já aplicados. Pode rodar mais de uma vez.
-- =====================================================================

-- Uma linha por par de pessoas. Quem pediu = requester.
create table if not exists public.friendships (
  requester  uuid not null references auth.users (id) on delete cascade,
  addressee  uuid not null references auth.users (id) on delete cascade,
  status     text not null default 'pending'
             check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  primary key (requester, addressee),
  check (requester <> addressee)
);

-- Impede dois registros para o mesmo par (A->B e B->A).
create unique index if not exists friendships_pair_idx
  on public.friendships (least(requester, addressee),
                         greatest(requester, addressee));

alter table public.friendships enable row level security;

-- Cada um vê só as amizades/pedidos em que participa.
drop policy if exists "ver as proprias amizades" on public.friendships;
create policy "ver as proprias amizades"
  on public.friendships for select to authenticated
  using (auth.uid() in (requester, addressee));

-- Gravação só pelas funções abaixo (que validam tudo).
grant select on public.friendships to authenticated;

-- ---------------------------------------------------------------------
-- São amigos?
-- ---------------------------------------------------------------------
create or replace function public.are_friends(a uuid, b uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.friendships
    where status = 'accepted'
      and ((requester = a and addressee = b)
        or (requester = b and addressee = a))
  );
$$;

-- ---------------------------------------------------------------------
-- Enviar pedido. Se a outra pessoa já tinha pedido, vira amizade.
-- ---------------------------------------------------------------------
create or replace function public.send_friend_request(target uuid)
returns text
language plpgsql security definer set search_path = public
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then raise exception 'not authenticated'; end if;
  if target = me then raise exception 'cannot befriend yourself'; end if;

  update public.friendships set status = 'accepted'
   where requester = target and addressee = me and status = 'pending';
  if found then return 'accepted'; end if;

  insert into public.friendships (requester, addressee)
  values (me, target)
  on conflict do nothing;
  return 'pending';
end;
$$;

-- ---------------------------------------------------------------------
-- Aceitar um pedido recebido.
-- ---------------------------------------------------------------------
create or replace function public.accept_friend_request(other uuid)
returns void
language sql security definer set search_path = public
as $$
  update public.friendships set status = 'accepted'
   where requester = other and addressee = auth.uid() and status = 'pending';
$$;

-- ---------------------------------------------------------------------
-- Recusar, cancelar pedido ou desfazer amizade (qualquer lado).
-- ---------------------------------------------------------------------
create or replace function public.remove_friend(other uuid)
returns void
language sql security definer set search_path = public
as $$
  delete from public.friendships
   where (requester = auth.uid() and addressee = other)
      or (requester = other and addressee = auth.uid());
$$;

revoke all on function public.are_friends(uuid, uuid) from public, anon;
revoke all on function public.send_friend_request(uuid) from public, anon;
revoke all on function public.accept_friend_request(uuid) from public, anon;
revoke all on function public.remove_friend(uuid) from public, anon;
grant execute on function public.are_friends(uuid, uuid) to authenticated;
grant execute on function public.send_friend_request(uuid) to authenticated;
grant execute on function public.accept_friend_request(uuid) to authenticated;
grant execute on function public.remove_friend(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Amigos podem ver os jogos uns dos outros (só leitura).
-- ---------------------------------------------------------------------
drop policy if exists "amigos veem os jogos" on public.games;
create policy "amigos veem os jogos"
  on public.games for select to authenticated
  using (public.are_friends(auth.uid(), user_id));
