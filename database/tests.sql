-- Constraint and trigger tests. Run after schema.sql, trigger.sql, and sample_data.sql.
-- The DO blocks deliberately catch expected errors, so this file finishes successfully.

DO $$
BEGIN
    BEGIN
        INSERT INTO accounts (plan_id, account_email, account_name)
        VALUES (1, 'sarah@example.test', 'Duplicate Email');
        RAISE EXCEPTION 'TEST FAILED: duplicate email was accepted';
    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'PASS: duplicate account email is rejected';
    END;

    BEGIN
        INSERT INTO plans (plan_name, monthly_price, simultaneous_screens)
        VALUES ('Invalid plan', -1, 1);
        RAISE EXCEPTION 'TEST FAILED: negative price was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: negative plan price is rejected';
    END;

    BEGIN
        INSERT INTO accounts (plan_id, account_email, account_name)
        VALUES (99999, 'missing-plan@example.test', 'Missing Plan');
        RAISE EXCEPTION 'TEST FAILED: invalid foreign key was accepted';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'PASS: invalid plan foreign key is rejected';
    END;

    BEGIN
        INSERT INTO seasons (title_id, season_number, season_name)
        VALUES (1, 1, 'Not allowed');
        RAISE EXCEPTION 'TEST FAILED: a movie was allowed to have a season';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: a movie cannot have a season';
    END;

    BEGIN
        INSERT INTO profiles (account_id, profile_name)
        VALUES (1, 'Temporary profile three');
        INSERT INTO profiles (account_id, profile_name)
        VALUES (1, 'Temporary profile four');
        INSERT INTO profiles (account_id, profile_name)
        VALUES (1, 'Fifth profile');
        RAISE EXCEPTION 'TEST FAILED: a fifth profile was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: a fifth profile is rejected';
    END;

    BEGIN
        INSERT INTO profiles (account_id, profile_name)
        VALUES (1, 'Temporary transfer profile three');
        INSERT INTO profiles (account_id, profile_name)
        VALUES (1, 'Temporary transfer profile four');
        UPDATE profiles
        SET account_id = 1
        WHERE profile_id = 3;
        RAISE EXCEPTION 'TEST FAILED: moving a profile bypassed the limit';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: moving a profile cannot exceed the limit';
    END;

    BEGIN
        INSERT INTO watch_history (profile_id, title_id, episode_id, minutes_watched)
        VALUES (1, 1, 1, 10);
        RAISE EXCEPTION 'TEST FAILED: episode from another title was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: an episode cannot be recorded under another title';
    END;
END;
$$;

-- Verify that each series currently has at least one season and episode and
-- each title has at least one genre. Each result should be zero.
SELECT COUNT(*) AS series_missing_season_or_episode
FROM titles AS t
WHERE t.content_type = 'series'
  AND NOT EXISTS (
      SELECT 1
      FROM seasons AS s
      JOIN episodes AS e ON e.season_id = s.season_id
      WHERE s.title_id = t.title_id
  );

SELECT COUNT(*) AS titles_without_genre
FROM titles AS t
WHERE NOT EXISTS (
    SELECT 1 FROM title_genres AS tg WHERE tg.title_id = t.title_id
);

DO $$
BEGIN
    BEGIN
        INSERT INTO titles (title_name, content_type, release_year, duration_minutes)
        VALUES ('Constraint Test Movie', 'movie', 2026, 90);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'TEST FAILED: title without a genre was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: a title without a genre is rejected by deferred checks';
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        WITH inserted_title AS (
            INSERT INTO titles (title_name, content_type, release_year, duration_minutes)
            VALUES ('Constraint Test Series', 'series', 2026, NULL)
            RETURNING title_id
        )
        INSERT INTO title_genres (title_id, genre_id)
        SELECT title_id, 1 FROM inserted_title;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'TEST FAILED: incomplete series was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: an incomplete series is rejected by deferred checks';
    END;
END;
$$;

DO $$
BEGIN
    BEGIN
        INSERT INTO seasons (title_id, season_number, season_name)
        VALUES (6, 99, 'Season without episodes');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'TEST FAILED: a season without an episode was accepted';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: a season without episodes is rejected';
    END;
END;
$$;
