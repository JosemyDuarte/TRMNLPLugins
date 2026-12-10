# Pregnancy — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh Pregnancy --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): the current week, e.g. "Week 39"
- **Context** (what it means; the caption): days to go and trimester, plus the progress bar
- **Source** (title bar text and icon): instance name ("Pregnancy Tracker") + the baby's name as the instance label

## Data

- **Real data came from:** polling `https://trmnlpregnancytracker.pages.dev/recipe/{{ edd }}.json` (a static JSON per due date); the mock in `.trmnlp.yml` mirrors that response.
- **Data gate:** `./scripts/check-data.sh Pregnancy` → `Data-first gate passed.` (7 paths; `date`, `current_day_of_week`, `baby_weight`, `baby_length` and `fact` are unused)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** No. The endpoint already returns flat, display-ready values.
- **Empty / error state:** No guards: the views assume the endpoint answers. If polling fails, TRMNL keeps the last good data, so there's no empty state to design. If the response shape ever changes, add `default:`s.
- **Variants** (`preview.sh --variants`): Portrait: all views hold up (labels wrap). Dark: fine; the progress bar inverts cleanly. 2-bit: fine, the bar renders as solid gray.

Data shape the views render with (from `./scripts/check-data.sh Pregnancy --shape`, using `--payload demo-payload.json` when present):

```
Data shape the views render with (source: .trmnlp.yml (+ static/polled data, transform)):
date: string (e.g. "2026-05-20")
edd: string (e.g. "2026-06-15")
progress_percentage: integer (e.g. 93)
current_week: integer (e.g. 39)
current_day_of_week: integer (e.g. 3)
trimester: integer (e.g. 3)
days_remaining: integer (e.g. 26)
baby_size: string (e.g. "Miniature Watermelon")
baby_weight: string (e.g. "N/A")
baby_length: string (e.g. "N/A")
fact: string (e.g. "Your baby might be sporting a full head of hair b)
trmnl.plugin_settings: instance_name, refresh_interval_minutes, strategy, dark_mode, no_screen_padding, polling_url, custom_fields_values
```

## Views

For each view: list the blocks, give each a share of the space, choose the main axis,
decide what gets cut, and decide what TRMNL X (`lg:`) adds.

### full: 800×480 (X 1040×780), the canvas: 2–3 zones, the most detail

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hero: week + days to go · trimester | `current_week`, `days_remaining`, `trimester` | ~45% | flex col, centered |
| Progress bar | `progress_percentage` | ~15% | `progress-bar` |
| Due date | baby size | `edd`, `baby_size` | ~40% | `grid--cols-2` |

- **Main axis:** column
- **Cut:** nothing
- **X (`lg:`):** larger hero and values

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| Week + days to go | `current_week`, `days_remaining`, `trimester` | ~33% | flex col |
| Progress bar + due date | baby size | `progress_percentage`, `edd`, `baby_size` | ~67% | flex col + `grid--cols-2` |

- **Main axis:** row
- **Cut:** trimester spelled out ("T3")
- **X (`lg:`):** larger values

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| Week + days to go | `current_week`, `days_remaining`, `trimester` | ~30% | flex col |
| Progress bar | `progress_percentage` | ~15% | `progress-bar` |
| Due date | `edd` | ~25% | flex col |
| Baby size | `baby_size` | ~25% | flex col |

- **Main axis:** column
- **Cut:** nothing
- **X (`lg:`):** larger values

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Week | `current_week` | ~45% | flex col |
| Days left · % + bar | `days_remaining`, `progress_percentage` | ~30% | `progress-bar` |
| Baby size | `baby_size` | ~25% | label |

- **Main axis:** column
- **Cut:** due date, trimester
- **X (`lg:`):** larger hero
