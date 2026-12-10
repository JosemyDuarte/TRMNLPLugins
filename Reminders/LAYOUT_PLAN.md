# Reminders — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh Reminders --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): how much is overdue and due today (the Overdue / Today counts)
- **Context** (what it means; the caption): the reminder titles with lateness or time, then what's upcoming
- **Source** (title bar text and icon): "Apple Reminders" + Apple icon; instance label is the user's name or an attribution (`right_label`)

## Data

- **Real data came from:** webhook from the TRMNL iOS companion app (Apple Reminders sync). `reminders[]` with `title`, `notes`, `due_date`, `priority`, `list_name`, bucketed into Overdue / Today / Upcoming in Liquid using `trmnl.system.timestamp_utc` and `trmnl.user.utc_offset`. Display options come from custom fields (`title_lines`, `show_notes`, `group_upcoming_by_day`, …).
- **Data gate:** `./scripts/check-data.sh Reminders` → `Data-first gate passed.` (20 paths)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** Considered, but no. Bucketing depends on the render-time clock and the user's timezone, which a webhook-time transform can't know.
- **Empty / error state:** Each column shows its own empty message when its bucket is empty (`future_html == blank` etc.), and undated items go under "Any time" in Today.
- **Variants** (`preview.sh --variants`): 2-bit fine. Dark: the Apple icon **vanishes** (black icon on a dark title bar). Use `image--adaptive` or a light icon. Portrait: full stacks Overdue, Today and Upcoming (`portrait:layout--col`); the non-empty sections share the height and are trimmed by the overflow engine with an "And N more" counter, while an empty section shrinks to its message (`portrait:h--auto portrait:grow-0`, and its empty-state block drops the fixed `h--56` spacing). half_vertical renders every row, hides the ones past the landscape budget (`hidden portrait:flex`), and lets the overflow engine trim each stacked section in portrait (an empty Overdue or Today section takes only its message's height); the hand-made "+N more" labels are landscape-only. The engine only trims direct `.item` / `.label` children, so row visibility classes sit on `.item` itself.

Data shape the views render with (from `./scripts/check-data.sh Reminders --shape`, using `--payload demo-payload.json` when present):

```
Data shape the views render with (source: .trmnlp.yml (+ static/polled data, transform)):
reminders: array[26] of object
  title: string (e.g. "Renovar seguro del coche")
  notes: string (e.g. "Comparar precios en comparador online antes de re)
  due_date: string (e.g. "2026-06-05T10:00:00.000Z")
  priority: integer (e.g. 1)
  list_name: string (e.g. "Personal")
  reminder_identifier: string (e.g. "A1B2C3D4-0001-0001-0001-000000000001")
trmnl.plugin_settings: instance_name, refresh_interval_minutes, strategy, dark_mode, no_screen_padding, custom_fields_values
```

## Views

For each view: list the blocks, give each a share of the space, choose the main axis,
decide what gets cut, and decide what TRMNL X (`lg:`) adds.

### full: 800×480 (X 1040×780), the canvas: 2–3 zones, the most detail

| Block | Data | Share | Organizer |
|---|---|---|---|
| Overdue column | `reminders[]` with past `due_date` | ⅓ | item list + count chip |
| Today column (+ "Any time") | today's / undated `reminders[]` | ⅓ | item list |
| Upcoming column, grouped by day (optional) | future `reminders[]` | ⅓ | item list + "And N more" |

- **Main axis:** row of three columns
- **Cut:** nothing; notes and list names follow the settings
- **X (`lg:`):** more rows fit; same structure

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| Overdue | Today | Upcoming (3 rows each) | `reminders[]` | ⅓ each | three columns, "+N more" footers |

- **Main axis:** row
- **Cut:** notes, "Any time" header, day grouping
- **X (`lg:`):** larger text

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| Overdue (4 rows) | past `reminders[]` | ~45% | item list + "+N more overdue" |
| Today (2 rows) | today's `reminders[]` | ~30% | item list + "+N more today" |
| Upcoming (count only) | future `reminders[]` | ~15% | header + "N upcoming" |

- **Main axis:** column
- **Cut:** upcoming item rows (count only)
- **X (`lg:`):** more rows per section

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Overdue alert line | overdue count | ~15% | label |
| Today (3 rows, time + title) | today's `reminders[]` | ~85% | item list + "+N more today" |

- **Main axis:** column
- **Cut:** Upcoming, notes, list names
- **X (`lg:`):** larger rows
