---
name: trmnl-layout
description: >
  Use this skill whenever writing, editing, or improving TRMNL plugin layouts.
  Trigger on any request to: build a new TRMNL plugin, add or fix a view (full/half/quadrant),
  improve how a plugin looks on screen, write `.trmnlp.yml` mock data, or iterate on layout
  appearance. Even if the user just says "make a TRMNL plugin for X" or "this view looks bad" —
  always invoke this skill first. It encodes Framework 3.4 layout rules, the 4-view mandate,
  the data-first and proportioning gates, the visual iteration loop with preview.sh, and
  cross-device requirements for TRMNL OG and TRMNL X.
---

# TRMNL Layout Skill

Target: **TRMNL Framework 3.4**. The source of truth is https://trmnl.com/framework/docs/3.4.
The local verified reference is `KnowledgeBase/FRAMEWORK.md`, which wins over every other local
file, including the bundled TRMNL guides, wherever they disagree.

Every plugin has:
```
{Plugin}/
├── src/
│   ├── full.liquid  half_horizontal.liquid  half_vertical.liquid  quadrant.liquid   # all 4 required
│   ├── shared.liquid        # optional: icon, partials, computed vars shared by all views
│   ├── transform.js         # optional: reshape polling/webhook data before Liquid
│   └── settings.yml         # strategy, framework_version, custom_fields, id
├── .trmnlp.yml              # local mock data (not uploaded)
├── demo-payload.json        # a captured real payload (API response / webhook body)
└── LAYOUT_PLAN.md           # the per-view plan (scripts/plan.sh); keep it current
```

---

## Workflow

Run these steps in order. Each step gates the next.

### 1. Load knowledge
- Read `KnowledgeBase/FRAMEWORK.md` (classes, engines, devices, known errors in the bundled guides).
- Read `references/patterns.md` (in this skill) for skeletons and building blocks.
- Read as needed: `TEMPLATE_GUIDE.md` §15 (view adaptation) and §16 (e-ink design rules);
  `LIQUID_AND_DATA.md`; `JS_PATTERNS.md` for any script, chart or map; `PLUGIN_TYPES.md` for a new plugin.
- For any class or attribute not covered locally, read the official page
  (`https://trmnl.com/framework/docs/3.4/<page>.md`, or `KnowledgeBase/official/3.4/` after
  `./scripts/fetch-framework-docs.sh`). Don't guess class names: names that don't exist fail silently.
- When editing an existing plugin, read all of its `src/*` files first, and note its
  `framework_version` (newer classes do nothing on older pins; see FRAMEWORK.md).

### 2. Data first (gate)
Don't write markup until you know the real data shape. This is TRMNL's own hard gate.
- Get a real payload: the API response, a webhook body, or the user. Save it as
  `{Plugin}/demo-payload.json`. For static plugins, use the custom fields in `settings.yml`.
- See the shape the views will render with:
  `./scripts/check-data.sh {Plugin} --shape --payload demo-payload.json` (or omit `--payload` to see
  the `.trmnlp.yml` mock). This is the local equivalent of TRMNL's `show_merge_variables`, and it
  runs `src/transform.js` the way TRMNL does.
- If the data is deeply nested, needs sorting/filtering/aggregation, or every view would repeat
  the same Liquid math, put that logic in `src/transform.js` (see `AGENT_PROMPT.md` → transform)
  or, for simple derived values, `src/shared.liquid`.
- Make `.trmnlp.yml` mirror the real shape. If the shape is unclear, ask the user; don't invent
  field names.
- **Gate:** after writing views, `./scripts/check-data.sh {Plugin} [--payload demo-payload.json]`
  must print `Data-first gate passed.`, meaning every variable the views read exists in the data.

### 3. Pick a reference
Pick the closest existing plugin from the table in `KnowledgeBase/INDEX.md` (list → Reminders,
stats/progress → TimeLeft or Pregnancy, map → USMap). Copy its structure, but take class names from
`FRAMEWORK.md`, since no plugin follows every 3.4 practice yet.

### 4. Plan proportions (gate)
Run `./scripts/plan.sh {Plugin}`. It creates `{Plugin}/LAYOUT_PLAN.md` from
`templates/LAYOUT_PLAN.md`, pre-filled with the plugin's `framework_version` and real data shape.
Fill it in **before** writing markup:
- the 3-second read (what / context / source),
- the data source and the empty state,
- then for **each** of the 4 views: the blocks, each block's share of the space, which data
  feeds it, the organizer (grid / flex / columns), the main axis, what gets cut, and what X adds.

