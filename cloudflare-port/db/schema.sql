-- Cinema Signal D1 schema. Clerk user IDs are text, never database auth UUIDs.
CREATE TABLE IF NOT EXISTS users (
  clerk_user_id TEXT PRIMARY KEY,
  email TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS movies (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  release_date TEXT,
  poster_url TEXT,
  metadata_json TEXT NOT NULL DEFAULT '{}',
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS cinemas (
  id TEXT PRIMARY KEY,
  provider TEXT NOT NULL,
  provider_cinema_id TEXT NOT NULL,
  name TEXT NOT NULL,
  country TEXT NOT NULL,
  city TEXT NOT NULL,
  postal_code TEXT,
  latitude REAL,
  longitude REAL,
  address TEXT,
  metadata_json TEXT NOT NULL DEFAULT '{}',
  UNIQUE(provider, provider_cinema_id)
);

CREATE TABLE IF NOT EXISTS alerts (
  id TEXT PRIMARY KEY,
  clerk_user_id TEXT NOT NULL,
  movie_id TEXT NOT NULL,
  provider TEXT NOT NULL,
  cinema_id TEXT,
  country TEXT NOT NULL,
  city TEXT NOT NULL,
  postal_code TEXT,
  radius_km INTEGER NOT NULL DEFAULT 25,
  format TEXT NOT NULL DEFAULT 'Any format',
  language TEXT,
  start_date TEXT,
  end_date TEXT,
  channel TEXT NOT NULL DEFAULT 'email',
  status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active','paused','retired')),
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS alerts_user_idx ON alerts(clerk_user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS cinemas_location_idx ON cinemas(country, city);

CREATE TABLE IF NOT EXISTS monitoring_targets (
  id TEXT PRIMARY KEY,
  target_key TEXT NOT NULL UNIQUE,
  provider TEXT NOT NULL,
  movie_id TEXT NOT NULL,
  cinema_id TEXT,
  target_date TEXT,
  format TEXT,
  state TEXT NOT NULL DEFAULT 'UNKNOWN',
  last_checked_at TEXT,
  last_error TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS observations (
  id TEXT PRIMARY KEY,
  target_id TEXT NOT NULL,
  session_key TEXT,
  state TEXT NOT NULL,
  showtime TEXT,
  booking_url TEXT,
  price TEXT,
  seats_json TEXT,
  observed_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS notification_events (
  id TEXT PRIMARY KEY,
  alert_id TEXT NOT NULL,
  event_key TEXT NOT NULL UNIQUE,
  state TEXT NOT NULL,
  channel TEXT NOT NULL,
  delivered_at TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
