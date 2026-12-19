-- Fictional sample data for demonstrations and report queries.
-- Run after schema.sql and trigger.sql.

BEGIN;

INSERT INTO plans (plan_id, plan_name, monthly_price, simultaneous_screens)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Starter', 6.99, 1),
    (2, 'Student', 8.99, 1),
    (3, 'Family', 12.99, 3),
    (4, 'Cinema', 14.99, 2),
    (5, 'Ultra', 17.99, 5);

INSERT INTO accounts (account_id, plan_id, account_email, account_name)
OVERRIDING SYSTEM VALUE VALUES
    (1, 5, 'sarah@example.test', 'Sarah Chen'),
    (2, 3, 'diego@example.test', 'Diego Rivera'),
    (3, 1, 'mei@example.test', 'Mei Tanaka'),
    (4, 3, 'omar@example.test', 'Omar Haddad'),
    (5, 5, 'priya@example.test', 'Priya Nair');

INSERT INTO profiles (profile_id, account_id, profile_name, is_kids_profile)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 'Sarah', false),
    (2, 1, 'Leo', true),
    (3, 2, 'Diego', false),
    (4, 2, 'Lucia', false),
    (5, 3, 'Mei', false),
    (6, 4, 'Omar', false),
    (7, 5, 'Priya', false);

INSERT INTO titles (
    title_id, title_name, content_type, release_year, description, duration_minutes
)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Paper Moons', 'movie', 2021, 'A photographer returns to her coastal hometown.', 108),
    (2, 'Red Meridian', 'movie', 2023, 'A rescue crew races across a storm-covered desert.', 124),
    (3, 'Under Blue Ice', 'movie', 2022, 'A documentary about life beneath polar ice.', 92),
    (4, 'The Clockmaker', 'movie', 2020, 'A comic mystery unfolds in a tiny repair shop.', 101),
    (5, 'Wild Circuit', 'movie', 2024, 'Young engineers build a car for a cross-country race.', 116),
    (6, 'Harbor Lights', 'series', 2022, 'A family-run harbor faces a changing city.', NULL),
    (7, 'Quantum Trail', 'series', 2024, 'Researchers follow clues left by a missing physicist.', NULL),
    (8, 'Maple Street', 'series', 2021, 'Neighbors find humor and friendship in everyday life.', NULL),
    (9, 'The Last Orchard', 'series', 2023, 'A rural community works to save its historic orchard.', NULL),
    (10, 'Signal Lost', 'series', 2025, 'A mountain station receives a broadcast from nowhere.', NULL);

INSERT INTO genres (genre_id, genre_name)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Drama'),
    (2, 'Action'),
    (3, 'Science Fiction'),
    (4, 'Documentary'),
    (5, 'Comedy'),
    (6, 'Thriller');

INSERT INTO title_genres (title_id, genre_id) VALUES
    (1, 1), (2, 2), (3, 4), (4, 5), (5, 3),
    (6, 1), (7, 6), (8, 5), (9, 4), (10, 6);

INSERT INTO seasons (season_id, title_id, season_number, season_name)
OVERRIDING SYSTEM VALUE VALUES
    (1, 6, 1, 'A New Tide'),
    (2, 6, 2, 'Changing Waters'),
    (3, 7, 1, 'The Missing Variable'),
    (4, 8, 1, 'Welcome Home'),
    (5, 9, 1, 'First Harvest'),
    (6, 10, 1, 'The Strange Broadcast');

INSERT INTO episodes (
    episode_id, season_id, episode_number, episode_title, duration_minutes
)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 1, 'The Old Pier', 42),
    (2, 1, 2, 'Incoming', 44),
    (3, 2, 1, 'High Water', 43),
    (4, 2, 2, 'Safe Harbor', 46),
    (5, 3, 1, 'A Signal in the Noise', 48),
    (6, 3, 2, 'The Observatory', 51),
    (7, 4, 1, 'The New Neighbor', 27),
    (8, 4, 2, 'Block Party', 29),
    (9, 5, 1, 'The Dry Summer', 45),
    (10, 6, 1, 'Static', 50);

INSERT INTO watch_history (
    watch_history_id, profile_id, title_id, episode_id, watched_at, minutes_watched
)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 2, NULL, CURRENT_DATE + TIME '09:00', 80),
    (2, 3, 2, NULL, CURRENT_DATE + TIME '10:00', 70),
    (3, 4, 1, NULL, CURRENT_DATE + TIME '11:00', 75),
    (4, 5, 1, NULL, CURRENT_DATE + TIME '12:00', 50),
    (5, 1, 6, 1, CURRENT_DATE + TIME '13:00', 75),
    (6, 3, 6, 2, CURRENT_DATE + TIME '14:00', 40),
    (7, 5, 3, NULL, CURRENT_DATE + TIME '16:00', 50),
    (8, 7, 3, NULL, CURRENT_DATE + TIME '17:00', 40),
    (9, 2, 7, 5, CURRENT_DATE + TIME '18:00', 65),
    (10, 2, 10, 10, CURRENT_TIMESTAMP - INTERVAL '1 month', 100);

-- Keep generated identity values above the explicitly assigned sample IDs.
SELECT setval(pg_get_serial_sequence('plans', 'plan_id'), (SELECT max(plan_id) FROM plans));
SELECT setval(pg_get_serial_sequence('accounts', 'account_id'), (SELECT max(account_id) FROM accounts));
SELECT setval(pg_get_serial_sequence('profiles', 'profile_id'), (SELECT max(profile_id) FROM profiles));
SELECT setval(pg_get_serial_sequence('titles', 'title_id'), (SELECT max(title_id) FROM titles));
SELECT setval(pg_get_serial_sequence('genres', 'genre_id'), (SELECT max(genre_id) FROM genres));
SELECT setval(pg_get_serial_sequence('seasons', 'season_id'), (SELECT max(season_id) FROM seasons));
SELECT setval(pg_get_serial_sequence('episodes', 'episode_id'), (SELECT max(episode_id) FROM episodes));
SELECT setval(pg_get_serial_sequence('watch_history', 'watch_history_id'), (SELECT max(watch_history_id) FROM watch_history));

COMMIT;
