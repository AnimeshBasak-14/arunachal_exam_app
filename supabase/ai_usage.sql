-- Daily tutor question counter used by supabase/functions/ai-tutor.
-- Run once in the Supabase SQL editor (Dashboard -> SQL Editor -> New query).

create table if not exists public.ai_usage (
  uid   text not null,          -- Firebase user id
  day   date not null,          -- India date (the proxy computes it)
  count int  not null default 0,
  primary key (uid, day)
);

-- Nobody but the edge function (service role) may touch it.
alter table public.ai_usage enable row level security;

-- Adds one to today's count and returns the new total, in one atomic step.
create or replace function public.bump_ai_usage(p_uid text, p_day date)
returns int
language sql
security definer
set search_path = public
as $$
  insert into public.ai_usage (uid, day, count)
  values (p_uid, p_day, 1)
  on conflict (uid, day) do update set count = public.ai_usage.count + 1
  returning count;
$$;

revoke all on function public.bump_ai_usage(text, date) from public, anon, authenticated;
grant execute on function public.bump_ai_usage(text, date) to service_role;
