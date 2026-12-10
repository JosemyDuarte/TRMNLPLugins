# Reminders Plugin — Agent Knowledge Base

## Purpose

TRMNL e-ink display plugin for Apple Reminders. Shows reminders bucketed into three columns: **Overdue**, **Today**, and **Upcoming**. All four views use the current data schema and the timezone-aware bucketing below.

## Data Schema

### `{{ reminders }}` — flat array, each item:

| Field | Type | Notes |
|---|---|---|
| `title` | string | Display name of the reminder |
| `notes` | string | May be `""` (empty string) |
| `priority` | integer | 0=none, 1=high (`!!!`), 5=medium (`!!`), 9=low (`!`) |
| `list_name` | string | Name of the Reminders list |
| `reminder_identifier` | string | UUID |
| `due_date` | string or absent | ISO 8601 UTC, e.g. `"2026-07-04T22:00:00.000Z"`. **Field may be completely absent** from the payload — not just `null`. |

### `{{ trmnl }}` object (relevant fields):

```
trmnl.user.utc_offset          — seconds offset from UTC (e.g. 7200 = UTC+2)
trmnl.user.locale              — locale string for l_date/l_word filters
trmnl.user.name                — full name
trmnl.system.timestamp_utc     — current Unix timestamp in UTC (integer)
trmnl.plugin_settings.instance_name
trmnl.plugin_settings.custom_fields_values.*  — user-configurable settings (see below)
```

### Custom fields:

| Key | Values |
|---|---|
| `date_format` | `"2025-01-31"`, `"31/01/2025"`, `"01/31/2025"`, `"31_jan_2025"` |
| `time_format` | `"12_hours"`, `"24_hours_(no_leading_zeroes_8:45)"`, `"24_hours_(leading_zeroes_08:45)"` |
| `date_day_name` | `true` / `false` — prepends `%a, ` to date_format |
| `group_upcoming_by_day` | `true` / `false` (default `true`) — full view only: group Upcoming under a bold day header with dividers; when `false` each Upcoming row shows its own date in the meta line instead. No effect when `show_dates_and_times` is `false` (no dates or headers are shown) |
| `show_notes` | `true` / `false` |
| `show_dates_and_times` | `true` / `false` |
| `show_list_names` | `true` / `false` |
| `show_any_time` | `true` / `false` (default `true`) — show the "Any time" label on undated reminders (full view: the "Any time" group header and its divider). No effect when `show_dates_and_times` is `false` |
| `title_lines` | numeric string — passed to `data-clamp` |
| `note_lines` | numeric string — passed to `data-clamp` |
| `right_label` | `"attribution"` / `"your_name"` / absent |
| `author_bio` | Display-only field ("About This Plugin" text on the settings form); not read by the views |
| `webhook_url` | Display-only `copyable_webhook_url` field; shows the URL for pushing data from a custom Apple Shortcut; not read by the views |

## Critical Liquid Quirks

### `blank` vs `empty`

- `blank` — covers nil, false, and empty string `""`. Use this to guard against absent fields.
- `empty` — only matches the literal empty string `""`. **Does NOT catch nil.**
- **Always use `!= blank` / `== blank` when checking `item.due_date`**, since the field can be completely absent (nil), not just `""`.
- Using `!= empty` on a nil field evaluates to `true`, causing downstream filters like `l_date` to receive nil → `Liquid error: internal`.

### `l_date` filter

TRMNL custom filter for locale-aware date formatting.
- Signature: `value | l_date: format_string, locale`
- **Crashes with "internal" error if called on nil.** Always guard with `{% if item.due_date != blank %}` before calling `l_date`.
- **Does NOT apply timezone conversion.** Passing a raw UTC `due_date` string will display the UTC date/time, not the user's local date/time. Always use the pre-computed `item_local_ts` with the standard `date:` filter for display (see below).

### Timezone-aware date comparison

`trmnl.system.timestamp_utc` is a Unix timestamp in UTC. `item.due_date` is an ISO 8601 UTC string. To compare them in the user's local timezone:

