# TodayAgenda — Layout Plan

<!-- Planning gate (TEMPLATE_GUIDE.md §15). Keep current when a view's structure changes. -->

## The 3-second read

- **What** (the one number or thing): what is on today: today's events and the reminders still to do (overdue, due today or undated).
- **Context** (what it means; the caption): the next 3 days of events beside it, each under a day name and number.
- **Source** (title bar text and icon): calendar icon, instance name, and the full local date on the right.

## Data

- **Real data came from:** Plugin Merge of `apple_calendar_323510` (native Calendar plugin, Data Provider "iPhone App" via TRMNL Companion) and `private_plugin_374300` (Apple Reminders webhook plugin, data under `merge_variables.reminders`). `demo-payload.json` mirrors the real shape captured from Edit Markup > Your Variables, with synthetic values (no personal data).
- **Data gate:** `Data-first gate passed.` (mock and `--payload demo-payload.json`)
- **framework_version:** 3.4.7
- **Transform needed?** No. Plugin Merge has no transform. Filtering lives in two `render` templates in `shared.liquid` (`day_events`, `reminder_items`) so all views share it.
- **Empty / error state:** full and half_horizontal: a centered calendar-check icon with "Nothing else for today" in the today column (full, half_horizontal) and, on other days, a smaller sun icon with "Free" and "Nothing planned" (full, half_horizontal). half_vertical: the Today and Reminders headers stay with a message (wrapped in `.item`, or the overflow engine drops an empty group header); empty upcoming days are skipped. quadrant: "All clear".
- **Variants** (`preview.sh --variants`): portrait broke the 5-column grid (unreadable), fixed with a 12-column grid that wraps to Today+Reminders over the 3 days. Dark mode is not used (`dark_mode: 'no'`). 2-bit reads fine.

Filtering rules:
- Timed events that already ended (`end_full` before now) are hidden; all-day events stay all day.
- Today = `trmnl.system.timestamp_utc + trmnl.user.utc_offset`; days 1-3 add 86400s each.
- Event on day D: starts on D, or started earlier and ends after D (an end at 00:00 is exclusive). All-day first, then timed by start. Continuations show "to HH:MM".
- Reminders: overdue first (oldest first, filled "Nd late" pill), then local due date == today (in time order), then undated. Future reminders are not shown.

Data shape the views render with (from `./scripts/check-data.sh TodayAgenda --shape`, using `--payload demo-payload.json` when present):

```
Data shape the views render with (source: demo-payload.json):
apple_calendar_323510: object
  tz: string (e.g. "Europe/Madrid")
  events: array[4] of object
    end: string (e.g. "10:50")
    start: string (e.g. "09:50")
    status: string (e.g. "confirmed")
    all_day: falseclass (e.g. false)
    calname: string (e.g. "00000000-0000-0000-0000-000000000001")
    summary: string (e.g. "Quarterly planning")
    end_full: string (e.g. "2026-12-02T10:50:00.000+01:00")
    date_time: string (e.g. "2026-12-02T09:50:00.000+01:00")
    start_full: string (e.g. "2026-12-02T09:50:00.000+01:00")
    description: string (e.g. "")
    feed_position: integer (e.g. 9)
    background_color: string (e.g. "#FA573C")
  first_day: integer (e.g. 1)
  zoom_mode: trueclass (e.g. true)
  fixed_week: falseclass (e.g. false)
  date_format: string (e.g. "%a, %b %-d")
  scroll_time: string (e.g. "09:00:00")
  time_format: string (e.g. "24_hrs")
  today_in_tz: string (e.g. "2026-12-01T00:00:00.000+01:00")
  event_layout: string (e.g. "three_day_week")
  month_header: falseclass (e.g. false)
  shade_weekends: trueclass (e.g. true)
  colorize_events: trueclass (e.g. true)
  highlight_today: trueclass (e.g. true)
  scroll_time_end: string (e.g. "21:00:00")
  auto_scroll_time: trueclass (e.g. true)
  quadrant_columns: integer (e.g. 2)
  title_bar_always: falseclass (e.g. false)
  event_time_inline: falseclass (e.g. false)
  show_week_numbers: falseclass (e.g. false)
  include_event_time: trueclass (e.g. true)
  now_indicator_span: string (e.g. "current_day")
  show_now_indicator: trueclass (e.g. true)
  vertical_alignment: string (e.g. "center")
  week_header_format: string (e.g. "%a, %b %-d")
  include_description: falseclass (e.g. false)
  now_indicator_layer: string (e.g. "behind_events")
  rolling_advancement: string (e.g. "week")
  auto_scroll_time_end: trueclass (e.g. true)
  event_start_time_only: falseclass (e.g. false)
private_plugin_374300: object
  merge_variables: object
    reminders: array[10] of object
      notes: string (e.g. "")
      title: string (e.g. "Book a restaurant")
      due_date: string (e.g. "2026-11-29T23:00:00.000Z")
      priority: integer (e.g. 0)
      list_name: string (e.g. "Home")
trmnl.plugin_settings: instance_name, refresh_interval_minutes, strategy, dark_mode, no_screen_padding, custom_fields_values
```

