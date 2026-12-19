# Video Streaming Platform – DBMS Major Case Study 19

This project is a PostgreSQL database for a fictional video-streaming service.
It models plans, customer accounts, profiles, movies and series, genres,
seasons, episodes, and viewing history.

## What is included

- [ER_Diagram.md](./ER_Diagram.md) – entities, keys, cardinalities, and relationship explanations.
- [Normalization.md](./Normalization.md) – UNF-to-3NF reasoning at first-year MCA level.
- [database/schema.sql](./database/schema.sql) – table definitions, keys, checks, and indexes.
- [database/trigger.sql](./database/trigger.sql) – profile-limit and deferred content-integrity triggers.
- [database/sample_data.sql](./database/sample_data.sql) – fictional records for all major entities.
- [database/queries.sql](./database/queries.sql) – required episode, popular-title, and plan-count reports.
- [database/tests.sql](./database/tests.sql) – executable constraint and trigger checks.
- [documentation/](./documentation/) – design notes, relationships, and the complete execution guide.
- [screenshots/README.md](./screenshots/README.md) – practical-demo screenshot checklist.

## Quick start (macOS/Linux terminal)

Run these commands from the project directory:

```sh
psql --version
pg_isready
createdb video_streaming_platform
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/schema.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/trigger.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/sample_data.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/queries.sql
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/tests.sql
```

If `createdb` says that the database already exists, use that database only if
it is the intended case-study database. The schema script is for a **new,
empty database**; it does not drop existing user data. See
[documentation/Execution_Guide.md](./documentation/Execution_Guide.md) for
pgAdmin steps, expected results, troubleshooting, and screenshot instructions.

## Important design choices

- `accounts.plan_id NOT NULL` means each account has exactly one selected
  (current) plan. Changing plans updates that reference.
- Profile count is limited to four by a trigger that locks the account row
  before counting, preventing concurrent profile inserts from bypassing the
  limit.
- A deferred check allows a series, season, episodes, and genres to be added
  together in one transaction, then verifies every series has seasons and
  episodes and every title has at least one genre.
- A movie has a positive runtime and no season/episode structure. A series
  watch record must reference an episode belonging to that series.

## Design and test scope

The test dataset has 5 plans, 5 accounts, 7 profiles, 10 titles, 6 genres,
10 title-genre pairs, 6 seasons, 10 episodes, and 10 watch-history rows. The
reports use the current calendar month so the popular-title query can be
demonstrated regardless of when the sample file is run.

