-- =====================================================================
-- Ominko — Passo 4: pontos e loja de personalizações
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa dos passos 1, 2 e 3. Pode rodar mais de uma vez.
--
-- Regras (tudo calculado aqui no servidor; o app só lê):
--   +5   cadastrar um jogo        (até 10 por dia)
--   +50  zerar um jogo            (uma vez por jogo, até 5 por dia)
--   +20  nova amizade aceita      (uma vez por pessoa, para os dois)
--   +10  entrar no app            (uma vez por dia)
-- =====================================================================

-- ---------------------------------------------------------------------
-- Extrato: cada ganho/gasto é uma linha. O saldo é a soma.
-- (user_id, reason, ref) único = o mesmo evento nunca conta duas vezes.
-- ---------------------------------------------------------------------
create table if not exists public.points_ledger (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  amount     integer not null,
  reason     text not null,   -- game_added, game_finished, friend, daily, purchase
  ref        text not null,   -- id do jogo / da pessoa / data / item
  created_at timestamptz not null default now(),
  unique (user_id, reason, ref)
);

create index if not exists points_ledger_user_idx
  on public.points_ledger (user_id, created_at desc);

alter table public.points_ledger enable row level security;

drop policy if exists "ver o proprio extrato" on public.points_ledger;
create policy "ver o proprio extrato"
  on public.points_ledger for select to authenticated
  using (user_id = auth.uid());

grant select on public.points_ledger to authenticated;  -- gravação só aqui dentro

-- Dia "de hoje" no horário de Brasília.
create or replace function public.points_today()
returns date language sql stable
as $$ select (now() at time zone 'America/Sao_Paulo')::date; $$;

-- Quantas vezes [reason] já rendeu pontos hoje.
create or replace function public.points_count_today(uid uuid, why text)
returns integer language sql stable security definer set search_path = public
as $$
  select count(*)::int from public.points_ledger
   where user_id = uid and reason = why
     and (created_at at time zone 'America/Sao_Paulo')::date = public.points_today();
$$;

create or replace function public.award_points(
  uid uuid, why text, what text, pts integer)
returns void language sql security definer set search_path = public
as $$
  insert into public.points_ledger (user_id, amount, reason, ref)
  values (uid, pts, why, what)
  on conflict do nothing;
$$;

revoke all on function public.points_count_today(uuid, text) from public, anon, authenticated;
revoke all on function public.award_points(uuid, text, text, integer) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- Gatilhos: jogos
-- ---------------------------------------------------------------------
create or replace function public.points_on_game()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'INSERT'
     and public.points_count_today(new.user_id, 'game_added') < 10 then
    perform public.award_points(new.user_id, 'game_added', new.id, 5);
  end if;

  if new.status = 'finished'
     and (tg_op = 'INSERT' or old.status is distinct from 'finished')
     and public.points_count_today(new.user_id, 'game_finished') < 5 then
    perform public.award_points(new.user_id, 'game_finished', new.id, 50);
  end if;
  return new;
end;
$$;

drop trigger if exists games_points on public.games;
create trigger games_points
  after insert or update of status on public.games
  for each row execute function public.points_on_game();

-- ---------------------------------------------------------------------
-- Gatilhos: amizades
-- ---------------------------------------------------------------------
create or replace function public.points_on_friendship()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  if new.status = 'accepted'
     and (tg_op = 'INSERT' or old.status is distinct from 'accepted') then
    perform public.award_points(new.requester, 'friend', new.addressee::text, 20);
    perform public.award_points(new.addressee, 'friend', new.requester::text, 20);
  end if;
  return new;
end;
$$;

drop trigger if exists friendships_points on public.friendships;
create trigger friendships_points
  after insert or update of status on public.friendships
  for each row execute function public.points_on_friendship();

-- ---------------------------------------------------------------------
-- Entrar no app: +10 uma vez por dia. Devolve os pontos ganhos (0 ou 10).
-- ---------------------------------------------------------------------
create or replace function public.daily_checkin()
returns integer language plpgsql security definer set search_path = public
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then raise exception 'not authenticated'; end if;
  insert into public.points_ledger (user_id, amount, reason, ref)
  values (me, 10, 'daily', public.points_today()::text)
  on conflict do nothing;
  if found then return 10; end if;
  return 0;
end;
$$;

create or replace function public.my_points()
returns integer language sql stable security definer set search_path = public
as $$
  select coalesce(sum(amount), 0)::int from public.points_ledger
   where user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------
-- Loja
-- ---------------------------------------------------------------------
create table if not exists public.shop_items (
  id    text primary key,
  kind  text not null check (kind in ('border', 'accent', 'badge', 'frame')),
  name  text not null,
  price integer not null check (price > 0),
  sort  integer not null default 0
);

alter table public.shop_items enable row level security;
drop policy if exists "loja visivel" on public.shop_items;
create policy "loja visivel"
  on public.shop_items for select to authenticated using (true);
grant select on public.shop_items to authenticated;

