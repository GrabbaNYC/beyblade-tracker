-- ============================================================
-- Beyblade Tracker — Supabase Schema
-- Run this in the Supabase SQL editor (Dashboard > SQL Editor)
-- ============================================================

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- ============================================================
-- PROFILES
-- ============================================================
create table profiles (
  id          uuid references auth.users on delete cascade primary key,
  username    text unique not null,
  avatar_url  text,
  created_at  timestamptz default now() not null
);

-- Auto-create profile on new user signup
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, username)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1))
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure handle_new_user();

-- ============================================================
-- COMBOS (Beyblade X: Blade + Ratchet + Bit)
-- ============================================================
create table combos (
  id          uuid default uuid_generate_v4() primary key,
  user_id     uuid references profiles(id) on delete cascade not null,
  name        text not null,
  blade       text not null,
  ratchet     text not null,
  bit         text not null,
  notes       text,
  is_public   boolean default false not null,
  created_at  timestamptz default now() not null,
  updated_at  timestamptz default now() not null
);

-- ============================================================
-- SESSIONS (BLE connection sessions)
-- ============================================================
create table sessions (
  id          uuid default uuid_generate_v4() primary key,
  user_id     uuid references profiles(id) on delete cascade not null,
  combo_id    uuid references combos(id) on delete set null,
  started_at  timestamptz default now() not null,
  ended_at    timestamptz
);

-- ============================================================
-- LAUNCHES (individual launch events from BX-09)
-- ============================================================
create table launches (
  id              uuid default uuid_generate_v4() primary key,
  session_id      uuid references sessions(id) on delete cascade not null,
  user_id         uuid references profiles(id) on delete cascade not null,
  combo_id        uuid references combos(id) on delete set null,
  launch_power    integer not null,
  spin_time_ms    integer,   -- null until user stops the timer
  launched_at     timestamptz default now() not null
);

-- ============================================================
-- MATCHES
-- ============================================================
create table matches (
  id                  uuid default uuid_generate_v4() primary key,
  user_id             uuid references profiles(id) on delete cascade not null,
  my_combo_id         uuid references combos(id) on delete set null,
  opponent_combo_name text,   -- free text — opponent may not use the app
  opponent_blade      text,
  opponent_ratchet    text,
  opponent_bit        text,
  my_launch_power     integer,
  my_spin_time_ms     integer,
  result              text check (result in ('win', 'loss', 'draw')) not null,
  match_date          date default current_date not null,
  notes               text,
  created_at          timestamptz default now() not null
);

-- ============================================================
-- TOURNAMENTS (scraped from WBO and other sources)
-- ============================================================
create table tournaments (
  id          uuid default uuid_generate_v4() primary key,
  name        text not null,
  event_date  date,
  location    text,
  source_url  text unique,
  scraped_at  timestamptz default now() not null
);

-- ============================================================
-- TOURNAMENT RESULTS (top combos per tournament)
-- ============================================================
create table tournament_results (
  id              uuid default uuid_generate_v4() primary key,
  tournament_id   uuid references tournaments(id) on delete cascade not null,
  place           integer,
  player_name     text,
  blade           text,
  ratchet         text,
  bit             text,
  combo_label     text,   -- raw string if parts can't be parsed
  created_at      timestamptz default now() not null
);

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
alter table profiles          enable row level security;
alter table combos            enable row level security;
alter table sessions          enable row level security;
alter table launches          enable row level security;
alter table matches           enable row level security;
alter table tournaments       enable row level security;
alter table tournament_results enable row level security;

-- Profiles: users read their own; public usernames visible to all
create policy "profiles: own read/write"
  on profiles for all using (auth.uid() = id);

-- Combos: own + public read
create policy "combos: own all"
  on combos for all using (auth.uid() = user_id);
create policy "combos: public read"
  on combos for select using (is_public = true);

-- Sessions: own only
create policy "sessions: own all"
  on sessions for all using (auth.uid() = user_id);

-- Launches: own only
create policy "launches: own all"
  on launches for all using (auth.uid() = user_id);

-- Matches: own only
create policy "matches: own all"
  on matches for all using (auth.uid() = user_id);

-- Tournaments: public read, scraper writes via service role
create policy "tournaments: public read"
  on tournaments for select using (true);

create policy "tournament_results: public read"
  on tournament_results for select using (true);

-- ============================================================
-- USEFUL VIEWS
-- ============================================================

-- Combo performance summary
create or replace view combo_stats as
select
  c.id as combo_id,
  c.user_id,
  c.name,
  c.blade,
  c.ratchet,
  c.bit,
  count(l.id)                            as total_launches,
  round(avg(l.launch_power))             as avg_launch_power,
  max(l.launch_power)                    as max_launch_power,
  round(avg(l.spin_time_ms) / 1000.0, 1) as avg_spin_time_s,
  max(l.spin_time_ms / 1000.0)           as max_spin_time_s,
  count(m.id)                            as total_matches,
  count(m.id) filter (where m.result = 'win')  as wins,
  count(m.id) filter (where m.result = 'loss') as losses,
  count(m.id) filter (where m.result = 'draw') as draws
from combos c
left join launches l on l.combo_id = c.id
left join matches  m on m.my_combo_id = c.id
group by c.id;

-- Meta: most used winning combos across tournaments
create or replace view meta_tier as
select
  blade,
  ratchet,
  bit,
  count(*) as appearances,
  min(place) as best_place,
  round(avg(place), 1) as avg_place
from tournament_results
where place is not null
group by blade, ratchet, bit
order by appearances desc, avg_place asc;
