cd "/Users/rajatsonar/Case Studies/DATABASE case studies/video-streaming-platform"
psql --version
pg_isready

createdb video_streaming_platform
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/schema.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/trigger.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/sample_data.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/queries.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/tests.sql

-- Q1: List episodes of each series in season and episode order.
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

-- Q2: Top five titles by minutes watched in the current calendar month.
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

-- Q3: Count accounts per plan, including plans with no accounts.
SELECT
    p.plan_name,
    p.monthly_price,
    COUNT(a.account_id) AS total_accounts
FROM plans AS p
LEFT JOIN accounts AS a ON a.plan_id = p.plan_id
GROUP BY p.plan_id, p.plan_name, p.monthly_price
ORDER BY p.monthly_price, p.plan_name;