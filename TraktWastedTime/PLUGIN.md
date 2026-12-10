# Trakt Wasted Time (TRMNL Plugin Blueprint)

Estimate and visualize how much of your life you've spent watching TV and movies via Trakt. Designed as a **Third Party/Public Plugin** (OAuth).

## Concept & Value
- Surface lifetime watch time (hours/days) with number of movies and series watched.

## Architecture
- **Plugin type:** Third Party/Public (OAuth2). Required because Trakt user stats are per-account.
- **Data source:** Trakt API (`/users/{slug}/stats`).

## Custom Fields (TRMNL form)
- `user_id` (string, required) – Trakt username, used for the API path.
- `author_bio` (author_bio, required for recipe/public listing with categories: Entertainment, Productivity).

## Data Model (server -> TRMNL markup)

**Endpoint:** `GET https://api.trakt.tv/users/{slug}/stats`

```json
{
  "movies":   { "plays": 552, "watched": 534, "minutes": 81465, "collected": 89, "ratings": 256, "comments": 1 },
  "shows":    { "watched": 534, "collected": 89, "ratings": 256, "comments": 1 },
  "seasons":  { "ratings": 6, "comments": 1 },
  "episodes": { "plays": 552, "watched": 534, "minutes": 81465, "collected": 89, "ratings": 256, "comments": 1 },
  "network":  { "friends": 1, "followers": 1, "following": 1 },
  "ratings":  { "total": 389, "distribution": { "1": 18, "2": 19, "3": 24, "4": 28, "5": 28, "6": 40, "7": 60, "8": 63, "9": 56, "10": 53 } }
}
```

**Fields used in layouts:**

| API Path | Purpose |
|---|---|
| `movies.minutes` | Input to total time; divided by 60 for `movie_hours` |
| `movies.watched` | Movies watched count |
| `episodes.minutes` | Input to total time; divided by 60 for `episode_hours` |
| `episodes.watched` | Episodes watched count |
| `shows.watched` | Shows watched count |
| All others | Not used in layouts |

**Derived variables (all Liquid, integer division truncates; computed once in `src/shared.liquid`):**

```liquid
{% assign movie_minutes   = movies.minutes   | default: 0 %}
{% assign episode_minutes = episodes.minutes | default: 0 %}
{% assign total_minutes   = movie_minutes | plus: episode_minutes %}
{% assign total_hours     = total_minutes | divided_by: 60 %}
{% assign total_days      = total_hours   | divided_by: 24 %}
{% assign total_weeks     = total_days    | divided_by: 7 %}
{% assign year_percent    = total_days    | times: 100 | divided_by: 365.0 | round %}
{% assign movie_hours     = movie_minutes   | divided_by: 60 %}
{% assign episode_hours   = episode_minutes | divided_by: 60 %}
```

## Markup Templates (Liquid + TRMNL directives)

### Design Decisions
- **100% pure Liquid, no JS.** Every view is static markup — days/hours/percentages are
  Liquid arithmetic. `full` and `half_horizontal` end in a single **Movies-vs-TV split
  bar** (a `progress-bar`: dark fill = Movies' share of total watch time, light remainder
  = TV, each side's % labeled). Percentages are shares of total (`movie_pct + tv_pct = 100`
  via `100 | minus: movie_pct` to avoid rounding drift). This is the only bottom visual —
  there is no user toggle.
- **5-digit protection.** Any displayed metric `>= 10000` is abbreviated to `NNk`
  (`value | divided_by: 1000 | append: 'k'`) so big watch counts/hours never overflow or
  collapse a cell. Applied in all four views.
- **Crisp dividers.** Vertical dividers between metrics use `divider--v divider--on-white`
  (border level 6) so the divisions read clearly on the white background.
- **Responsive sizing.** Text/bars carry `lg:` overrides so TRMNL X (1040×780) uses the
  extra room (larger labels, a taller 56px bar) while TRMNL OG (800×480) stays compact.
- **`data-value-fit="true"`** on all values to handle any remaining digit count gracefully.
- **`value--tnums`** on all numeric values for stable tabular alignment.
- **`| default: 0`** on every `trmnl.*` field for a safe zero-state on first load or API error.
- Cheeky tone lives in `label` and `description` elements only.

