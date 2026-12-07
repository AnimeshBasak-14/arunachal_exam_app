-- Shared answers for the partner question-review site (GitHub Pages).
-- Run once: Supabase Dashboard -> SQL Editor -> New query -> paste -> Run.
--
-- Append-only: anyone with the site link can add an answer and read all answers,
-- but nobody can edit or delete rows through the API. The site shows the latest
-- row per (question, reviewer name); v = 'clear' withdraws an answer.
-- To close the review later: drop policy "Anyone adds review verdicts" on public.review_verdicts;

create table if not exists public.review_verdicts (
  id bigint generated always as identity primary key,
  qid text not null check (length(qid) between 1 and 200),
  reviewer text not null check (length(btrim(reviewer)) between 1 and 60),
  v text not null check (v in ('ok', 'key', 'issue', 'unsure', 'clear')),
  ans text not null default '' check (ans in ('', 'a', 'b', 'c', 'd')),
  note text not null default '' check (length(note) <= 2000),
  at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists review_verdicts_qid_idx on public.review_verdicts (qid);

alter table public.review_verdicts enable row level security;
drop policy if exists "Anyone reads review verdicts" on public.review_verdicts;
drop policy if exists "Anyone adds review verdicts" on public.review_verdicts;
create policy "Anyone reads review verdicts" on public.review_verdicts
  for select to anon, authenticated using (true);
create policy "Anyone adds review verdicts" on public.review_verdicts
  for insert to anon, authenticated with check (true);

revoke all on public.review_verdicts from anon, authenticated;
grant select, insert on public.review_verdicts to anon, authenticated;
