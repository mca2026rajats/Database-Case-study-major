# Step-by-Step Execution Guide

The commands below assume macOS or Linux, a terminal, and the project directory
`video-streaming-platform`. They are also suitable for the VS Code integrated
terminal. On Windows, install PostgreSQL using its official installer and use
SQL Shell (`psql`) or pgAdmin; the SQL files are PostgreSQL-compatible.

## Step 1 – Check PostgreSQL installation and server

**Where:** Terminal.

```sh
psql --version
pg_isready
```

**Expected:** A PostgreSQL version (this workspace has PostgreSQL 18.6) and
`accepting connections`.

**Verify:** Both commands return successfully. If `psql` is missing on macOS,
install PostgreSQL (for example `brew install postgresql@18`) and add its `bin`
folder to `PATH`. If the server is stopped after installation, start the
Homebrew service with `brew services start postgresql@18`, then run
`pg_isready` again. On Windows, start the PostgreSQL service from Services or
the installer.

## Step 2 – Enter the project directory

**Where:** Terminal.

```sh
cd "/Users/rajatsonar/Case Studies/DATABASE case studies/video-streaming-platform"
pwd
ls
```

Use the equivalent folder path if you moved the project. `ls` should show
`README.md`, `database`, `documentation`, `ER_Diagram.md`, and
`Normalization.md`.

## Step 3 – Create a new database

**Where:** Terminal, not inside the `psql` prompt.

```sh
createdb video_streaming_platform
```

**Expected:** No output means success. Verify with:

```sh
psql -d video_streaming_platform -c "SELECT current_database(), current_user;"
```

If the database already exists, do not delete it blindly. Confirm it is the
case-study database, then continue with it only if it is empty. If you see
`role ... does not exist`, create/use a PostgreSQL role matching your login or
use the database administrator account.

## Step 4 – Create the tables and constraints

**Where:** Terminal from the project directory, or pgAdmin's Query Tool (open
`database/schema.sql` and execute it).

```sh
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/schema.sql
```

**Expected:** `CREATE TABLE` and `CREATE INDEX` messages. Verify the tables:

```sh
psql -d video_streaming_platform -c "\dt"
```

There should be nine main tables plus `title_genres`. If a table already
exists, the database is not empty. Use a fresh database rather than dropping
tables that may contain needed work.

## Step 5 – Install functions and triggers

**Where:** Terminal or pgAdmin Query Tool.

```sh
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/trigger.sql
```

**Expected:** `CREATE FUNCTION` and `CREATE TRIGGER` messages. This stage must
run before sample inserts: the profile, title/genre, and series rules are
active during loading.

## Step 6 – Insert sample records

**Where:** Terminal or pgAdmin Query Tool.

```sh
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/sample_data.sql
```

**Expected:** `INSERT` counts followed by `COMMIT`. The file uses fictional
data and puts its watch events in the current month (plus one older event for
testing the monthly filter). Verify counts:

```sh
psql -d video_streaming_platform -c \
"SELECT 'plans' AS table_name, count(*) FROM plans
 UNION ALL SELECT 'accounts', count(*) FROM accounts
 UNION ALL SELECT 'profiles', count(*) FROM profiles
 UNION ALL SELECT 'titles', count(*) FROM titles
 UNION ALL SELECT 'genres', count(*) FROM genres
 UNION ALL SELECT 'title_genres', count(*) FROM title_genres
 UNION ALL SELECT 'seasons', count(*) FROM seasons
 UNION ALL SELECT 'episodes', count(*) FROM episodes
 UNION ALL SELECT 'watch_history', count(*) FROM watch_history
 ORDER BY table_name;"
```

Expected counts: plans 5, accounts 5, profiles 7, titles 10, genres 6,
title_genres 10, seasons 6, episodes 10, and watch_history 10. If the script
reports an identity conflict, the database already has data; use a fresh
database.

## Step 7 – Run the required reports

**Where:** Terminal.

```sh
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/queries.sql
```

Or open `database/queries.sql` in pgAdmin Query Tool and execute all statements.

Expected data from the included sample file:

**Q1 – Series episodes:** 10 rows, ordered by series, season, and episode.
The first rows are Harbor Lights / season 1 / episodes 1 and 2; the remaining
rows include all six sample series seasons.

**Q2 – Top current-month titles:**

| title_name | content_type | total_minutes_watched |
|---|---|---:|
| Red Meridian | movie | 150 |
| Paper Moons | movie | 125 |
| Harbor Lights | series | 115 |
| Under Blue Ice | movie | 90 |
| Quantum Trail | series | 65 |

**Q3 – Accounts per plan:**

| plan_name | monthly_price | total_accounts |
|---|---:|---:|
| Starter | 6.99 | 1 |
| Student | 8.99 | 0 |
| Family | 12.99 | 2 |
| Cinema | 14.99 | 0 |
| Ultra | 17.99 | 2 |

The exact date/time displayed may depend on the machine, but these counts and
monthly totals should match.

## Step 8 – Run database tests

**Where:** Terminal.

```sh
psql -d video_streaming_platform -v ON_ERROR_STOP=1 -f database/tests.sql
```

**Expected:** `PASS` notices for duplicate email, negative price, invalid
foreign key, movie season, fifth profile, profile transfer, mismatched
episode/title, and incomplete series. The two final integrity counts should
both be `0`. The test script catches expected failures so the whole command
finishes successfully.

To check table creation in pgAdmin, expand **Schemas → public → Tables**. To
view the triggers, expand each table's **Triggers** node.

## Step 9 – Capture screenshots

Use [../screenshots/README.md](../screenshots/README.md) as the checklist.
Capture genuine screenshots from pgAdmin or the terminal after you execute
the SQL. Do not edit query results into screenshots.

## Step 10 – Prepare the submission

Submit the project folder with the SQL files and Markdown reports. Include
the screenshots you captured, and be ready to demonstrate:

1. ER diagram and relationship explanations.
2. Normalization from UNF through 3NF.
3. Tables and constraints in pgAdmin.
4. Sample data and Q1–Q3.
5. The profile-limit trigger rejecting the fifth profile.

## Common errors

- **`connection refused`:** Start the PostgreSQL service and retry
  `pg_isready`.
- **`database does not exist`:** Run `createdb video_streaming_platform`.
- **`permission denied to create database`:** Connect as a PostgreSQL
  administrator or ask the administrator to create the database and grant your
  login access.
- **`relation already exists`:** The schema was run before in this database.
  Use a new empty database; this script intentionally does not drop existing
  objects.
- **`violates ... constraint`:** Check that the scripts were run in order:
  schema, trigger, sample data. Do not skip required parent rows.
- **pgAdmin can't find a file:** Open the SQL file from the project folder,
  then execute it in a query window connected to `video_streaming_platform`.

