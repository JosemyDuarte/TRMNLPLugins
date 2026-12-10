# TraktWastedTime — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh TraktWastedTime --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): total days of life spent watching (`total_days`, e.g. "157")
- **Context** (what it means; the caption): "days sacrificed to the screen" / "days down the drain"
- **Source** (title bar text and icon): instance name ("Wasted Time") + the Trakt logo, inlined from `shared.liquid`

## Data

- **Real data came from:** Trakt `GET /users/{slug}/stats` (polling with OAuth). The response shape is captured in `demo-payload.json` (from the Trakt API docs, as recorded in `PLUGIN.md`).
- **Data gate:** `./scripts/check-data.sh TraktWastedTime --payload demo-payload.json` → `Data-first gate passed.` (6 paths resolve; `seasons`, `network`, `ratings` are unused)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
  Bumped from 2.3.7. `label--inverted` still renders as the deprecated alias of `label--filled`; plain `image` is kept for the title-bar icon.
- **Transform needed?** No. The payload is flat (2 levels). But every view repeated the same ~30 lines of minute→day math and "NNk" abbreviation, so that math now lives once in `src/shared.liquid`.
- **Empty / error state:** Trakt returns zeros for a new account, and every input has `| default: 0`, so the views show "0 days" (meaningful, not broken). On API failure TRMNL keeps the last good data.
- **Variants** (`preview.sh --variants`): Portrait, dark and 2-bit all hold up. In dark mode the inline Trakt icon stays visible, and the bar and dividers invert cleanly.

Data shape the views render with (from `./scripts/check-data.sh TraktWastedTime --shape --payload demo-payload.json`):

```
Data shape the views render with (source: demo-payload.json):
movies: object
  plays: integer (e.g. 552)
  watched: integer (e.g. 534)
  minutes: integer (e.g. 81465)
  collected: integer (e.g. 89)
  ratings: integer (e.g. 256)
  comments: integer (e.g. 1)
shows: object
  watched: integer (e.g. 534)
  collected: integer (e.g. 89)
  ratings: integer (e.g. 256)
  comments: integer (e.g. 1)
seasons: object
  ratings: integer (e.g. 6)
  comments: integer (e.g. 1)
episodes: object
  plays: integer (e.g. 552)
  watched: integer (e.g. 534)
  minutes: integer (e.g. 81465)
  collected: integer (e.g. 89)
  ratings: integer (e.g. 256)
  comments: integer (e.g. 1)
network: object
  friends: integer (e.g. 1)
  followers: integer (e.g. 1)
  following: integer (e.g. 1)
ratings: object
  total: integer (e.g. 389)
  distribution: object
    1: integer (e.g. 18)
    2: integer (e.g. 19)
    3: integer (e.g. 24)
    4: integer (e.g. 28)
    5: integer (e.g. 28)
    6: integer (e.g. 40)
    7: integer (e.g. 60)
    8: integer (e.g. 63)
    9: integer (e.g. 56)
    10: integer (e.g. 53)
trmnl.plugin_settings: instance_name, refresh_interval_minutes, strategy, dark_mode, no_screen_padding, polling_url
```

## Views

### full: 800×480 (X 1040×780), the canvas: 2–3 zones, the most detail

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hero pair: days + weeks | `days_d`, `weeks_d` | ~40% | `flex flex--row flex--center`, vertical divider |
| Counts: movies / shows / episodes | `movies_d`, `shows_d`, `eps_d` | ~30% | `flex flex--row`, 3 equal cells |
| Movies-vs-TV split | `movie_pct`, `tv_pct`, `moviehrs_d`, `tvhrs_d`, `year_percent` | ~30% | `progress-bar--large` + `label--inverted` header |

- **Main axis:** column
- **Cut:** nothing; this is the full detail view. Known: ~40px of unused space under the bar on OG.
- **X (`lg:`):** values `xxlarge → mega`, counts `large → xlarge`, labels up to `xxlarge`, bar track 56px

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| 4 stats in one row: days, movies, shows, episodes | `days_d`, `movies_d`, `shows_d`, `eps_d` | ~60% | `flex flex--row`, 4 equal cells with vertical dividers |
| Movies-vs-TV split | `movie_pct`, `tv_pct` | ~40% | `progress-bar--large` |

- **Main axis:** column of two rows (each row is a horizontal strip)
- **Cut:** weeks, hours, year percentage
- **X (`lg:`):** values `large → xlarge`, labels `small → base`, bar track 56px

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hero: days | `days_d` | ~35% | `flex flex--col flex--center` |
| Movies: watched + hours | `movies_d`, `moviehrs_d` | ~30% | `label--inverted` header + `flex flex--row` pair |
| Episodes: watched + hours | `eps_d`, `tvhrs_d` | ~30% | same as Movies |

- **Main axis:** column
- **Cut:** weeks, shows, the split bar
- **X (`lg:`):** hero `large → mega`, pairs `base → xlarge`, labels `base → xxlarge`
- **Fixed by the 3.4.6 bump:** on X the vertical dividers render again, and the gray captions are clean solid gray instead of speckled outline text (both were 2.3.7 issues).

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hero: days + caption | `days_d` | ~75% | `layout--col layout--center` |
| One quiet line: movies · episodes | `movies_d`, `eps_d` | ~25% | `description` |

- **Main axis:** column, centered
- **Cut:** weeks, shows, hours, the split bar
- **X (`lg:`):** hero `xxlarge → mega`, caption `base → xlarge`, line `description → description--large`
- **Changed by this plan:** previously the hero was `value--xsmall` (the smallest text on screen) while the secondary counts were `value--large`, and the hero sat in a nested `layout`.
