# Database Design Notes

## Scope

The database stores membership plans and accounts, household profiles, a
content catalog, genres, series seasons and episodes, and each viewing event.
The design uses nine core tables plus the `title_genres` associative table.

## Table purposes

| Table | Purpose |
|---|---|
| `plans` | Monthly charge and number of screens allowed by each plan |
| `accounts` | Customer login/account details and its one current plan |
| `profiles` | Individual viewers within an account |
| `titles` | Common details for both movies and series |
| `genres` | Reusable genre names |
| `title_genres` | One row for each title/genre relationship |
| `seasons` | Season records for series titles only |
| `episodes` | Episodes grouped inside seasons |
| `watch_history` | Profile, content, time, and minutes watched |

## Important integrity rules

- All IDs use PostgreSQL `GENERATED ALWAYS AS IDENTITY` primary keys.
- Email, plan name, and genre name are unique. Profile names are unique within
  one account. Season and episode numbers are unique within their parent.
- Monthly prices cannot be negative; the number of screens must be from 1 to
  10; watched minutes and runtime must be positive.
- `titles.content_type` is either `movie` or `series`. A movie requires a
  positive runtime and a series stores `NULL` for that runtime.
- Foreign keys use `CASCADE` when dependent records should not outlive a
  parent (for example profiles after account deletion and episodes after
  season deletion). Deleting a plan in use or a genre in use is restricted.
- Triggers in `database/trigger.sql` enforce the four-profile maximum,
  prevent seasons under movies, check watched episode/title consistency, and
  apply deferred checks to series content and genre membership.

## Why some checks are triggers

A normal `CHECK` constraint can validate columns in one row, but it cannot
count profiles in another table or confirm that a title has child rows.
Triggers are used for those cross-row rules. Series/genre checks are deferred
to transaction commit so the required related rows can be inserted in the
same transaction.

## Query design

`database/queries.sql` contains the required reports. The monthly report uses
a half-open range (month start inclusive, next month start exclusive), which
includes all times on the final day and works with `timestamptz`.

