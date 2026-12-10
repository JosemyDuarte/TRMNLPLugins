# TRMNL Framework 3.4 — Verified Reference

The single local class reference for this repo. It replaces the older
`FRAMEWORK_CORE.md`, `QUICK_REFERENCE.md`, and `V3_*.md` files, which described
Framework 3.1 and disagreed with each other.

**Source of truth:** the official docs at https://trmnl.com/framework/docs/3.4.
Every class on this page was checked against the live `plugins.css` /
`plugins.js` (Framework 3.4.6) on 2026-11-21. For anything not covered here,
read the official page. Each page is also available as Markdown at
`https://trmnl.com/framework/docs/3.4/<page>.md`, or offline after you run
`./scripts/fetch-framework-docs.sh` (saved to `KnowledgeBase/official/3.4/`).

**Precedence when sources disagree:**
1. The official 3.4 framework docs and live CSS/JS.
2. The bundled TRMNL agent guides (`AGENT_PROMPT.md`, `TEMPLATE_GUIDE.md`,
   `FRAMEWORK_V3_GUIDE.md`). These are verbatim copies and are never hand-edited.
   Their known errors are listed in [Known errors in the bundled guides](#known-errors-in-the-bundled-guides).
3. This repo's own notes (this file, `LIQUID_AND_DATA.md`, `JS_PATTERNS.md`, the skill).

---

## Framework version per plugin

`trmnlp` renders with the version pinned in `src/settings.yml`
(`framework_version: 3.1.1` loads `trmnl.com/css/3.1.1/plugins.css`). Framework
3.4 is backward compatible with 3.0–3.3, but features added later **silently do
nothing** on an older pin:

| Feature | Since |
|---|---|
| `label--filled` (use `label--inverted` on 2.x) | 3.0 |
| `image--adaptive`, border shade steps (`border--h-10…75`), `TRMNLCharts` / `TRMNLPaint`, themes | 3.2 |
| `TRMNLMaps`, `relative` / `absolute` position utilities | 3.3 |
| Custom typefaces (`typeface`), TRMNL font bundle as the no-class default | 3.4 |

New plugins should pin the latest 3.4.x. When you use a newer feature in an
existing plugin, bump its `framework_version`, then re-render and re-check all views.
`./scripts/lint.sh <Plugin>` (trmnlp's `framework_classes_exist` check) flags any class that
doesn't exist in the plugin's pinned version.

---

## Structure (hard rules)

```
Screen → [Mashup →] View → Layout (+ Title Bar sibling)
```

- You write **only** a `layout` element and, optionally, a `title_bar` element. The platform
  adds `screen`, `mashup` and `view`. Never write any `view` or `view--*` wrapper.
- **Exactly one `layout` per view.** Organize the inside with `grid`, `flex`
  or `columns`, never with a second `layout`.
- `layout--*` modifiers only work on the element that also has `layout`.
  Inner wrappers use `flex flex--row|col …`, never a bare `layout--row`.
- `title_bar` is a **sibling** of `layout`, never a child of it.
- The layout is already sized from the device, orientation and title bar. It
  needs no `w--full h--full`.

```html
<div class="layout layout--col gap--medium">
  <!-- grid / flex / columns / items -->
</div>
<div class="title_bar">
  <img class="image" src="{{ icon_src }}">   <!-- inline SVG from shared.liquid -->
  <span class="title">{{ trmnl.plugin_settings.instance_name }}</span>
  <span class="instance">Optional context</span>
</div>
```

### View sizes (TRMNL OG, CSS px)

| View | Size | Mashup |
|---|---|---|
| `full` | 800×480 | single view |
| `half_horizontal` | 800×240 | `1Tx1B` |
| `half_vertical` | 400×480 | `1Lx1R` |
| `quadrant` | 400×240 | `2x2` |

The title bar takes 40px (32px compact inside mashups).

### Devices

| Device | Screen classes (platform-applied) | Size class | Depth |
|---|---|---|---|
| TRMNL OG | `screen--og screen--md screen--1bit` | `md` | 1-bit |
| TRMNL OG V2 | `screen--ogv2 screen--md screen--2bit` | `md` | 2-bit |
| TRMNL X (V2) | `screen--v2 screen--lg screen--density-2x screen--4bit` | `lg` | 4-bit |

**TRMNL X is 1040×780 CSS px at a 1.8 pixel ratio** (1872×1404 physical
pixels). Design in CSS px: the X layout space is 1040×780, and `lg:` classes
target it. `screen--density-2x` switches every font to Inter Variable. Low-density
screens use the pixel-font bundle (TRMNL by default; `screen--fonts-classic` for
NicoPups/NicoClean/BlockKie).

---

## Layout

**On the `layout` element:**
- Direction: `layout--row`, `layout--col`
- Screen-direction alignment: `layout--left|center-x|right`, `layout--top|center-y|bottom`, `layout--center`
- Axis-relative alignment: `layout--justify-start|center|end` (along the direction), `layout--align-start|center|end` (across it), `layout--start`, `layout--end`
- Stretch: `layout--stretch`, `layout--stretch-x`, `layout--stretch-y`, `layout--stretch-main`, `layout--stretch-cross`

**Children:** `stretch`, `stretch-x`, `stretch-y` (these are axis-correct and include `min-width/min-height: 0`).

There are **no** `layout--row-reverse` / `layout--col-reverse` classes. Use `flex--row-reverse` / `flex--col-reverse` on a flex wrapper.

### Choosing an organizer

| Need | Use |
|---|---|
| Proportional split (½, ⅔/⅓, ¾/¼) | `grid` + `col--span-N` (12-column default) |
| Content-sized arrangement (label+value, icon rows, toolbars) | `flex` |
| A list/feed of same-type items that must fit and overflow | `columns` > one `column` + `data-overflow-max-cols` |

**Grid:** `grid`, `grid--cols-1` … `grid--cols-12`, `col--span-1` … `col--span-12`,
and a `col` cell class. All of these take responsive prefixes (`lg:col--span-3`,
`portrait:grid--cols-1`).

**Flex:** `flex` with `flex--row|col` and `flex--row-reverse|col-reverse`.
Alignment: `flex--left|center-x|right|top|center-y|bottom|center`,
`flex--start|end|between|around|evenly`, plus `flex--stretch|stretch-x|stretch-y`.
Wrapping: `flex--wrap|nowrap|wrap-reverse`. Item classes: `grow`, `grow-0`,
`shrink-0` (`no-shrink` is the older alias), `flex-none|auto|initial`.

**Columns:** see [Overflow](#overflow-and-lists).

**Position (3.3+):** `relative` / `absolute` to overlay one element on another.
An element taken out of flow is not measured by the fitting engines.

---

## Typography

Each element has its **own** size ladder. A size an element lacks does nothing,
and the text stays at its default size.

| Element | Sizes that exist |
|---|---|
| `title` | `small`, `base`, `large`, `xlarge`, `xxlarge` |
| `value` | `xxsmall`, `xsmall`, `small`, `base`, `large`, `xlarge`, `xxlarge`, `xxxlarge`, `mega`, `giga`, `tera`, `peta` |
| `label` | `small`, `base`, `large`, `xlarge`, `xxlarge` |
| `description` | `base`, `large`, `xlarge`, `xxlarge` |
| rich text `content` | `small`, `base`, `large`, `xlarge`, `xxlarge`, `xxxlarge` |

These do **not** exist: `title--xsmall`, `title--medium`, `value--medium`,
`label--xsmall`, `label--medium`, `description--small`, `description--xsmall`.

- `--base` resets to the default size at a breakpoint: `title--small lg:title--base`.
- The same size name renders differently per element: `value--xlarge` is far larger than `title--xlarge`.
- `value--tnums` gives tabular digits.
- `mega`/`giga`/`tera`/`peta` (170/220/290/380px) are for TRMNL X hero numbers. Pair them with `data-value-fit="true"`.

**Label styles:** `label--outline`, `label--underline`, `label--gray`,
`label--filled` (`label--inverted` is a deprecated alias), and semantic
`label--primary|success|error|warning`.

**Text utilities:** `text--left|center|right`, `font--regular|bold` (`text--bold`
also exists), `text--{color}`, and `text-stroke` with sizes `--small` to `--xlarge`.

---

## Spacing, gap, size

**Margin/padding:** `m`, `mt`, `mr`, `mb`, `ml`, `mx`, `my`, `p`, `pt`, … `py`,
written as `--{N}` with N from the **fixed-size scale**:
`0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 72, 80, 96`
(px = N × 4, e.g. `pt--3` = 12px). Named sizes (`pt--small`), arbitrary values
(`m--[8px]`) and `mx--auto` **do nothing**.

**Gap:** `gap--none|xsmall|small|base|medium|large|xlarge|xxlarge` (a bare `gap` = base).
- `gap--auto` → `justify-content: space-evenly`
- `gap--distribute` → `justify-content: space-between` (first item at the start, last at the end)
- `gap--space-between` is a legacy alias. Write `gap--distribute` in new markup.
- `gap--[Npx]` takes 0–50px and **no** responsive prefixes. Named gaps do take prefixes (`gap--small lg:gap--base`).

**Size:**
- `w--{N}` / `h--{N}` on the fixed scale
- `w--full|auto`, `h--full|auto`
- `w--[Npx]` / `h--[Npx]` with **N from 0 to 128**; these do take responsive prefixes
- container-relative `w--[Ncqw]` / `h--[Ncqh]` (0–100), which also work inside mashup slots
- min/max forms: `w--min-[…]`, `w--max-[…]`, `h--min-[…]`, `h--max-[…]`

---

## Color and borders

**Grayscale tokens:** `black`, `gray-10` (darkest) … `gray-75` (lightest) in
steps of 5, and `white`. Use them as `bg--`, `text--` and `border--` tokens.
The legacy names `gray-1` … `gray-7` still render. On 1-bit screens grays
paint as dither patterns, so never use raw CSS colors.

**Chromatic (v3):** `bg--{hue}` / `bg--{hue}-{step}` for red, orange, yellow,
lime, green, cyan, blue, violet, purple and pink. **Semantic:**
`bg--`/`text--`/`label--` `primary` (blue), `success` (green), `error` (red),
`warning` (orange). On grayscale devices colors fall back to grays, so
hierarchy must still read without color.

**Borders:** `border--h-{10…75}` / `border--v-{10…75}`, plus
`border--h-black|white` and `border--v-black|white`. The numbered
`border--h-1…7` levels are **deprecated** and will be removed in 4.0. On 1-bit,
pick steps 10 apart (e.g. 40 vs 50) for two lines to read differently.

**Other:** `outline` (add `outline--muted` for a mid-gray edge), `rounded`,
`rounded--{size}` / `rounded--[Npx]`, `divider` (horizontal) or
`divider divider--v`, with contrast overrides `divider--on-white|on-light|on-dark|on-black`.

**Dark mode:** `screen--dark-mode` (the plugin setting) remaps framework tokens
but not images. Use `inverse` to flip a subtree back to light. Themes
(`screen--theme-*`) ignore dark mode. A plugin is theme-ready when it uses only
framework classes: no hex colors, no inline color styles.

---

## Components

**Item.** This is the unit for lists and stat cells.
```html
<div class="item">                 <!-- add item--emphasis-2 / -3 for a darker meta bar -->
  <div class="meta"><span class="index">1</span></div>   <!-- optional: omit for the "simple" variant -->
  <div class="icon"><img class="image w--[6cqw] h--[6cqh]" src="…"></div>  <!-- optional; see the image--adaptive caveat below -->
  <div class="content">
    <span class="title title--small">Team meeting</span>
    <span class="description">Weekly sync</span>
    <div class="flex gap--small">
      <span class="label label--small label--underline">9:00 AM</span>
    </div>
  </div>
</div>
```
`item--shrink` lets one item absorb the spare space. The old `.list` container
is deprecated: use `columns`, a flex/grid column, or a gap utility instead.

**Table:** `table` with size modifiers `table--xsmall|small|base|large|xlarge`,
plus `table--condensed` and `table--indexed`. Add `data-table-limit="true"` to
trim rows that don't fit and show an "and X more" row.

**Progress bar.** The fill width is set inline. This is the official markup and
the one documented exception to "no inline styles". Add `w--full` when the parent is a
centered flex/layout column, or the bar shrinks to fit its label:
```html
<div class="progress-bar progress-bar--small w--full">   <!-- xsmall | small | base | large; --emphasis-2 / --emphasis-3 -->
  <div class="content">
    <span class="label label--small">Done</span>
    <span class="value value--xxsmall">{{ pct }}%</span>
  </div>
  <div class="track"><div class="fill" style="width: {{ pct }}%"></div></div>
</div>
```
`data-progress="N"` is **not** supported by the framework (see the known errors below).

**Progress dots:** `progress-dots` (sizes `--xsmall|small|base|large`) >
`track` > `dot`, `dot--filled`, `dot--current`, written out manually.

**Rich text:** `richtext` (with `richtext--left|center|right`) > `content content--{size}`.

**Images:**
- `image`, with `image--small` (max 80px) or `image--xsmall` (max 40px), and fits `image--fill|contain|cover`; `invert` flips pixels.
- `image-dither` asks the **TRMNL platform** to dither a raster photo. It has no CSS and does nothing in local `trmnlp` previews.
- `image--adaptive` (3.2+) repaints a monochrome silhouette icon in the screen's ink, following the device, dark mode and themes. Never use it on photos or multi-color logos. The icon must be same-origin or CORS-readable. **Local caveat (verified 2026-11-21):** in `trmnlp`'s 1-bit OG preview, `image--adaptive` icons render blank while plain `image` icons render. Use plain `image` for title-bar icons by default, and only add `image--adaptive` when dark mode or themes matter and you can check it on a device.
- `image-stroke` (sizes `--small` to `--xlarge`) outlines transparent images that sit over patterns.

**Charts and maps:** use the framework adapters `TRMNLCharts` (Highcharts) and
`TRMNLMaps` (MapLibre). They take paint from the framework, so charts adapt to
1-bit, 4-bit, dark mode and themes. See `JS_PATTERNS.md` and the official
Chart and Map pages.

---

## Runtime engines (data attributes)

`plugins.js` runs these steps in order: **Images → Index Widths → Value
Formatting → Fit Value → Grid Gaps → Column Gaps → Overflow → Clamp → Table
Overflow → Content Limiter → Pixel-Perfect Fonts.**

| Attribute | Effect |
|---|---|
| `data-value-fit="true"` (or `data-fit-value`) | Shrinks font size and weight until the value fits on one line. Add `data-value-fit-max-height="N"` for multi-line text. |
| `data-value-format="true"` (or `data-value-type="number"`) | Abbreviates numbers, e.g. 2345678 → 2.3M. `data-value-locale="de-DE"`. |
| `data-clamp="N"` | Word-based ellipsis after N lines. Responsive: `data-clamp-sm|md|lg`, `-portrait`, `-md-portrait`, … Legacy `clamp--N` classes still work. |
| `data-overflow="true"` | Hides trailing children that don't fit (works on any container). |
| `data-overflow-max-cols="N"` / `data-overflow-cols="N"` | On `columns`: best-fit up to N columns, or exactly N. Responsive suffixes: `-sm|md|lg`, `-portrait`, `-lg-portrait`, … |
| `data-overflow-counter="true"` | Adds a trailing "and N more" label. |
| `data-overflow-max-height="N|auto"` | Overrides the height budget. |
| `data-table-limit="true"` | Table row overflow. |
| `data-content-limiter="true"` | Shrinks rich-text typography to fit (`data-content-max-height`). |
| `data-pixel-perfect="true"` | Crisp pixel fonts on 1/2-bit screens (skipped on 4-bit and up). |
| `group-header` class + `data-group-header="true"` | Keeps a group header with its items and repeats it at the top of the next column. |

### Overflow and lists

Put **all** items in **one** `column`. The engine splits them into columns and
hides whatever doesn't fit. Never split items into several `column` elements by hand.

```html
<div class="columns" data-overflow-max-cols="2" data-overflow-max-cols-lg="3" data-overflow-counter="true">
  <div class="column">
    <span class="label group-header" data-group-header="true">Today</span>
    {% for r in today %}<div class="item">…</div>{% endfor %}
  </div>
</div>
```

---

## Responsive prefixes

`size:orientation:bit-depth:utility`, each part optional, e.g. `lg:portrait:value--xlarge`.

| Prefix | Matches | Devices |
|---|---|---|
| `sm:` | `screen--sm` and larger | Kindle 2024 |
| `md:` | `screen--md` and larger | TRMNL OG, OG V2 |
| `lg:` | `screen--lg` | **TRMNL X**, Kindle Scribe, reMarkable 2 |
| `portrait:` / `landscape:` | orientation (landscape is the default) | |
| `1bit:` / `2bit:` / `4bit:` | **only** that depth (not progressive) | OG / OG V2 / X |

Size prefixes are mobile-first and keyed to the device's size class, not to a measured width.
Bit-depth prefixes work on background, text, visibility, value, label, title,
description, rich text and font weight. Spacing, layout, gap, flex, grid and
size support size and orientation prefixes only. Borders adapt to depth on their own.

---

## Hard rules recap

- One `layout`; never write a `view` wrapper; `title_bar` is a sibling of `layout`.
- No `<style>` blocks and no inline `style=`, except: the progress-bar `.fill`
  width, and DOM that chart/map libraries create themselves.
- No emoji. E-ink fonts have no emoji glyphs.
- Only use classes that exist in the live CSS (see the "do not exist" lists above).
- Use `trmnl.com` URLs, never `usetrmnl.com`.
- Load scripts from `trmnl.com/js/...`, not from third-party CDNs.

---

## Known errors in the bundled guides

`TEMPLATE_GUIDE.md` and `AGENT_PROMPT.md` are verbatim TRMNL copies and are
never edited. Where they conflict with the 3.4 docs or the live CSS, the 3.4
behavior below wins:

| Bundled guide says | Actual (3.4 docs / live CSS) |
|---|---|
| `<div class="progress-bar" data-progress="75">` | Not supported. Use `track` > `fill` with `style="width: 75%"`. |
| `progress-dots data-progress="3" data-progress-total="5"` | Not supported. Write the `dot` elements yourself. |
| "the meta div is always required" | `.meta` is optional; the "simple" item variant has none. |
| `item--meta-emphasis` | Does not exist. Use `item--emphasis-2` / `item--emphasis-3`. |
| `label--medium`, `label--xsmall`, `title--medium`, `title--xsmall`, `description--small`, `value--medium` | None of these exist. See the typography table. |
| Value/label: bit-depth prefixes "No" | Value, label, title and description all support `1bit:`/`2bit:`/`4bit:`. |
| Title-bar icon as `image image-stroke` | Plain `image` is the safe default (it renders on OG and X locally). The 3.4 docs show `image image--adaptive`, which follows dark mode and themes but renders blank in local 1-bit previews. |
| `border--h-{1-7}` scale | Deprecated. Use shade steps `border--h-{10…75}`. |
| "V2/X renders at 1040x780; write markup using OG dimensions" | Correct for layout. Still add `lg:` overrides so X doesn't look like an enlarged OG. |
