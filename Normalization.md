# D2 – Database Normalization

Normalization organizes data to reduce duplication and prevent insertion,
update, and deletion problems. The starting spreadsheet is:

`(AccountEmail, PlanName, Price, ProfileName, TitleName, Type, Genre, Season, EpisodeNo, WatchDate, MinutesWatched)`

## A. Functional dependencies and assumptions

A functional dependency means that one value (or group of values) determines
another value. The spreadsheet does not include stable IDs for profiles,
titles, seasons, episodes, or viewing events, so the following assumptions are
needed to discuss keys:

1. `AccountEmail` identifies one account.
2. `PlanName` identifies one plan and its price.
3. `TitleName` identifies one title and its type. In a larger catalog, use an
   ID because titles can share names; this case study uses `title_id`.
4. A profile name is unique only within its account.
5. One spreadsheet row represents one viewing event and one genre value.
   Assume a profile cannot have two viewing events for the same title/episode
   on the same calendar date. This assumption is only a provisional key rule;
   real systems should store a generated `watch_history_id` or precise event
   timestamp because users may replay content on the same day.
6. `Season` and `EpisodeNo` are empty for movies. They are identifiers within
   their parent series/season, not globally unique values.

Under these assumptions, the main dependencies are:

- `AccountEmail -> PlanName`
- `PlanName -> Price`
- `TitleName -> Type`
- `(AccountEmail, ProfileName) -> Profile identity`
- `(TitleName, Season) -> Season identity` for a series
- `(TitleName, Season, EpisodeNo) -> Episode identity`
- `(AccountEmail, ProfileName, TitleName, Season, EpisodeNo, WatchDate) -> MinutesWatched`
  under the one-view-per-day assumption
- `(TitleName, Genre)` identifies a title-to-genre association; one title can
  have more than one genre, so `TitleName -> Genre` is not a valid dependency.

The last event dependency is not safe if the same content can be watched more
than once per day. The final implementation therefore uses the generated
`watch_history_id` as the dependable primary key and keeps event time as data.

## B. Primary key and candidate key assumptions

The flat spreadsheet has no explicit ID column. Under assumption 5, a
provisional candidate key is:

`(AccountEmail, ProfileName, TitleName, Season, EpisodeNo, WatchDate)`

It identifies a viewer, the content unit, and the date. `Genre` is not part of
that key because it describes the title rather than a separate watching event.
If the sheet has one row per title-genre pair, repeated event facts would
appear; that is another reason to separate genres from viewing events.

A **candidate key** is a smallest set of columns that can uniquely identify a
row. A **primary key** is the candidate key selected by the designer. In the
implemented tables we use numeric identity primary keys for accounts, titles,
profiles, seasons, episodes, and watch events. Natural candidate keys such as
`account_email`, `plan_name`, and `(season_id, episode_number)` are protected
with `UNIQUE` constraints. `title_genres` uses the pair
`(title_id, genre_id)` as its composite primary key.

## C. Anomalies in the unnormalized spreadsheet

- **Insertion anomaly:** A new plan and its price cannot be recorded until at
  least one account is associated with that plan. A new genre may also require
  adding a fake watch row.
- **Update anomaly:** If a plan price appears on many rows, changing the price
  requires editing every row. Missing one row leaves conflicting prices.
- **Deletion anomaly:** Deleting the only viewing row for a title or plan can
  also remove the only copy of title or plan information.

## D. Normalization step by step

### UNF (Unnormalized Form)

The original sheet can contain repeating genres and repeated series
season/episode values. A cell might contain multiple genres such as
`Drama, Comedy`, which is not atomic. Account, plan, title, and viewing data
are mixed together.

### UNF to 1NF (First Normal Form)

Make every cell atomic: store one genre value in a row rather than a
comma-separated list, and represent each viewing event as one row. Do not put
multiple episodes or genres inside one cell. The provisional key above can be
used only with the stated one-view-per-day assumption. Because a title can
have several genres, the repeating genre values are then separated into a
title/genre association in the next decomposition.

### 1NF to 2NF (Second Normal Form)

2NF requires 1NF and requires each non-key attribute to depend on the *whole*
composite key, not just part of it. In the provisional spreadsheet key:

- `PlanName` and `Price` depend on `AccountEmail`, not on the full watch key.
- `Type` depends on `TitleName`, not on the full watch key.
- A genre association depends on `(TitleName, Genre)`.

Separate account/plan facts, title facts, and genre memberships from watch
events. This removes partial dependencies. Profiles are also separated so
their names and account membership are stored once per profile.

### 2NF to 3NF (Third Normal Form)

3NF requires 2NF and requires non-key attributes not to depend on another
non-key attribute. The spreadsheet has the transitive dependency:

`AccountEmail -> PlanName -> Price`

Store plan name, price, and screen count in `plans`; store the chosen plan ID
with the account. Then `Price` depends on the plan key, not indirectly on the
account. In the final design, every non-key attribute depends on the key, the
whole key, and nothing but the key.

## E. Final 3NF relations

| Table | Attributes | Primary key | Foreign keys | Main functional dependencies |
|---|---|---|---|---|
| `plans` | plan_id, plan_name, monthly_price, simultaneous_screens, created_at | plan_id | — | `plan_id -> all other attributes`; `plan_name -> plan_id, price, screens` |
| `accounts` | account_id, plan_id, account_email, account_name, created_at | account_id | plan_id → plans | `account_id -> all other attributes`; `account_email -> account_id, name, plan_id` |
| `profiles` | profile_id, account_id, profile_name, is_kids_profile, created_at | profile_id | account_id → accounts | `profile_id -> all other attributes`; `(account_id, profile_name) -> profile_id, is_kids_profile` |
| `titles` | title_id, title_name, content_type, release_year, description, duration_minutes, created_at | title_id | — | `title_id -> all other attributes`; `(title_name, release_year) -> title_id` |
| `genres` | genre_id, genre_name | genre_id | — | `genre_id -> genre_name`; `genre_name -> genre_id` |
| `title_genres` | title_id, genre_id | (title_id, genre_id) | title_id → titles; genre_id → genres | `(title_id, genre_id)` identifies one association |
| `seasons` | season_id, title_id, season_number, season_name | season_id | title_id → titles | `season_id -> all other attributes`; `(title_id, season_number) -> season_id, season_name` |
| `episodes` | episode_id, season_id, episode_number, episode_title, duration_minutes | episode_id | season_id → seasons | `episode_id -> all other attributes`; `(season_id, episode_number) -> episode title, duration` |
| `watch_history` | watch_history_id, profile_id, title_id, episode_id, watched_at, minutes_watched | watch_history_id | profile_id → profiles; title_id → titles; episode_id → episodes | `watch_history_id -> all other attributes` |

The final tables remove repeating genre lists, keep plan details in one place,
and represent one view in `watch_history`. The database additionally applies
uniqueness, foreign-key, check, and trigger rules.