Use the per-view strategy below and `TEMPLATE_GUIDE.md` §15. Skipping this is the #1 cause of
wasted render loops. **Gate:** `./scripts/plan.sh {Plugin} --check` passes (no TODOs left).
When editing an existing plugin, read its plan first and update it whenever a view's structure
changes. Commit the plan with the plugin. See `TraktWastedTime/LAYOUT_PLAN.md` for a filled example.

### 5. Write all 4 views
Write one view at a time, starting from the skeletons in `references/patterns.md`. Each view is
one `layout` element followed by a sibling `title_bar`. Shared pieces (icon, partials, computed
variables) go in `src/shared.liquid`.

### 6. Write `.trmnlp.yml`
Use the real data shape from step 2, plus `trmnl.plugin_settings.instance_name` (or the title bar
is blank). Include a long string and enough items to overflow, so clamp and overflow actually run.
Then check the empty branch: temporarily empty the arrays, render, and restore them.

### 7. Render
```bash
./scripts/preview.sh {PluginDir}
```
This writes `{PluginDir}/previews/{view}_og.png` (OG, 800×480, 1-bit) and `{view}_x.png`
(TRMNL X, 1872×1404 physical = 1040×780 CSS px, 4-bit) for each of the 4 views, plus `{view}.html`.
If it fails, check that Docker is running and the `trmnl/trmnlp` image is pulled.
For webhook plugins with a transform, the script POSTs the `.trmnlp.yml` mock to trmnlp's
`/webhook` first, because TRMNL only runs the transform on a webhook post. Without that the
previews render untransformed data.

Then render the review-only variants once per change:
```bash
./scripts/preview.sh {PluginDir} --variants      # or --variants=portrait,dark,2bit
```
They land in `{PluginDir}/previews/variants/` (git-ignored, never committed):
- **portrait** (`{view}_og_portrait`, `{view}_x_portrait`) for a sideways-mounted screen. Check
  that `portrait:` rules and the column/row switch hold up.
- **dark** (`{view}_og_dark`, `{view}_x_dark`) as the plugin's `dark_mode` setting renders it.
  Images aren't inverted, so a black icon disappears; use `image--adaptive` (3.2+) or a light icon.
- **2bit** (`{view}_og_2bit`) for TRMNL OG V2, where grays are 4 solid tones instead of dither.

Record what they showed in `LAYOUT_PLAN.md` (Variants line).

### 8. Inspect and self-correct
Read **all 8 PNGs** with the `Read` tool, plus the `variants/` PNGs, find each problem in this table, and apply the fix:

