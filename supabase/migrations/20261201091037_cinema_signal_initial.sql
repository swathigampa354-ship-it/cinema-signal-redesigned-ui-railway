create extension if not exists pgcrypto;
create table public.alerts (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 movie text not null check (char_length(trim(movie)) between 1 and 160),
 country text not null check (char_length(trim(country)) between 1 and 100),
 region text not null default '' check (char_length(region) <= 100),
 city text not null check (char_length(trim(city)) between 1 and 100),
 postal_code text not null default '' check (char_length(postal_code) <= 30),
 radius_km integer not null default 25 check (radius_km between 1 and 250),
 theatres text not null default '' check (char_length(theatres) <= 300),
 formats text not null default 'Any format' check (char_length(formats) <= 100),
 notes text not null default '' check (char_length(notes) <= 500),
 paused boolean not null default false,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index alerts_user_idx on public.alerts(user_id, created_at desc);
alter table public.alerts enable row level security;
create policy alerts_select_own on public.alerts for select to authenticated using ((select auth.uid()) = user_id);
create policy alerts_insert_own on public.alerts for insert to authenticated with check ((select auth.uid()) = user_id);
create policy alerts_update_own on public.alerts for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy alerts_delete_own on public.alerts for delete to authenticated using ((select auth.uid()) = user_id);
create function public.touch_alert_updated_at() returns trigger language plpgsql set search_path = '' as $$ begin new.updated_at = now(); return new; end $$;
create trigger touch_alert_updated_at before update on public.alerts for each row execute function public.touch_alert_updated_at();
create table public.monitor_targets (id uuid primary key default gen_random_uuid(), source_key text unique not null, status text not null default 'disabled' check (status in ('disabled','healthy','degraded')), last_checked_at timestamptz, created_at timestamptz not null default now());
alter table public.monitor_targets enable row level security;
create table public.notification_events (id uuid primary key default gen_random_uuid(), alert_id uuid not null references public.alerts(id) on delete cascade, kind text not null, delivered_at timestamptz, created_at timestamptz not null default now());
alter table public.notification_events enable row level security;
create policy events_select_own on public.notification_events for select to authenticated using (exists (select 1 from public.alerts a where a.id = alert_id and a.user_id = (select auth.uid())));
