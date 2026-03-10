create extension if not exists "pgcrypto";

create table if not exists public.user_profiles (
    id uuid primary key references auth.users (id) on delete cascade,
    display_name text not null,
    email text,
    auth_providers jsonb not null default '[]'::jsonb,
    menopause_phase text not null default 'peri_early',
    created_at timestamptz not null default timezone('utc', now()),
    updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.daily_logs (
    id text primary key,
    user_id uuid not null references auth.users (id) on delete cascade,
    local_date text not null,
    calorie_target double precision not null,
    notes text not null default '',
    updated_at timestamptz not null default timezone('utc', now()),
    unique (user_id, local_date)
);

create table if not exists public.meal_entries (
    id text primary key,
    user_id uuid not null references auth.users (id) on delete cascade,
    daily_log_id text not null references public.daily_logs (id) on delete cascade,
    local_date text not null,
    meal_type text not null,
    food_source text not null,
    food_name text not null,
    servings double precision not null,
    calories double precision not null,
    protein double precision not null,
    carbs double precision not null,
    fat double precision not null,
    fiber double precision not null,
    calcium double precision not null,
    vitamin_d double precision not null,
    is_phyto boolean not null default false,
    symbol text not null,
    tags jsonb not null default '[]'::jsonb,
    benefit text not null default '',
    created_at timestamptz not null default timezone('utc', now()),
    updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.symptom_entries (
    id text primary key,
    user_id uuid not null references auth.users (id) on delete cascade,
    daily_log_id text not null references public.daily_logs (id) on delete cascade,
    local_date text not null,
    type text not null,
    severity double precision not null,
    value double precision not null,
    timestamp timestamptz not null default timezone('utc', now()),
    updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.supplement_entries (
    id text primary key,
    user_id uuid not null references auth.users (id) on delete cascade,
    daily_log_id text not null references public.daily_logs (id) on delete cascade,
    local_date text not null,
    supplement_key text not null,
    taken boolean not null default false,
    timestamp timestamptz not null default timezone('utc', now()),
    updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.reminder_preferences (
    id text primary key,
    user_id uuid not null unique references auth.users (id) on delete cascade,
    enabled boolean not null default false,
    local_hour integer not null,
    local_minute integer not null,
    updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.subscription_entitlements (
    user_id uuid primary key references auth.users (id) on delete cascade,
    product_id text not null,
    status text not null,
    expires_at timestamptz,
    updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.sync_tombstones (
    id text primary key,
    table_name text not null,
    record_id text not null,
    user_id uuid not null references auth.users (id) on delete cascade,
    deleted_at timestamptz not null default timezone('utc', now())
);

create index if not exists daily_logs_user_id_idx on public.daily_logs (user_id, updated_at desc);
create index if not exists meal_entries_user_id_idx on public.meal_entries (user_id, updated_at desc);
create index if not exists symptom_entries_user_id_idx on public.symptom_entries (user_id, updated_at desc);
create index if not exists supplement_entries_user_id_idx on public.supplement_entries (user_id, updated_at desc);
create index if not exists sync_tombstones_user_id_idx on public.sync_tombstones (user_id, deleted_at desc);

alter table public.user_profiles enable row level security;
alter table public.daily_logs enable row level security;
alter table public.meal_entries enable row level security;
alter table public.symptom_entries enable row level security;
alter table public.supplement_entries enable row level security;
alter table public.reminder_preferences enable row level security;
alter table public.subscription_entitlements enable row level security;
alter table public.sync_tombstones enable row level security;

drop policy if exists "user_profiles_select_own" on public.user_profiles;
drop policy if exists "user_profiles_insert_own" on public.user_profiles;
drop policy if exists "user_profiles_update_own" on public.user_profiles;
drop policy if exists "daily_logs_select_own" on public.daily_logs;
drop policy if exists "daily_logs_insert_own" on public.daily_logs;
drop policy if exists "daily_logs_update_own" on public.daily_logs;
drop policy if exists "daily_logs_delete_own" on public.daily_logs;
drop policy if exists "meal_entries_select_own" on public.meal_entries;
drop policy if exists "meal_entries_insert_own" on public.meal_entries;
drop policy if exists "meal_entries_update_own" on public.meal_entries;
drop policy if exists "meal_entries_delete_own" on public.meal_entries;
drop policy if exists "symptom_entries_select_own" on public.symptom_entries;
drop policy if exists "symptom_entries_insert_own" on public.symptom_entries;
drop policy if exists "symptom_entries_update_own" on public.symptom_entries;
drop policy if exists "symptom_entries_delete_own" on public.symptom_entries;
drop policy if exists "supplement_entries_select_own" on public.supplement_entries;
drop policy if exists "supplement_entries_insert_own" on public.supplement_entries;
drop policy if exists "supplement_entries_update_own" on public.supplement_entries;
drop policy if exists "supplement_entries_delete_own" on public.supplement_entries;
drop policy if exists "reminder_preferences_select_own" on public.reminder_preferences;
drop policy if exists "reminder_preferences_insert_own" on public.reminder_preferences;
drop policy if exists "reminder_preferences_update_own" on public.reminder_preferences;
drop policy if exists "reminder_preferences_delete_own" on public.reminder_preferences;
drop policy if exists "subscription_entitlements_select_own" on public.subscription_entitlements;
drop policy if exists "subscription_entitlements_insert_own" on public.subscription_entitlements;
drop policy if exists "subscription_entitlements_update_own" on public.subscription_entitlements;
drop policy if exists "subscription_entitlements_delete_own" on public.subscription_entitlements;
drop policy if exists "sync_tombstones_select_own" on public.sync_tombstones;
drop policy if exists "sync_tombstones_insert_own" on public.sync_tombstones;
drop policy if exists "sync_tombstones_update_own" on public.sync_tombstones;
drop policy if exists "sync_tombstones_delete_own" on public.sync_tombstones;

create policy "user_profiles_select_own" on public.user_profiles
for select using (auth.uid() = id);

create policy "user_profiles_insert_own" on public.user_profiles
for insert with check (auth.uid() = id);

create policy "user_profiles_update_own" on public.user_profiles
for update using (auth.uid() = id) with check (auth.uid() = id);

create policy "daily_logs_select_own" on public.daily_logs
for select using (auth.uid() = user_id);

create policy "daily_logs_insert_own" on public.daily_logs
for insert with check (auth.uid() = user_id);

create policy "daily_logs_update_own" on public.daily_logs
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "daily_logs_delete_own" on public.daily_logs
for delete using (auth.uid() = user_id);

create policy "meal_entries_select_own" on public.meal_entries
for select using (auth.uid() = user_id);

create policy "meal_entries_insert_own" on public.meal_entries
for insert with check (auth.uid() = user_id);

create policy "meal_entries_update_own" on public.meal_entries
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "meal_entries_delete_own" on public.meal_entries
for delete using (auth.uid() = user_id);

create policy "symptom_entries_select_own" on public.symptom_entries
for select using (auth.uid() = user_id);

create policy "symptom_entries_insert_own" on public.symptom_entries
for insert with check (auth.uid() = user_id);

create policy "symptom_entries_update_own" on public.symptom_entries
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "symptom_entries_delete_own" on public.symptom_entries
for delete using (auth.uid() = user_id);

create policy "supplement_entries_select_own" on public.supplement_entries
for select using (auth.uid() = user_id);

create policy "supplement_entries_insert_own" on public.supplement_entries
for insert with check (auth.uid() = user_id);

create policy "supplement_entries_update_own" on public.supplement_entries
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "supplement_entries_delete_own" on public.supplement_entries
for delete using (auth.uid() = user_id);

create policy "reminder_preferences_select_own" on public.reminder_preferences
for select using (auth.uid() = user_id);

create policy "reminder_preferences_insert_own" on public.reminder_preferences
for insert with check (auth.uid() = user_id);

create policy "reminder_preferences_update_own" on public.reminder_preferences
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "reminder_preferences_delete_own" on public.reminder_preferences
for delete using (auth.uid() = user_id);

create policy "subscription_entitlements_select_own" on public.subscription_entitlements
for select using (auth.uid() = user_id);

create policy "subscription_entitlements_insert_own" on public.subscription_entitlements
for insert with check (auth.uid() = user_id);

create policy "subscription_entitlements_update_own" on public.subscription_entitlements
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "subscription_entitlements_delete_own" on public.subscription_entitlements
for delete using (auth.uid() = user_id);

create policy "sync_tombstones_select_own" on public.sync_tombstones
for select using (auth.uid() = user_id);

create policy "sync_tombstones_insert_own" on public.sync_tombstones
for insert with check (auth.uid() = user_id);

create policy "sync_tombstones_update_own" on public.sync_tombstones
for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "sync_tombstones_delete_own" on public.sync_tombstones
for delete using (auth.uid() = user_id);