## Views

Visual reference: the "Today: Calendar" recipe (light mode). Shared pieces in `shared.liquid`:
`dot_number` (5x7 dot-matrix digits as inline SVG, standing in for the reference's dotted
numerals, since custom typefaces need an inline style), `day_events` (styles: column / side / row),
`reminder_items` (column / row / side) and `mini_month`. Overflow lists sit in a `stretch-y` wrapper,
because the overflow engine measures the parent's height, and every list entry is an `.item` (the engine only hides `.item` children).

### full: 800×480 (X 1040×780)

| Block | Data | Share | Organizer |
|---|---|---|---|
| Today sidebar: gray month/weekday header, big dotted day number, one list with today's events then reminders (overdue, due today or undated; time or "Nd late" on the right). Mini month at the bottom of the sidebar | day_events(day0, side) + reminder_items(day0, side) | 1/3, outlined | flex col; list `data-overflow` |
| Tomorrow and the day after (weekday + dotted day number, gray time chips): events, then the reminders due that day (`exact: true`: no overdue, no undated) | day_events(day1..2, column) + reminder_items(day1..2, column, exact) | 1/3 each (equal width with today) | grid cells split by a vertical divider |

- **Main axis:** row. No title bar, like the reference.
- **Cut:** trailing items per list ("and N more").
- **X (`lg:`):** larger labels, titles and dot numbers. **Portrait:** the two day columns stack (`portrait:grid--cols-1`).

### half_horizontal: 800×240

| Block | Data | Share | Organizer |
|---|---|---|---|
| Today (events + reminders: overdue, due today, undated) | day_events(day0, side) + reminder_items(day0, side) | 1/3 | layout child |
| Tomorrow, the day after (events + reminders due that day) | chip over a 1-line title; reminders as one-line rows | 1/3 each | layout children split by vertical dividers |

- **Main axis:** row.
- **Cut:** date header, second title lines, trailing items.
- **X (`lg:`):** larger labels and dot numbers.

### half_vertical: 400×480

| Block | Data | Share | Organizer |
|---|---|---|---|
| Outlined date header (month, weekday, dotted day) | day0 | content | flex row |
| Today's events | day_events(day0, side) | half the rest | overflow region |
| TO DO (header + count) | reminder_items(day0, row) | half the rest | overflow region |

- **Main axis:** column.
- **Cut:** the next 3 days (no room left after today and reminders).
- **X (`lg:`):** larger labels and dot number.

### quadrant: 400×240

| Block | Data | Share | Organizer |
|---|---|---|---|
| Date block (month, weekday, dotted day) | day0 | 30cqw | outlined flex col |
| Today's events, then TO DO | one-line items | rest, split in half | two overflow regions |

- **Main axis:** row.
- **Cut:** the next 3 days; trailing items. "All clear" when both lists are empty.
- **X (`lg:`):** larger labels and dot number.
