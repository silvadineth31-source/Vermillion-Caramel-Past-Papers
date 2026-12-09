-- Stage 5: per-paper cloud progress (already applied to project pljidyfnwnotcbejlkru)
create table public.paper_progress (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  paper_id text not null check (paper_id ~ '^[A-Za-z0-9._-]{1,40}$'),
  done boolean not null default false,
  saved boolean not null default false,
  attempts jsonb not null default '[]'::jsonb check (jsonb_typeof(attempts) = 'array' and jsonb_array_length(attempts) <= 200),
  pick text check (pick is null or char_length(pick) <= 40),
  updated_at timestamptz not null default now(),
  primary key (user_id, paper_id)
);
create table public.user_settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb check (jsonb_typeof(data) = 'object' and pg_column_size(data) < 20000),
  updated_at timestamptz not null default now()
);
-- RLS: each signed-in user can only read/write their own rows; anon has no access.
-- See the migration applied in Supabase for the full policy list.