```liquid
{% assign today_local_ts = trmnl.system.timestamp_utc | plus: trmnl.user.utc_offset %}
{% assign today_date_str = today_local_ts | date: "%Y-%m-%d" %}

{% assign item_utc_ts = item.due_date | date: "%s" %}
{% assign item_local_ts = item_utc_ts | plus: trmnl.user.utc_offset %}
{% assign item_date_str = item_local_ts | date: "%Y-%m-%d" %}
```

`date: "%s"` converts an ISO 8601 string to a Unix timestamp. ISO 8601 with milliseconds (`...000Z`) works fine.

**Always use `item_local_ts | date: format` for display** — not `item.due_date | l_date: format, locale`. For "no time" all-day reminders, Apple sends midnight local as UTC (e.g. `22:00:00.000Z` for UTC+2 users). `l_date` on the raw UTC string would show the wrong day/time.

For Today's time display, detect all-day reminders via modulo instead of a string comparison:
```liquid
{% assign time_mod = item_local_ts | modulo: 86400 %}
{% if time_mod != 0 %}
  <span ...>{{ item_local_ts | date: time_format }}</span>
{% endif %}
```
`item_local_ts % 86400 == 0` means midnight in the user's local timezone (since the UTC offset was already added).

### Sorting

`sort_natural: "due_date"` is used (not `sort:`) because some items lack `due_date` entirely (nil). `sort_natural` converts values to strings first — nil becomes `""` which sorts before any date string, so nil items sort first. Since all three capture blocks skip nil items via `{% if item.due_date != blank %}`, nil items in `sorted_reminders` are simply iterated past without rendering.

### Notes emptiness check

Use `item.notes != empty` (not `!= blank`) for notes — the field is always present as a string, never nil. `!= empty` correctly distinguishes `""` from a non-empty note.

## Bucketing Logic

```
sorted_reminders = reminders | sort_natural: "due_date"

overdue:  item.due_date != blank  AND  item_date_str < today_date_str
today:    (1) item.due_date != blank AND item_date_str == today_date_str  [from sorted_reminders, timed items first]
          (2) item.due_date == blank  [from reminders, undated items at bottom]
upcoming: item.due_date != blank  AND  item_date_str > today_date_str
```

Sort order per column:
- **Overdue**: oldest first (ascending `due_date`)
- **Today**: timed items by ascending time, undated items after
- **Upcoming**: nearest first (ascending `due_date`)

## Portrait Mode

On portrait-width screens, only two of the three columns show. Logic:
- If `overdue_html == blank` → hide Overdue column, show Upcoming
- Else → show Overdue column, hide Upcoming
- Today is always visible

```liquid
{% if overdue_html == blank %}
  assign overdue_portrait = "portrait:hidden"
  assign upcoming_portrait = ""
{% else %}
  assign overdue_portrait = ""
  assign upcoming_portrait = "portrait:hidden"
{% endif %}
```

## `{% capture %}` Pattern

All three column bodies are pre-built into string variables (`overdue_html`, `today_html`, `future_html`) before the layout HTML. This lets us check `== blank` to decide between showing content or an empty-state image/message.

## `.trmnlp.yml` Mock Data

Located at `Reminders/.trmnlp.yml`. Contains a realistic payload including:
- Two reminders with no `due_date` (go to Today)
- One reminder with a future `due_date` (goes to Upcoming)
- `utc_offset: 7200` (UTC+2, Madrid)
- `timestamp_utc` set to a Saturday afternoon to give a stable "today"

To test overdue items, add a reminder with `due_date` before the current `timestamp_utc` value.

## Preview

```bash
bash scripts/preview.sh Reminders
```

Outputs PNGs to `Reminders/previews/` (the PNGs are committed). Run after every template change.

## Payload size (`src/transform.js`)

The webhook body from the companion app can be hundreds of KB. `transform.js` runs in
TRMNL's Serverless VM (`serverless_language: javascript`) and shrinks it to a ~4.6kb budget,
because the *stored* result is capped at 5kb on the free plan. It drops unused fields, then
shortens notes (300 → 120 → 60 → none) and keeps fewer reminders per group (oldest overdue,
around now, undated, nearest upcoming) until it fits. The user's timezone is not available
there, so "around now" is ±12h of UTC now. Views still bucket in the user's timezone.
