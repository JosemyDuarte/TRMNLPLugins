# EspressoRecipe — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh EspressoRecipe --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): the recipe ratio, e.g. "18g → 36g"
- **Context** (what it means; the caption): extraction time and grind setting, plus the bean ("Yirgacheffe Natural")
- **Source** (title bar text and icon): "Espresso Recipe" + the TRMNL render icon

## Data

- **Real data came from:** static custom fields (`bean_name`, `origin`, `roast_date`, `dose_g`, `yield_g`, `time_s`, `grind_setting`, `notes`), mocked under `custom_fields_values` in `.trmnlp.yml`.
- **Data gate:** `./scripts/check-data.sh EspressoRecipe` → `Data-first gate passed.` (10 paths)
- **framework_version:** 3.4.6 <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** No. Flat custom fields; the only derivation is joining dose → yield.
- **Empty / error state:** Every field has a `default:` fallback (`--`, `Bean name`, `Origin`, "Add tasting notes or reminders."), so an unconfigured plugin renders placeholders rather than blanks.
- **Variants** (`preview.sh --variants`): 2-bit fine. Dark: fine except the title-bar icon nearly vanishes (dark icon on a dark bar; `image--adaptive` would fix it). Portrait: the 2-column stat grids stack to one column (`portrait:grid--cols-1`), and the roast date uses `data-value-fit`, so nothing clips.

Data shape the views render with (from `./scripts/check-data.sh EspressoRecipe --shape`, using `--payload demo-payload.json` when present):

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
| Bean header: origin + name | `origin`, `bean_name` | ~25% | flex col |
| Stat grid: ratio, extraction, roast date, grind | `dose_g`, `yield_g`, `time_s`, `roast_date`, `grind_setting` | ~55% | `grid--cols-2` of items |
| Tasting notes | `notes` | ~20% | item |

- **Main axis:** column
- **Cut:** nothing; the full recipe
- **X (`lg:`):** values and labels one tier up

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| Stat row: ratio, extraction, grind | `dose_g`, `yield_g`, `time_s`, `grind_setting` | ~50% | `grid--cols-3` |
| Roast date + origin | `roast_date`, `origin` | ~30% | `grid--cols-2` |
| Bean + notes (1 line each) | `bean_name`, `notes` | ~20% | flex col, clamped |

- **Main axis:** column of horizontal strips
- **Cut:** the bean header block (bean name moves into the title bar instance)
- **X (`lg:`):** larger values

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| Bean header | `origin`, `bean_name` | ~25% | flex col |
| Ratio | extraction + grind | `dose_g`, `yield_g`, `time_s`, `grind_setting` | ~40% | `grid--cols-2` |
| Roast date + tasting notes | `roast_date`, `notes` | ~35% | item |

- **Main axis:** column
- **Cut:** nothing; grind folds into the extraction cell
- **X (`lg:`):** larger values

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| Hero: ratio | `dose_g`, `yield_g` | ~55% | item |
| Extraction · grind, bean, origin · date | `time_s`, `grind_setting`, `bean_name`, `origin`, `roast_date` | ~45% | item, small lines |

- **Main axis:** column
- **Cut:** tasting notes
- **X (`lg:`):** hero one tier up
