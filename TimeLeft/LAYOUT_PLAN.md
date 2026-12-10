# TimeLeft — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh TimeLeft --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): time left in the current hour, week, month and year
- **Context** (what it means; the caption): a progress bar (or day dots for the week) for each period
- **Source** (title bar text and icon): "Time Left" + today's date as the instance label

## Data

- **Real data came from:** no external data: everything is computed in Liquid from the render time and `trmnl.user.utc_offset`. The only custom field is `author_bio`.
- **Data gate:** `./scripts/check-data.sh TimeLeft` → `Data-first gate passed.` (3 paths, all platform-provided)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** No. There's no payload; the values depend on the render-time clock.
- **Empty / error state:** Not applicable: there's always a current time. The screenshots change on every render for the same reason.
- **Variants** (`preview.sh --variants`): Portrait: works; half_vertical stacks Hour / Week / Month / Year in one column (`portrait:flex--col` on both rows, vertical dividers `portrait:hidden`), so the week dots have the full width. Dark: fine, bars and dots invert cleanly. 2-bit: fine.

Data shape the views render with (from `./scripts/check-data.sh TimeLeft --shape`, using `--payload demo-payload.json` when present):

```
Data shape the views render with (source: .trmnlp.yml (+ static/polled data, transform)):
trmnl.plugin_settings: instance_name, refresh_interval_minutes, strategy, dark_mode, no_screen_padding, custom_fields_values
```

## Views

For each view: list the blocks, give each a share of the space, choose the main axis,
decide what gets cut, and decide what TRMNL X (`lg:`) adds.

### full: 800×480 (X 1040×780), the canvas: 2–3 zones, the most detail

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hour: hrs left + bar | now, `utc_offset` | ¼ | grid cell |
| Week: days left + 7 day dots | now | ¼ | grid cell |
| Month: days left + bar | now | ¼ | grid cell |
| Year: days left + bar | now | ¼ | grid cell |

- **Main axis:** 2×2 grid
- **Cut:** nothing
- **X (`lg:`):** larger values

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hour | Week | Month | Year | now | ¼ each | `grid--cols-4` |

- **Main axis:** row
- **Cut:** full weekday names (single letters)
- **X (`lg:`):** larger values

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hour | Week | now | ½ height | `grid--cols-2` |
| Month | Year | now | ½ height | `grid--cols-2` |

- **Main axis:** 2×2 grid
- **Cut:** nothing
- **X (`lg:`):** larger values

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hour · Week · Month counts | now | ~75% | 2×2 grid, inline "N HRS LEFT" |
| Year: % + bar | now | ~25% | `progress-bar` |

- **Main axis:** 2×2 grid
- **Cut:** most bars and the week dots
- **X (`lg:`):** larger values
