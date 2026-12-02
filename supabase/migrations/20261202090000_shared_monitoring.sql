-- Shared provider targets. A target represents one provider/movie/city/filter
-- combination and is checked once regardless of subscriber count.
create type public.monitor_state as enum ('UNKNOWN','ANNOUNCED','LISTED_NOT_ON_SALE','ON_SALE','LIMITED','SOLD_OUT','AVAILABLE_AGAIN','REMOVED','ERROR');

create table public.provider_targets (
  id uuid primary key default gen_random_uuid(),
  provider text not null check (provider in ('bookmyshow','district')),
  movie_key text not null,
  movie_title text not null,
  city text not null,
  theatre_filter text not null default '',
  format_filter text not null default 'Any format',
  state public.monitor_state not null default 'UNKNOWN',
  active boolean not null default true,
  interval_seconds integer not null default 300 check (interval_seconds between 60 and 86400),
  next_check_at timestamptz,
  last_checked_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (provider, movie_key, city, theatre_filter, format_filter)
);

alter table public.alerts add column provider text check (provider in ('bookmyshow','district'));
alter table public.alerts add column provider_movie_key text;
alter table public.alerts add column notification_email_enabled boolean not null default true;

create table public.target_alerts (
  target_id uuid not null references public.provider_targets(id) on delete cascade,
  alert_id uuid not null references public.alerts(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (target_id, alert_id)
);

create table public.showtime_observations (
  id uuid primary key default gen_random_uuid(),
  target_id uuid not null references public.provider_targets(id) on delete cascade,
  provider_show_id text not null,
  cinema_name text not null,
  show_date date,
  show_time text,
  format text not null default '',
  category text not null default '',
  price numeric,
  currency text not null default 'INR',
  availability text not null default 'UNKNOWN',
  official_booking_url text,
  observed_at timestamptz not null default now(),
  unique (target_id, provider_show_id, category, observed_at)
);

create table public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  alert_id uuid not null references public.alerts(id) on delete cascade,
  target_id uuid references public.provider_targets(id) on delete set null,
  channel text not null check (channel in ('email','telegram','web_push','in_app')),
  event_key text not null,
  status text not null check (status in ('queued','sent','failed','skipped')),
  provider_message_id text,
  error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  unique (alert_id, channel, event_key)
);

create index provider_targets_due_idx on public.provider_targets (next_check_at) where active;
create index observations_target_time_idx on public.showtime_observations (target_id, observed_at desc);
create index deliveries_alert_idx on public.notification_deliveries (alert_id, created_at desc);

alter table public.provider_targets enable row level security;
alter table public.target_alerts enable row level security;
alter table public.showtime_observations enable row level security;
alter table public.notification_deliveries enable row level security;

create policy target_alerts_select_own on public.target_alerts for select to authenticated using (
  exists (select 1 from public.alerts a where a.id = alert_id and a.user_id = (select auth.uid()))
);
create policy observations_select_own on public.showtime_observations for select to authenticated using (
  exists (select 1 from public.target_alerts ta join public.alerts a on a.id = ta.alert_id where ta.target_id = target_id and a.user_id = (select auth.uid()))
);
create policy deliveries_select_own on public.notification_deliveries for select to authenticated using (
  exists (select 1 from public.alerts a where a.id = alert_id and a.user_id = (select auth.uid()))
);

create or replace function public.touch_provider_target_updated_at() returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end $$;
create trigger touch_provider_target_updated_at before update on public.provider_targets for each row execute function public.touch_provider_target_updated_at();

create or replace function public.enqueue_provider_target_for_alert() returns trigger language plpgsql set search_path = '' as $$
declare target_id uuid;
begin
  if new.provider is null or new.provider_movie_key is null then return new; end if;
  insert into public.provider_targets(provider, movie_key, movie_title, city, theatre_filter, format_filter)
  values (new.provider, new.provider_movie_key, new.movie, lower(new.city), new.theatres, new.formats)
  on conflict (provider, movie_key, city, theatre_filter, format_filter)
  do update set active = true
  returning id into target_id;
  insert into public.target_alerts(target_id, alert_id) values (target_id, new.id)
  on conflict do nothing;
  return new;
end $$;
create trigger enqueue_provider_target_after_alert
after insert or update of provider, provider_movie_key, city, theatres, formats on public.alerts
for each row execute function public.enqueue_provider_target_for_alert();
