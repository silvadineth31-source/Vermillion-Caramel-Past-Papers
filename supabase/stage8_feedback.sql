-- Reviews and feedback (applied). Anyone can send; only approved reviews are public.
-- To approve a review: Supabase > Table Editor > feedback > tick "approved".
create table if not exists public.feedback(
  id bigint generated always as identity primary key,
  kind text not null check (kind in ('review','idea','problem')),
  rating smallint check (rating between 1 and 5),
  name text check (name is null or char_length(name) between 1 and 40),
  message text not null check (char_length(btrim(message)) between 3 and 1000),
  approved boolean not null default false,
  created_at timestamptz not null default now(),
  check (kind <> 'review' or rating is not null)
);
alter table public.feedback enable row level security;
revoke all on public.feedback from anon, authenticated, public;
grant insert (kind, rating, name, message) on public.feedback to anon, authenticated;
grant select (id, kind, rating, name, message, created_at, approved) on public.feedback to anon, authenticated;
create policy "anyone can send" on public.feedback for insert to anon, authenticated with check (approved = false);
create policy "approved reviews are public" on public.feedback for select to anon, authenticated using (kind = 'review' and approved);
-- flood guard trigger: refuses new rows past 120 an hour, forces approved=false
