-- Video Streaming Platform
-- Run this file in a newly created PostgreSQL database.

-- Subscription plan catalog and customer accounts.
CREATE TABLE plans (
    plan_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plan_name varchar(40) NOT NULL UNIQUE,
    monthly_price numeric(8, 2) NOT NULL CHECK (monthly_price >= 0),
    simultaneous_screens smallint NOT NULL CHECK (simultaneous_screens BETWEEN 1 AND 10),
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE accounts (
    account_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plan_id integer NOT NULL REFERENCES plans(plan_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    account_email varchar(254) NOT NULL UNIQUE,
    account_name varchar(100) NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT accounts_email_not_blank CHECK (btrim(account_email) <> '')
);

-- Viewer profiles are limited to four per account by trigger.sql.
CREATE TABLE profiles (
    profile_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id integer NOT NULL REFERENCES accounts(account_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    profile_name varchar(60) NOT NULL,
    is_kids_profile boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT profiles_name_per_account UNIQUE (account_id, profile_name),
    CONSTRAINT profiles_name_not_blank CHECK (btrim(profile_name) <> '')
);

-- Movies and series share one catalog table; type-specific rules are checked below.
CREATE TABLE titles (
    title_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title_name varchar(160) NOT NULL,
    content_type varchar(10) NOT NULL CHECK (content_type IN ('movie', 'series')),
    release_year smallint CHECK (release_year BETWEEN 1888 AND 2100),
    description text,
    duration_minutes integer,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT titles_movie_or_series_duration CHECK (
        (content_type = 'movie' AND duration_minutes > 0)
        OR (content_type = 'series' AND duration_minutes IS NULL)
    ),
    CONSTRAINT titles_name_year_unique UNIQUE (title_name, release_year)
);

-- Reusable catalog genres and their many-to-many title links.
CREATE TABLE genres (
    genre_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    genre_name varchar(50) NOT NULL UNIQUE,
    CONSTRAINT genres_name_not_blank CHECK (btrim(genre_name) <> '')
);

-- This bridge table resolves the many-to-many relationship between titles and genres.
CREATE TABLE title_genres (
    title_id integer NOT NULL REFERENCES titles(title_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    genre_id integer NOT NULL REFERENCES genres(genre_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    PRIMARY KEY (title_id, genre_id)
);

-- Series-only hierarchy; trigger.sql enforces the cross-table rules.
CREATE TABLE seasons (
    season_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title_id integer NOT NULL REFERENCES titles(title_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    season_number smallint NOT NULL CHECK (season_number > 0),
    season_name varchar(120),
    CONSTRAINT seasons_number_per_title UNIQUE (title_id, season_number),
    CONSTRAINT seasons_id_title_unique UNIQUE (season_id, title_id)
);

CREATE TABLE episodes (
    episode_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    season_id integer NOT NULL REFERENCES seasons(season_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    episode_number smallint NOT NULL CHECK (episode_number > 0),
    episode_title varchar(160) NOT NULL,
    duration_minutes integer NOT NULL CHECK (duration_minutes > 0),
    CONSTRAINT episodes_number_per_season UNIQUE (season_id, episode_number),
    CONSTRAINT episodes_title_not_blank CHECK (btrim(episode_title) <> '')
);

-- One row represents one profile viewing event.
CREATE TABLE watch_history (
    watch_history_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profile_id integer NOT NULL REFERENCES profiles(profile_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    title_id integer NOT NULL REFERENCES titles(title_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    episode_id integer REFERENCES episodes(episode_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    watched_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    minutes_watched integer NOT NULL CHECK (minutes_watched > 0)
);

CREATE INDEX watch_history_watched_at_idx ON watch_history (watched_at);
CREATE INDEX watch_history_title_watched_at_idx ON watch_history (title_id, watched_at);
CREATE INDEX profiles_account_id_idx ON profiles (account_id);
CREATE INDEX seasons_title_id_idx ON seasons (title_id);
CREATE INDEX episodes_season_id_idx ON episodes (season_id);
