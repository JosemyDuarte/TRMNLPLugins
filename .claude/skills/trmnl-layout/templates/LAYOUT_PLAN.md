# {{PLUGIN}} — Layout Plan

<!--
Planning gate (TEMPLATE_GUIDE.md §15). Fill this in BEFORE writing or restructuring
markup, and keep it current when a view's structure changes.
Replace every TODO. `./scripts/plan.sh {{PLUGIN}} --check` fails while any TODO remains.
-->

## The 3-second read

A glance from across the room should answer:

- **What** (the one number or thing): TODO
- **Context** (what it means; the caption): TODO
- **Source** (title bar text and icon): TODO

## Data

- **Real data came from:** TODO <!-- API response / demo-payload.json / webhook client / static custom fields -->
- **Data gate:** TODO <!-- paste the last line of ./scripts/check-data.sh {{PLUGIN}} [--payload FILE] -->
- **framework_version:** {{FRAMEWORK_VERSION}} <!-- classes newer than this do nothing; see KnowledgeBase/FRAMEWORK.md -->
- **Transform needed?** TODO <!-- yes if nested 3+ levels, needs sort/filter/aggregate, or every view repeats the same Liquid math -->
- **Empty / error state:** TODO <!-- what each view shows when the data is missing or zero -->
- **Variants** (`preview.sh --variants`): TODO <!-- what portrait, dark mode and 2-bit showed, and what was fixed or accepted -->

Data shape the views render with (from `./scripts/check-data.sh {{PLUGIN}} --shape`, using `--payload demo-payload.json` when present):

```
{{DATA_SHAPE}}
```

## Views

For each view: list the blocks, give each a share of the space, choose the main axis,
decide what gets cut, and decide what TRMNL X (`lg:`) adds.

### full: 800×480 (X 1040×780), the canvas: 2–3 zones, the most detail

| Block | Data | Share | Organizer |
|---|---|---|---|
| TODO | TODO | TODO | TODO |

- **Main axis:** TODO
- **Cut:** TODO
- **X (`lg:`):** TODO

### half_horizontal: 800×240 (~144px of content), a shelf: side by side, stack nothing

| Block | Data | Share | Organizer |
|---|---|---|---|
| TODO | TODO | TODO | TODO |

- **Main axis:** TODO
- **Cut:** TODO
- **X (`lg:`):** TODO

### half_vertical: 400×480, a newspaper column: stack everything

| Block | Data | Share | Organizer |
|---|---|---|---|
| TODO | TODO | TODO | TODO |

- **Main axis:** TODO
- **Cut:** TODO
- **X (`lg:`):** TODO

### quadrant: 400×240 (~144px of content), a postcard: one thing shown well

| Block | Data | Share | Organizer |
|---|---|---|---|
| TODO | TODO | TODO | TODO |

- **Main axis:** TODO
- **Cut:** TODO
- **X (`lg:`):** TODO
