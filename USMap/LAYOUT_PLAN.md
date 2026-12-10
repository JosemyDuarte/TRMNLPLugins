# USMap — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh USMap --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): which states are visited (the filled map)
- **Context** (what it means; the caption): the count, e.g. "5 of 50 states visited"
- **Source** (title bar text and icon): instance name + count in the title bar ("US States Visited 5 / 50"), map icon

## Data

- **Real data came from:** static: a `visited` multi-select custom field of state codes, mocked in `.trmnlp.yml`. The SVG map lives in `src/shared.liquid` as a `us_map` partial.
- **Data gate:** `./scripts/check-data.sh USMap` → `Data-first gate passed.` (3 paths)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** No. One flat list of codes.
- **Empty / error state:** `vcount == 0` shows "No states selected yet" / "Choose states in settings" over a blank map.
- **Variants** (`preview.sh --variants`): 2-bit fine. **Dark: visited states disappear**: they're painted solid black in the SVG, which doesn't invert, so they match the dark background (same in the quadrant tiles). Fix by painting fills with framework colors (e.g. `TRMNLPaint` or `currentColor`). Portrait: full and half_vertical draw the map full width and stack a larger "N of 50" stat under it (`portrait:` value/label sizes, `portrait:gap--xlarge`), centered; the map's fixed aspect ratio still leaves some space above and below. The title-bar count is hidden in the narrow portrait views (half_vertical, quadrant) where it was cut off. Known limit: the quadrant tile grid is a wide 324x189 SVG, so in the 240px portrait quadrant it stays small; a taller tile arrangement would be a redesign.

Data shape the views render with (from `./scripts/check-data.sh USMap --shape`, using `--payload demo-payload.json` when present):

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
| Map | `visited` | ~100% | SVG partial |

- **Main axis:** column
- **Cut:** the count lives in the title bar
- **X (`lg:`):** larger map

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| Count: 5 · of 50 · % | `visited` | ~15% | flex col |
| Map | `visited` | ~85% | SVG partial |

- **Main axis:** row
- **Cut:** nothing
- **X (`lg:`):** larger

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| Map | `visited` | ~65% | SVG partial |
| Count + % explored | `visited` | ~35% | flex row |

- **Main axis:** column
- **Cut:** nothing
- **X (`lg:`):** larger

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Equal-size state tile grid + legend | `visited` | ~100% | grid of labeled tiles |

- **Main axis:** column
- **Cut:** the geographic map (tiles keep small states readable)
- **X (`lg:`):** larger tiles
