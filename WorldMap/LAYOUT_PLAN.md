# WorldMap — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh WorldMap --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): which countries are visited (the filled map)
- **Context** (what it means; the caption): the count, e.g. "23 of 195" and % explored
- **Source** (title bar text and icon): instance name + "23 / 195" in the title bar, map icon

## Data

- **Real data came from:** static: a `visited` string custom field of ISO 3166-1 alpha-2 codes with optional colors (`us:red,ca,...`), mocked in `.trmnlp.yml`.
- **Data gate:** `./scripts/check-data.sh WorldMap` → `Data-first gate passed.` (4 paths)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** No. One string, parsed in Liquid.
- **Empty / error state:** `vcount == 0` shows "No countries yet — add ISO codes in settings".
- **Variants** (`preview.sh --variants`): **Dark: visited countries disappear**: their black fill comes from the view's `<style>` and doesn't invert. 2-bit: per-country colors become distinct grays, which works well. Portrait: full adds the count ("N of 195 countries visited") and the Explored progress bar under the map (`hidden portrait:flex`), so the height left over by the width-limited map carries the stat instead of empty bands. half_vertical uses larger labels and spacing. The title-bar count is hidden in the narrow portrait half_vertical and quadrant, where it was cut off.

Data shape the views render with (from `./scripts/check-data.sh WorldMap --shape`, using `--payload demo-payload.json` when present):

```
Data shape the views render with (source: .trmnlp.yml (+ static/polled data, transform)):
trmnl.plugin_settings: instance_name, refresh_interval_minutes, strategy, dark_mode, no_screen_padding, icon_url, custom_fields_values
```

## Views

For each view: list the blocks, give each a share of the space, choose the main axis,
decide what gets cut, and decide what TRMNL X (`lg:`) adds.

### full: 800×480 (X 1040×780), the canvas: 2–3 zones, the most detail

| Block | Data | Share | Organizer |
|---|---|---|---|
| World map | `visited` | ~100% | inline SVG + `<style>` fills |

- **Main axis:** column
- **Cut:** count and % (in the title bar instead)
- **X (`lg:`):** larger map

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| Visited count · of 195 · % explored | `visited` | ~18% | flex col |
| Map, cropped to the populated latitudes | `visited` | ~82% | inline SVG |

- **Main axis:** row
- **Cut:** nothing
- **X (`lg:`):** larger

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| World map (fills the leftover height, cropped at the sides like half_horizontal) | `visited` | ~50% (more in portrait) | inline SVG, `fit: "slice"` |
| Count + "of 195 countries visited" | `visited` | ~30% | flex row (column in portrait) |
| Explored % bar | `visited` | ~15% | `progress-bar` |

- **Main axis:** column
- **Cut:** nothing
- **X (`lg:`):** larger count; the stats block keeps its natural height so the map takes all leftover height (no tall empty band)

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Count hero + of 195 | `visited` | ~100% | flex col |

- **Main axis:** column
- **Cut:** the map and the bar
- **X (`lg:`):** larger hero