insert into public.shop_items (id, kind, name, price, sort) values
  ('border_sunset',   'border', 'Pôr do sol',          100, 1),
  ('border_ocean',    'border', 'Oceano',              100, 2),
  ('border_aurora',   'border', 'Aurora',              150, 3),
  ('border_gold',     'border', 'Ouro',                200, 4),
  ('border_rainbow',  'border', 'Arco-íris',           300, 5),
  ('accent_blue',     'accent', 'Azul',                150, 1),
  ('accent_green',    'accent', 'Verde',               150, 2),
  ('accent_purple',   'accent', 'Roxo',                150, 3),
  ('accent_orange',   'accent', 'Laranja',             150, 4),
  ('accent_teal',     'accent', 'Calopsita',           150, 5),
  ('badge_cockatiel', 'badge',  'Calopsita',           100, 1),
  ('badge_controller','badge',  'Gamer raiz',          100, 2),
  ('badge_trophy',    'badge',  'Caçador de troféus',  150, 3),
  ('badge_star',      'badge',  'Estrela',             200, 4),
  ('badge_fire',      'badge',  'Em chamas',           250, 5),
  ('frame_neon',      'frame',  'Neon',                200, 1),
  ('frame_ice',       'frame',  'Gelo',                200, 2),
  ('frame_gold',      'frame',  'Moldura de ouro',     250, 3)
on conflict (id) do update
  set kind = excluded.kind, name = excluded.name,
      price = excluded.price, sort = excluded.sort;

create table if not exists public.user_items (
  user_id     uuid not null references auth.users (id) on delete cascade,
  item_id     text not null references public.shop_items (id),
  acquired_at timestamptz not null default now(),
  primary key (user_id, item_id)
);

alter table public.user_items enable row level security;
drop policy if exists "ver os proprios itens" on public.user_items;
create policy "ver os proprios itens"
  on public.user_items for select to authenticated
  using (user_id = auth.uid());
grant select on public.user_items to authenticated;

-- Comprar: confere saldo e se já tem; desconta no extrato.
create or replace function public.buy_item(item text)
returns integer  -- saldo depois da compra
language plpgsql security definer set search_path = public
as $$
declare
  me uuid := auth.uid();
  cost integer;
  balance integer;
begin
  if me is null then raise exception 'not authenticated'; end if;
  -- Uma compra por vez por pessoa (evita gastar o mesmo saldo duas vezes).
  perform pg_advisory_xact_lock(hashtext('points:' || me::text));

  select price into cost from public.shop_items where id = item;
  if cost is null then raise exception 'item_not_found'; end if;
  if exists (select 1 from public.user_items
              where user_id = me and item_id = item) then
    raise exception 'already_owned';
  end if;

  select coalesce(sum(amount), 0) into balance
    from public.points_ledger where user_id = me;
  if balance < cost then raise exception 'not_enough_points'; end if;

  insert into public.user_items (user_id, item_id) values (me, item);
  insert into public.points_ledger (user_id, amount, reason, ref)
  values (me, -cost, 'purchase', item);
  return balance - cost;
end;
$$;

-- ---------------------------------------------------------------------
-- Itens equipados ficam no perfil (amigos veem).
-- ---------------------------------------------------------------------
alter table public.profiles add column if not exists border_item text;
alter table public.profiles add column if not exists accent_item text;
alter table public.profiles add column if not exists badge_item  text;
alter table public.profiles add column if not exists frame_item  text;

-- Só dá para equipar o que comprou (e do tipo certo).
create or replace function public.check_equipped_items()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  col text;
  val text;
  kinds constant text[] := array['border', 'accent', 'badge', 'frame'];
begin
  foreach col in array kinds loop
    val := case col
      when 'border' then new.border_item
      when 'accent' then new.accent_item
      when 'badge'  then new.badge_item
      when 'frame'  then new.frame_item
    end;
    if val is not null and not exists (
      select 1 from public.user_items ui
        join public.shop_items si on si.id = ui.item_id
       where ui.user_id = new.id and ui.item_id = val and si.kind = col
    ) then
      raise exception 'item_not_owned: %', val;
    end if;
  end loop;
  return new;
end;
$$;

drop trigger if exists profiles_check_items on public.profiles;
create trigger profiles_check_items
  before insert or update of border_item, accent_item, badge_item, frame_item
  on public.profiles
  for each row execute function public.check_equipped_items();

revoke all on function public.daily_checkin() from public, anon;
revoke all on function public.my_points() from public, anon;
revoke all on function public.buy_item(text) from public, anon;
grant execute on function public.daily_checkin() to authenticated;
grant execute on function public.my_points() to authenticated;
grant execute on function public.buy_item(text) to authenticated;

-- ---------------------------------------------------------------------
-- Pontos retroativos (uma vez): jogos e amizades que já existiam.
-- ---------------------------------------------------------------------
insert into public.points_ledger (user_id, amount, reason, ref)
select user_id, 5, 'game_added', id from public.games
on conflict do nothing;

insert into public.points_ledger (user_id, amount, reason, ref)
select user_id, 50, 'game_finished', id from public.games
 where status = 'finished'
on conflict do nothing;

insert into public.points_ledger (user_id, amount, reason, ref)
select requester, 20, 'friend', addressee::text from public.friendships
 where status = 'accepted'
union all
select addressee, 20, 'friend', requester::text from public.friendships
 where status = 'accepted'
on conflict do nothing;
