-- MY LIFE OS - PostgreSQL / Supabase Cloud Sync Schema
create extension if not exists "pgcrypto";

create table if not exists public.schedule_templates (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  template_type text not null,
  description text not null default '',
  is_system_default boolean not null default false,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1
);

create table if not exists public.daily_schedule_blocks (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  schedule_date date not null,
  template_id uuid,
  source_block_id uuid,
  title text not null,
  category text not null,
  start_minutes integer not null,
  end_minutes integer not null,
  status text not null default 'pending',
  completed_at timestamptz,
  is_fixed_mode boolean not null default true,
  reminder_enabled boolean not null default true,
  reminder_lead_minutes integer not null default 5,
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1
);

create table if not exists public.habits (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  category text not null,
  description text not null default '',
  target_days_per_week integer not null default 7,
  linked_start_minutes integer,
  sort_order integer not null default 0,
  is_default boolean not null default false,
  is_archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1
);

create table if not exists public.habit_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  log_date date not null,
  is_completed boolean not null default false,
  completed_at timestamptz,
  note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1,
  unique (user_id, habit_id, log_date)
);

create table if not exists public.trading_challenges (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  strategy_name text not null,
  instrument text not null,
  timeframe text not null,
  start_date timestamptz not null,
  target_trade_count integer not null default 100,
  allow_mixed_strategies boolean not null default false,
  status text not null default 'active',
  notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1
);

create table if not exists public.trades (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  challenge_id uuid references public.trading_challenges(id) on delete set null,
  trade_number integer not null,
  trade_date timestamptz not null,
  instrument text not null,
  session text not null,
  strategy text not null,
  higher_timeframe_bias text not null,
  higher_timeframe_poi text not null,
  entry_price double precision not null,
  stop_loss double precision not null,
  take_profit double precision not null,
  planned_rr double precision not null,
  outcome text not null,
  realized_r double precision not null default 0.0,
  entry_notes text not null default '',
  exit_notes text not null default '',
  mistakes text not null default '',
  lessons text not null default '',
  screenshot_paths_json jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1
);

create table if not exists public.daily_journals (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  journal_date date not null,
  completed_tasks_summary text not null default '',
  incomplete_tasks_summary text not null default '',
  major_achievements text not null default '',
  trading_lessons text not null default '',
  study_progress_notes text not null default '',
  mistakes text not null default '',
  distractions text not null default '',
  energy_rating integer not null default 3,
  mood_rating integer not null default 3,
  tomorrow_priorities text not null default '',
  daily_review_reflection text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  device_id text not null default 'cloud',
  version integer not null default 1,
  unique (user_id, journal_date)
);
