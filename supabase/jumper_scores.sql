-- Jumper shared leaderboard for imaginenation.site
-- Visitors can read the list and submit a score through submit_jumper_score().
-- Nobody using the public key can insert, change or delete rows directly.

create table if not exists public.jumper_scores (
  name text primary key
    check (char_length(name) between 1 and 16 and name !~ '[[:cntrl:]]'),
  best integer not null
    check (best > 0 and best <= 1000000),
  updated_at timestamptz not null default now()
);

alter table public.jumper_scores enable row level security;

drop policy if exists "Anyone can read Jumper scores" on public.jumper_scores;
create policy "Anyone can read Jumper scores"
  on public.jumper_scores for select
  to anon, authenticated
  using (true);

revoke all on public.jumper_scores from anon, authenticated;
grant select on public.jumper_scores to anon, authenticated;

-- Only way to write: keeps a player's best, only ever raises it, enforces limits.
create or replace function public.submit_jumper_score(p_name text, p_score integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  n text := btrim(p_name);
begin
  if n is null or char_length(n) < 1 or char_length(n) > 16 or n ~ '[[:cntrl:]]' then
    raise exception 'Invalid name';
  end if;
  if p_score is null or p_score <= 0 or p_score > 1000000 then
    raise exception 'Invalid score';
  end if;
  insert into public.jumper_scores as s (name, best)
  values (n, p_score)
  on conflict (name) do update
    set best = excluded.best, updated_at = now()
    where excluded.best > s.best;
end;
$$;

revoke all on function public.submit_jumper_score(text, integer) from public, anon, authenticated;
grant execute on function public.submit_jumper_score(text, integer) to anon, authenticated;
