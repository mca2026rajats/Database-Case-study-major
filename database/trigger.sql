-- Trigger functions and deferred business-rule checks.
-- Run after schema.sql and before sample_data.sql.

-- Lock the account row before counting profiles so concurrent inserts for the
-- same account are serialized and cannot both pass the four-profile limit.
CREATE OR REPLACE FUNCTION enforce_profile_limit()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    profile_count integer;
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.account_id = OLD.account_id THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        PERFORM account_id
        FROM accounts
        WHERE account_id IN (OLD.account_id, NEW.account_id)
        ORDER BY account_id
        FOR UPDATE;
    ELSE
        PERFORM account_id
        FROM accounts
        WHERE account_id = NEW.account_id
        FOR UPDATE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM accounts WHERE account_id = NEW.account_id) THEN
        RAISE EXCEPTION 'Cannot add a profile: account % does not exist', NEW.account_id
            USING ERRCODE = '23503';
    END IF;

    SELECT count(*) INTO profile_count
    FROM profiles
    WHERE account_id = NEW.account_id;

    IF profile_count >= 4 THEN
        RAISE EXCEPTION 'Account % already has 4 profiles; no additional profile is allowed',
            NEW.account_id
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS profiles_limit_before_write ON profiles;
CREATE TRIGGER profiles_limit_before_write
BEFORE INSERT OR UPDATE ON profiles
FOR EACH ROW
EXECUTE FUNCTION enforce_profile_limit();

-- Seasons belong only to series titles.
CREATE OR REPLACE FUNCTION prevent_movie_seasons()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    selected_type varchar(10);
BEGIN
    SELECT content_type INTO selected_type
    FROM titles
    WHERE title_id = NEW.title_id;

    IF selected_type = 'movie' THEN
        RAISE EXCEPTION 'Movie title % cannot have seasons', NEW.title_id
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS seasons_series_only ON seasons;
CREATE TRIGGER seasons_series_only
BEFORE INSERT OR UPDATE ON seasons
FOR EACH ROW
EXECUTE FUNCTION prevent_movie_seasons();

-- A title cannot be switched to a movie while it has seasons or watched
-- episode records, and a type change cannot invalidate existing watch rows.
CREATE OR REPLACE FUNCTION prevent_invalid_title_type_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.content_type = OLD.content_type THEN
        RETURN NEW;
    END IF;

    IF NEW.content_type = 'movie'
       AND EXISTS (SELECT 1 FROM seasons WHERE title_id = NEW.title_id) THEN
        RAISE EXCEPTION 'Title % has seasons and cannot be changed to a movie', NEW.title_id
            USING ERRCODE = '23514';
    END IF;

    IF NEW.content_type = 'movie'
       AND EXISTS (
           SELECT 1 FROM watch_history
           WHERE title_id = NEW.title_id AND episode_id IS NOT NULL
       ) THEN
        RAISE EXCEPTION 'Title % has episode watch history and cannot be changed to a movie',
            NEW.title_id USING ERRCODE = '23514';
    END IF;

    IF NEW.content_type = 'series'
       AND EXISTS (
           SELECT 1 FROM watch_history
           WHERE title_id = NEW.title_id AND episode_id IS NULL
       ) THEN
        RAISE EXCEPTION 'Title % has title-level watch history and cannot be changed to a series',
            NEW.title_id USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS titles_type_change_before_update ON titles;
CREATE TRIGGER titles_type_change_before_update
BEFORE UPDATE OF content_type ON titles
FOR EACH ROW
EXECUTE FUNCTION prevent_invalid_title_type_change();

-- A watch record for a series must identify an episode in that same series.
-- Movies are watched at title level and therefore have no episode_id.
CREATE OR REPLACE FUNCTION validate_watched_content()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    selected_type varchar(10);
    selected_title_id integer;
BEGIN
    SELECT content_type INTO selected_type
    FROM titles
    WHERE title_id = NEW.title_id;

    IF selected_type = 'movie' AND NEW.episode_id IS NOT NULL THEN
        RAISE EXCEPTION 'Movie title % cannot be watched as an episode', NEW.title_id
            USING ERRCODE = '23514';
    ELSIF selected_type = 'series' AND NEW.episode_id IS NULL THEN
        RAISE EXCEPTION 'A watch record for series title % must identify an episode', NEW.title_id
            USING ERRCODE = '23514';
    ELSIF selected_type = 'series' THEN
        SELECT s.title_id INTO selected_title_id
        FROM episodes AS e
        JOIN seasons AS s ON s.season_id = e.season_id
        WHERE e.episode_id = NEW.episode_id;

        IF selected_title_id IS DISTINCT FROM NEW.title_id THEN
            RAISE EXCEPTION 'Episode % does not belong to series title %',
                NEW.episode_id, NEW.title_id
                USING ERRCODE = '23514';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS watch_history_content_before_write ON watch_history;
CREATE TRIGGER watch_history_content_before_write
BEFORE INSERT OR UPDATE ON watch_history
FOR EACH ROW
EXECUTE FUNCTION validate_watched_content();

