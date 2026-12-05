-- New table: deliberately avoids altering any existing D1 tables.
CREATE TABLE IF NOT EXISTS customer_preferences (
 id TEXT PRIMARY KEY,
 clerk_user_id TEXT NOT NULL,
 movie TEXT NOT NULL CHECK(length(trim(movie)) BETWEEN 1 AND 160),
 country TEXT NOT NULL CHECK(length(trim(country)) BETWEEN 1 AND 100),
 region TEXT NOT NULL DEFAULT '' CHECK(length(region) <= 100),
 city TEXT NOT NULL CHECK(length(trim(city)) BETWEEN 1 AND 100),
 postal_code TEXT NOT NULL DEFAULT '' CHECK(length(postal_code) <= 30),
 radius_km INTEGER NOT NULL DEFAULT 25 CHECK(radius_km BETWEEN 1 AND 250),
 theatres TEXT NOT NULL DEFAULT '' CHECK(length(theatres) <= 300),
 formats TEXT NOT NULL DEFAULT 'Any format' CHECK(length(formats) <= 100),
 notes TEXT NOT NULL DEFAULT '' CHECK(length(notes) <= 500),
 paused INTEGER NOT NULL DEFAULT 0 CHECK(paused IN (0,1)),
 created_at TEXT NOT NULL DEFAULT (datetime('now')),
 updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS customer_preferences_owner_idx ON customer_preferences(clerk_user_id,created_at DESC);
