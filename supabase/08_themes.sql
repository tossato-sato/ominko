-- =====================================================================
-- Ominko — temas na loja (troca as cores do app inteiro)
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa do passo 4 (pontos). Pode rodar mais de uma vez.
-- =====================================================================

-- Novo tipo de item: 'theme'.
alter table public.shop_items drop constraint if exists shop_items_kind_check;
alter table public.shop_items
  add constraint shop_items_kind_check
  check (kind in ('border', 'accent', 'badge', 'frame', 'theme'));

insert into public.shop_items (id, kind, name, price, sort) values
  ('theme_playstation', 'theme', 'PlayStation',   500, 1),
  ('theme_xbox',        'theme', 'Xbox',          500, 2),
  ('theme_aero',        'theme', 'Frutiger Aero', 500, 3),
  ('theme_n64',         'theme', 'Nintendo 64',   500, 4)
on conflict (id) do update
  set kind = excluded.kind, name = excluded.name,
      price = excluded.price, sort = excluded.sort;

-- Tema equipado fica no perfil.
alter table public.profiles add column if not exists theme_item text;

-- Só dá para equipar o que comprou (agora incluindo temas).
create or replace function public.check_equipped_items()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  col text;
  val text;
  kinds constant text[] := array['border', 'accent', 'badge', 'frame', 'theme'];
begin
  foreach col in array kinds loop
    val := case col
      when 'border' then new.border_item
      when 'accent' then new.accent_item
      when 'badge'  then new.badge_item
      when 'frame'  then new.frame_item
      when 'theme'  then new.theme_item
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
  before insert or update of border_item, accent_item, badge_item, frame_item, theme_item
  on public.profiles
  for each row execute function public.check_equipped_items();
