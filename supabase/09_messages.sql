-- =====================================================================
-- Ominko — mensagens entre amigos (chat 1 a 1)
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Precisa do passo 3 (amigos). Pode rodar mais de uma vez.
--
-- Regras:
--   - Só dá para mandar mensagem para quem é amigo.
--   - Cada pessoa só vê as conversas em que participa.
--   - Ninguém edita nem apaga mensagem (por enquanto).
-- =====================================================================

create table if not exists public.messages (
  id         bigint generated always as identity primary key,
  sender     uuid not null references auth.users (id) on delete cascade,
  recipient  uuid not null references auth.users (id) on delete cascade,
  body       text not null check (char_length(btrim(body)) between 1 and 2000),
  created_at timestamptz not null default now(),
  read_at    timestamptz,
  check (sender <> recipient)
);

-- Conversa entre duas pessoas, da mais nova para a mais antiga.
create index if not exists messages_pair_idx
  on public.messages (least(sender, recipient), greatest(sender, recipient),
                      created_at desc);
create index if not exists messages_unread_idx
  on public.messages (recipient, sender) where read_at is null;

alter table public.messages enable row level security;

drop policy if exists "ver as proprias mensagens" on public.messages;
create policy "ver as proprias mensagens"
  on public.messages for select to authenticated
  using (auth.uid() in (sender, recipient));

drop policy if exists "mandar mensagem para amigo" on public.messages;
create policy "mandar mensagem para amigo"
  on public.messages for insert to authenticated
  with check (sender = auth.uid()
              and public.are_friends(sender, recipient));

grant select, insert on public.messages to authenticated;
-- Marcar como lida: só pela função abaixo.

-- ---------------------------------------------------------------------
-- Lista de conversas: última mensagem com cada pessoa + não lidas.
-- ---------------------------------------------------------------------
create or replace function public.my_conversations()
returns table (
  other       uuid,
  last_body   text,
  last_sender uuid,
  last_at     timestamptz,
  unread      integer
)
language sql stable security definer set search_path = public
as $$
  with mine as (
    select case when m.sender = auth.uid() then m.recipient else m.sender end
             as other_id,
           m.*
      from public.messages m
     where auth.uid() in (m.sender, m.recipient)
  ),
  last as (
    select distinct on (other_id) other_id, body, sender, created_at
      from mine
     order by other_id, created_at desc
  )
  select l.other_id, l.body, l.sender, l.created_at,
         (select count(*)::int from mine x
           where x.other_id = l.other_id
             and x.recipient = auth.uid()
             and x.read_at is null)
    from last l
   order by l.created_at desc;
$$;

-- Marca como lidas as mensagens que [other] me mandou.
create or replace function public.mark_chat_read(other uuid)
returns void
language sql security definer set search_path = public
as $$
  update public.messages set read_at = now()
   where recipient = auth.uid() and sender = other and read_at is null;
$$;

revoke all on function public.my_conversations() from public, anon;
revoke all on function public.mark_chat_read(uuid) from public, anon;
grant execute on function public.my_conversations() to authenticated;
grant execute on function public.mark_chat_read(uuid) to authenticated;

-- Tempo real: mensagem nova chega na hora.
do $$
begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
end $$;