| What you see | Likely cause | Fix |
|---|---|---|
| Text cut off mid-word or overlapping | No clamp, or a size too big for the view | `data-clamp="N"`, step the size down one tier, or use `data-value-fit="true"` on values |
| List items cut off at the bottom | Hand-limited list, or no overflow | One `columns` > `column`, plus `data-overflow-max-cols` and `data-overflow-counter="true"` |
| List spills past the view even with overflow set | `columns` is inside a grid cell or wrapper with no fixed height | Make `columns` a direct child of `layout` (add `stretch-x` in a row layout) |
| Big values overflow side by side | Content-sized `flex` children | Use `grid grid--cols-N` cells with `data-value-fit="true"` |
| Bar or block shrinks to the size of its text | Centered `layout--col` / `flex--center` parent | Add `w--full` (e.g. on `progress-bar`) |
| Small gray text is a speckled smear on OG | `label--small label--gray` dithers on 1-bit | Use `description`, or drop `label--gray` |
| Large empty band on one side | Wrong main axis or no stretch | Switch row/col, add `stretch` to the main block, or use `grid` spans |
| Elements sit inline instead of stacking | A bare `layout--col` on an inner div | Use `flex flex--col` |
| A class seems to do nothing | The class doesn't exist, or is newer than `framework_version` | Check FRAMEWORK.md's size tables and "since" table |
| X looks like an enlarged OG | Missing `lg:` overrides | Add `lg:` sizes, and `data-overflow-max-cols-lg` for more columns |
| Gray areas turn into muddy dither on OG | Mid grays on 1-bit | Use lighter steps (65–75), `label--outline` instead of a fill, or `1bit:` variants |
| Quadrant looks like a shrunken full view | Too much content | Keep one hero metric and one caption; cut everything else |
| Blank title bar | `instance_name` missing in `.trmnlp.yml` | Add it |
| Icon vanishes in `*_dark` | Black image on a dark screen (images aren't inverted) | `image--adaptive` (framework 3.2+), or a light-on-transparent icon |
| A block disappears or overflows in `*_portrait` | A layout that only works landscape | Add `portrait:` variants (`portrait:flex--col`, `portrait:grid--cols-1`, `data-clamp-portrait`) |
| Values blank or `0` everywhere | Views read paths that aren't in the data, or the transform failed | `./scripts/check-data.sh {Plugin}` names each missing path |
| Icon missing (on device or in the OG preview) | Remote icon URL, or `image--adaptive` in a 1-bit render | Inline SVG in `shared.liquid` with plain `class="image"` (see patterns.md) |

### 9. Iterate
Re-render after every fix. Stop only when all 8 PNGs look intentional: readable from arm's length
in 3 seconds (what, context, source), balanced, and with nothing clipped.

### 10. Definition of done
- [ ] All 4 views exist, each one adapted to its own shape (not copies of each other).
- [ ] The regenerated `{Plugin}/previews/*.png` are committed with the change (they're the repo's screenshots).
- [ ] `./scripts/lint.sh {Plugin}` passes (trmnlp's own checks: nested layouts, classes missing
      from the pinned framework, inline styles, async JS, and more).
- [ ] `./scripts/check-data.sh {Plugin}` passes, and also with `--payload demo-payload.json` when one exists.
- [ ] `./scripts/plan.sh {Plugin} --check` passes, and the plan matches what was built.
- [ ] Hard rules hold (list below). Empty data renders a deliberate empty state.
- [ ] All 8 PNGs were reviewed after the last change.
- [ ] `settings.yml` custom fields use `keyname` / `field_type` / `name` (see `LIQUID_AND_DATA.md`).
- [ ] `framework_version` supports every class used (new plugins: latest 3.4.x).

---

## View strategy

| View | OG size | Strategy |
|---|---|---|
| `full` | 800×480 | 2–3 zones with a clear purpose each. Grid spans (`col--span-8` + `col--span-4`), stat row + list. The most detail. |
| `half_horizontal` | 800×240 (~144px of content) | A shelf: put everything side by side and stack nothing. `layout--row` or grid spans; lists become 2–3 columns; cut descriptions. |
| `half_vertical` | 400×480 | A newspaper column: stack everything. `layout--col`, `grid--cols-1`, one-column lists; no side-by-side blocks. |
| `quadrant` | 400×240 (~144px of content) | One thing shown well: a single hero metric plus a caption, or one short list. |

When moving down to a smaller view: shrink the gap one step (`gap--medium` → `gap--small` → `gap--xsmall`),
drop value sizes about one tier per view, and remove secondary content before you shrink type.

---

## Cross-device rule

| Device | Classes the platform applies | Notes |
|---|---|---|
| TRMNL OG | `screen--og screen--md screen--1bit` | 800×480, pixel fonts, grays dither |
| TRMNL X | `screen--v2 screen--lg screen--density-2x screen--4bit` | 1040×780 CSS px, Inter font, 16 solid grays |

Write the OG size as the base class, and add an `lg:` override wherever X should be larger or
show more:
```html
<span class="value value--xxlarge lg:value--xxxlarge value--tnums" data-value-fit="true">…</span>
<span class="label lg:label--large">…</span>
<span class="title title--small lg:title--base">…</span>
<div class="columns" data-overflow-max-cols="2" data-overflow-max-cols-lg="3">…</div>
```
Always check the `_x.png` renders too, not just OG.

---

## Hard rules

- Write a single `layout` element + an optional sibling `title_bar`. **Never** write a `view` / `view--*` wrapper.
- **Exactly one `layout` per view.** `layout--*` modifiers need `layout` on the same element. Inner
  wrappers use `flex`, `grid` or `columns`.
- **No `<style>` and no inline `style=`.** The only exceptions are the progress-bar
  `<div class="fill" style="width: N%">` (the official markup; `data-progress` does not exist)
  and DOM that chart/map libraries create themselves.
- **No emoji.** Use `trmnl.com` URLs. Load scripts from `trmnl.com/js/…`.
- **Use only classes that exist** (see FRAMEWORK.md). In particular there is no `label--xsmall`,
  `title--medium`, `description--small`, `value--medium`, or named spacing (`pt--small`).
- **Borders:** use shade steps `border--h-{10…75}` (3.2+). Numbered `border--h-1…7` are deprecated.
- **Lists:** one `columns` > one `column` + overflow attributes. Never split items by hand.
- **Images:** photos get `image-dither` (the platform dithers them; local previews don't). Title-bar
  icons are inline SVG with plain `image`; `image--adaptive` renders blank in local 1-bit previews.
- **JS:** use `DOMContentLoaded` (no `window.onload`, no `async function`), give every element ID
  `append_random`, and use `TRMNLCharts` for charts. See `JS_PATTERNS.md`.
- Webhook payloads: 2kb standard, 5kb TRMNL+.
