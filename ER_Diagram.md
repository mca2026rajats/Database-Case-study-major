# D1 – Video Streaming Platform ER Diagram

## Entities and attributes

The diagram labels primary keys with **PK** and foreign keys with **FK**.
`title_genres` is an associative (bridge) entity used to represent the
many-to-many relationship between titles and genres.

```mermaid
erDiagram
    PLANS {
        int plan_id PK
        varchar plan_name UK
        numeric monthly_price
        smallint simultaneous_screens
        timestamptz created_at
    }

    ACCOUNTS {
        int account_id PK
        int plan_id FK
        varchar account_email UK
        varchar account_name
        timestamptz created_at
    }

    PROFILES {
        int profile_id PK
        int account_id FK
        varchar profile_name
        boolean is_kids_profile
        timestamptz created_at
    }

    TITLES {
        int title_id PK
        varchar title_name
        varchar content_type
        smallint release_year
        text description
        int duration_minutes
        timestamptz created_at
    }

    GENRES {
        int genre_id PK
        varchar genre_name UK
    }

    TITLE_GENRES {
        int title_id PK "FK to TITLES"
        int genre_id PK "FK to GENRES"
    }

    SEASONS {
        int season_id PK
        int title_id FK
        smallint season_number
        varchar season_name
    }

    EPISODES {
        int episode_id PK
        int season_id FK
        smallint episode_number
        varchar episode_title
        int duration_minutes
    }

    WATCH_HISTORY {
        int watch_history_id PK
        int profile_id FK
        int title_id FK
        int episode_id FK
        timestamptz watched_at
        int minutes_watched
    }

    PLANS ||--o{ ACCOUNTS : "is assigned to"
    ACCOUNTS ||--o{ PROFILES : "owns (maximum 4)"
    TITLES ||--|{ TITLE_GENRES : "has one or more"
    GENRES ||--o{ TITLE_GENRES : "classifies"
    TITLES ||--o{ SEASONS : "series only"
    SEASONS ||--|{ EPISODES : "contains"
    PROFILES ||--o{ WATCH_HISTORY : "creates"
    TITLES ||--o{ WATCH_HISTORY : "is watched"
    EPISODES o|--o{ WATCH_HISTORY : "may identify"
```

## Relationship explanations

1. **Plan to account – one-to-many (1:N).** An account has exactly one
   currently selected plan because `accounts.plan_id` is mandatory. A plan
   can be selected by zero or many accounts. Updating a plan ID cascades to its
   accounts; deleting a plan in use is restricted.
2. **Account to profile – one-to-many (1:N).** A profile belongs to one
   account. An account may have zero through four profiles. A database trigger
   enforces the maximum, including updates that move a profile.
3. **Title to genre – many-to-many (M:N).** A title can have several genres,
   and a genre can describe many titles. `title_genres` stores each pairing.
   A deferred database check requires at least one genre for every title.
4. **Series title to season – one-to-many (1:N).** A season belongs to one
   series title. Movies cannot have seasons. A deferred check requires every
   series to have at least one season.
5. **Season to episode – one-to-many (1:N).** An episode belongs to one
   season. Each season must have at least one episode at transaction commit.
   Episode numbers are unique within a season.
6. **Profile to watch history – one-to-many (1:N).** A profile can have many
   watch records; each record belongs to exactly one profile.
7. **Title to watch history – one-to-many (1:N).** A title can appear in many
   watch records; each record identifies exactly one title.
8. **Episode to watch history – optional one-to-many (conditional).** A movie
   watch has no episode; a series watch must identify an episode belonging to
   that series. The watch-history trigger checks this rule.

## Participation, weak entities, and 1:1 relationships

- `accounts.plan_id`, `profiles.account_id`, `seasons.title_id`,
  `episodes.season_id`, and the required watch-history references are
  **mandatory participation**: their foreign keys are `NOT NULL`.
- A plan, account, title, genre, season, or episode may have no related child
  rows unless an explicit deferred rule says otherwise (for example, every
  title needs a genre and every series needs seasons and episodes).
- **Seasons and episodes are existence-dependent entities.** They are weak in
  the business sense because a season only exists for a series and an episode
  only exists within a season. They have surrogate primary keys for practical
  referencing, plus identifying uniqueness rules:
  `(title_id, season_number)` and `(season_id, episode_number)`.
- This design has no natural **1:1** relationship in the stated requirements.
  It does not invent one merely to force a 1:1 example; its genuine
  relationships are 1:N and M:N.