-- At transaction commit, each series must still have at least one season and
-- at least one episode. Deferred checks allow titles, seasons, and episodes to
-- be inserted in normal parent-to-child order within one transaction.
CREATE OR REPLACE FUNCTION check_series_structure()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    title_ids integer[] := ARRAY[]::integer[];
    checked_title_id integer;
    selected_season_id integer;
    selected_type varchar(10);
BEGIN
    IF TG_TABLE_NAME = 'titles' THEN
        IF TG_OP <> 'DELETE' THEN
            title_ids := array_append(title_ids, NEW.title_id);
        END IF;
        IF TG_OP <> 'INSERT' THEN
            title_ids := array_append(title_ids, OLD.title_id);
        END IF;
    ELSIF TG_TABLE_NAME = 'seasons' THEN
        IF TG_OP <> 'DELETE' THEN
            title_ids := array_append(title_ids, NEW.title_id);
        END IF;
        IF TG_OP <> 'INSERT' THEN
            title_ids := array_append(title_ids, OLD.title_id);
        END IF;
    ELSIF TG_TABLE_NAME = 'episodes' THEN
        IF TG_OP <> 'DELETE' THEN
            selected_season_id := NEW.season_id;
            SELECT title_id INTO checked_title_id
            FROM seasons WHERE season_id = selected_season_id;
            IF FOUND THEN
                title_ids := array_append(title_ids, checked_title_id);
            END IF;
        END IF;
        IF TG_OP <> 'INSERT' THEN
            selected_season_id := OLD.season_id;
            SELECT title_id INTO checked_title_id
            FROM seasons WHERE season_id = selected_season_id;
            IF FOUND THEN
                title_ids := array_append(title_ids, checked_title_id);
            END IF;
        END IF;
    END IF;

    FOREACH checked_title_id IN ARRAY title_ids LOOP
        SELECT content_type INTO selected_type
        FROM titles
        WHERE title_id = checked_title_id;

        IF NOT FOUND OR selected_type <> 'series' THEN
            CONTINUE;
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM seasons AS s
            JOIN episodes AS e ON e.season_id = s.season_id
            WHERE s.title_id = checked_title_id
        ) THEN
            RAISE EXCEPTION 'Series title % must have at least one season and one episode',
                checked_title_id
                USING ERRCODE = '23514';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM seasons AS s
            WHERE s.title_id = checked_title_id
              AND NOT EXISTS (
                  SELECT 1 FROM episodes AS e WHERE e.season_id = s.season_id
              )
        ) THEN
            RAISE EXCEPTION 'Every season of series title % must have at least one episode',
                checked_title_id
                USING ERRCODE = '23514';
        END IF;
    END LOOP;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS titles_require_series_content ON titles;
CREATE CONSTRAINT TRIGGER titles_require_series_content
AFTER INSERT OR UPDATE OR DELETE ON titles
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_series_structure();

DROP TRIGGER IF EXISTS seasons_preserve_series_content ON seasons;
CREATE CONSTRAINT TRIGGER seasons_preserve_series_content
AFTER INSERT OR UPDATE OR DELETE ON seasons
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_series_structure();

DROP TRIGGER IF EXISTS episodes_preserve_series_content ON episodes;
CREATE CONSTRAINT TRIGGER episodes_preserve_series_content
AFTER INSERT OR UPDATE OR DELETE ON episodes
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_series_structure();

-- Every title must have at least one genre when its transaction commits.
CREATE OR REPLACE FUNCTION check_title_genre_membership()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    checked_title_id integer;
    title_ids integer[] := ARRAY[]::integer[];
BEGIN
    IF TG_TABLE_NAME = 'titles' THEN
        IF TG_OP <> 'DELETE' THEN
            title_ids := array_append(title_ids, NEW.title_id);
        END IF;
        IF TG_OP <> 'INSERT' THEN
            title_ids := array_append(title_ids, OLD.title_id);
        END IF;
    ELSE
        IF TG_OP <> 'DELETE' THEN
            title_ids := array_append(title_ids, NEW.title_id);
        END IF;
        IF TG_OP <> 'INSERT' THEN
            title_ids := array_append(title_ids, OLD.title_id);
        END IF;
    END IF;

    FOREACH checked_title_id IN ARRAY title_ids LOOP
        IF EXISTS (SELECT 1 FROM titles WHERE title_id = checked_title_id)
           AND NOT EXISTS (
               SELECT 1 FROM title_genres WHERE title_id = checked_title_id
           ) THEN
            RAISE EXCEPTION 'Title % must belong to at least one genre', checked_title_id
                USING ERRCODE = '23514';
        END IF;
    END LOOP;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS titles_require_genre ON titles;
CREATE CONSTRAINT TRIGGER titles_require_genre
AFTER INSERT OR UPDATE OR DELETE ON titles
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_title_genre_membership();

DROP TRIGGER IF EXISTS title_genres_preserve_membership ON title_genres;
CREATE CONSTRAINT TRIGGER title_genres_preserve_membership
AFTER INSERT OR UPDATE OR DELETE ON title_genres
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION check_title_genre_membership();
