-- One-command practical demonstration script.
-- Run inside psql with: \i database/quick_output.sql

\echo
\echo 'VIDEO STREAMING PLATFORM: QUICK DEMO '
\echo

\echo '--- Table row counts ---'
SELECT 'plans' AS table_name, count(*) AS rows FROM plans
UNION ALL SELECT 'accounts', count(*) FROM accounts
UNION ALL SELECT 'profiles', count(*) FROM profiles
UNION ALL SELECT 'titles', count(*) FROM titles
UNION ALL SELECT 'genres', count(*) FROM genres
UNION ALL SELECT 'title_genres', count(*) FROM title_genres
UNION ALL SELECT 'seasons', count(*) FROM seasons
UNION ALL SELECT 'episodes', count(*) FROM episodes
UNION ALL SELECT 'watch_history', count(*) FROM watch_history
ORDER BY table_name;

\echo
'q1'
SELECT
    t.title_name AS series_name,
    s.season_number,
    e.episode_number,
    e.episode_title
FROM titles AS t
JOIN seasons AS s ON s.title_id = t.title_id
JOIN episodes AS e ON e.season_id = s.season_id
WHERE t.content_type = 'series'
ORDER BY t.title_name, s.season_number, e.episode_number;

\echo
'q2'
SELECT
    t.title_name,
    t.content_type,
    SUM(wh.minutes_watched) AS total_minutes_watched
FROM watch_history AS wh
JOIN titles AS t ON t.title_id = wh.title_id
WHERE wh.watched_at >= date_trunc('month', CURRENT_DATE)
  AND wh.watched_at < date_trunc('month', CURRENT_DATE) + INTERVAL '1 month'
GROUP BY t.title_id, t.title_name, t.content_type
ORDER BY total_minutes_watched DESC, t.title_name
LIMIT 5;

\echo
'q3'
\echo '--- Q3: Accounts per plan (including plans with zero accounts) ---'
SELECT
    p.plan_name,
    p.monthly_price,
    COUNT(a.account_id) AS total_accounts
FROM plans AS p
LEFT JOIN accounts AS a ON a.plan_id = p.plan_id
GROUP BY p.plan_id, p.plan_name, p.monthly_price
ORDER BY p.monthly_price, p.plan_name;

\echo
'q4'
DO $$
DECLARE
    target_account_id integer;
    existing_profiles integer;
    test_prefix text := 'Quick Demo ' || txid_current()::text || ' ';
    profile_number integer;
    fifth_profile_rejected boolean := false;
BEGIN
    SELECT a.account_id, count(p.profile_id)::integer
    INTO target_account_id, existing_profiles
    FROM accounts AS a
    LEFT JOIN profiles AS p ON p.account_id = a.account_id
    GROUP BY a.account_id
    ORDER BY count(p.profile_id), a.account_id
    LIMIT 1;

    IF target_account_id IS NULL THEN
        RAISE EXCEPTION 'Cannot run demo: no account exists';
    END IF;

    IF existing_profiles > 4 THEN
        RAISE EXCEPTION 'Cannot run demo: account % already has more than 4 profiles',
            target_account_id;
    END IF;

    FOR profile_number IN 1..(4 - existing_profiles) LOOP
        INSERT INTO profiles (account_id, profile_name)
        VALUES (target_account_id, test_prefix || profile_number);
    END LOOP;

    BEGIN
        INSERT INTO profiles (account_id, profile_name)
        VALUES (target_account_id, test_prefix || 'fifth');
    EXCEPTION
        WHEN check_violation THEN
            fifth_profile_rejected := true;
            RAISE NOTICE 'PASS: %', SQLERRM;
    END;

    DELETE FROM profiles
    WHERE account_id = target_account_id
      AND left(profile_name, length(test_prefix)) = test_prefix;

    IF NOT fifth_profile_rejected THEN
        RAISE EXCEPTION 'FAIL: the profile-limit trigger accepted a fifth profile';
    END IF;

    RAISE NOTICE 'PASS: temporary demo profiles were removed';
END;
$$;

\echo
\echo '========== DEMO COMPLETE =========='


-- Create a profile
INSERT INTO profiles (account_id, profile_name)
VALUES (1, 'Demo');

-- Read profiles
SELECT * FROM profiles;

-- Update the profile
UPDATE profiles
SET profile_name = 'Demo Updated'
WHERE account_id = 1 AND profile_name = 'Demo';

-- Delete the profile
DELETE FROM profiles
WHERE account_id = 1 AND profile_name = 'Demo Updated';