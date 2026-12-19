# Relationships in Simple Language

## Plan and account

Each account stores one `plan_id`, so one account uses one plan at a time.
Many accounts can select the same plan. The foreign key prevents an account
from pointing to a plan that does not exist.

## Account and profiles

One account can have up to four profiles. Each profile belongs to one account.
The trigger checks the count before inserting a profile or moving it to a
different account. It locks the account row during the check so simultaneous
requests for the same account do not both claim the last available slot.

## Titles, genres, seasons, and episodes

A title is either a movie or a series. A movie has a runtime and no seasons.
A series is linked to one or more genres, contains at least one season, and
each season must contain at least one episode by the end of the transaction.
A genre can be reused by many titles, so `title_genres` handles the many-to-many
relationship. Series/season/episode checks are deferred to transaction
completion, allowing the related rows to be entered together.

## Profiles and viewing history

Each watch-history row records one profile, a title, when it was watched, and
the number of minutes watched. For movies, the episode field is empty. For a
series, the record must name an episode, and the trigger verifies that the
episode belongs to the selected series.

## What happens when parent records are removed?

- Removing an account removes its profiles and their watch history.
- Removing a title removes its genre links, seasons, episodes, and watch
  history.
- Removing a season removes its episodes and episode watch-history rows.
- A plan cannot be removed while accounts still use it.
- A genre cannot be removed while it is linked to titles.

