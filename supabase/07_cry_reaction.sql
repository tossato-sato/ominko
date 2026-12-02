-- =====================================================================
-- Ominko — nova reação: 😢 (cry)
-- Rode no Supabase: SQL Editor > New query > cole tudo > Run.
-- Pode rodar mais de uma vez.
-- =====================================================================

alter table public.activity_reactions
  drop constraint if exists activity_reactions_reaction_check;
alter table public.activity_reactions
  add constraint activity_reactions_reaction_check
  check (reaction in ('like', 'fire', 'love', 'haha', 'cry'));

alter table public.comment_reactions
  drop constraint if exists comment_reactions_reaction_check;
alter table public.comment_reactions
  add constraint comment_reactions_reaction_check
  check (reaction in ('like', 'fire', 'love', 'haha', 'cry'));
