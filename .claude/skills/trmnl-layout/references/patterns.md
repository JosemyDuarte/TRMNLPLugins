# TRMNL Layout Patterns (Framework 3.4)

Copy-and-adapt building blocks. Every class here exists in the live 3.4 CSS
(see `KnowledgeBase/FRAMEWORK.md`), and every snippet follows the hard rules:
one `layout` per view, inner wrappers are `flex`/`grid`/`columns`, `title_bar`
is a sibling, and there are no inline styles except the progress `.fill` width.

---

## Shared title-bar icon (`src/shared.liquid`)

Define the icon once and reuse it in all 4 views. Inline SVG needs no network
fetch on the device. Keep it a 24×24 black silhouette. Use plain `image` (verified on
OG and X). `image--adaptive` (3.2+) would follow dark mode and themes, but it
renders blank in local 1-bit previews, so add it only when you can check it on a device.

```liquid
{%- capture icon_svg -%}
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm1 5v5.4l4 2.3-.8 1.3L11 13V7z"/></svg>
{%- endcapture -%}
{%- assign icon_src = icon_svg | base64_encode | prepend: "data:image/svg+xml;base64," -%}
```

In each view:
```liquid
<div class="title_bar">
  <img class="image" src="{{ icon_src }}">
  <span class="title">{{ trmnl.plugin_settings.instance_name }}</span>
  <span class="instance">{{ updated_label }}</span>
</div>
```

---

## View skeletons

Plan each view before you write it: list the content blocks, give each a share
of the space, pick the main axis, and decide what gets cut. See
`TEMPLATE_GUIDE.md` §15.

### Full (800×480 OG / 1040×780 X): 2–3 zones, the most detail

```liquid
<div class="layout layout--col gap--medium">
  <div class="grid grid--cols-3">
    <div class="item">
      <div class="meta"></div>
      <div class="content">
        <span class="value value--xxlarge lg:value--xxxlarge value--tnums" data-value-fit="true">{{ primary }}</span>
        <span class="label lg:label--large">{{ primary_label }}</span>
      </div>
    </div>
    <!-- 2 more stat items -->
  </div>

  <div class="divider"></div>

  <div class="columns" data-overflow-max-cols="2" data-overflow-max-cols-lg="3" data-overflow-counter="true">
    <div class="column">
      {% for row in rows %}
        <div class="item">
          <div class="meta"></div>
          <div class="content">
            <span class="title title--small lg:title--base" data-clamp="1">{{ row.title }}</span>
            <span class="description" data-clamp="1">{{ row.detail }}</span>
          </div>
        </div>
      {% endfor %}
    </div>
  </div>
</div>
<div class="title_bar">…</div>
```

### Half horizontal (800×240): a wide shelf, so put things side by side and stack nothing

```liquid
<div class="layout layout--row gap--large">
  <div class="flex flex--col flex--center shrink-0">
    <span class="value value--xxlarge lg:value--xxxlarge value--tnums" data-value-fit="true">{{ primary }}</span>
    <span class="label lg:label--large">{{ primary_label }}</span>
  </div>
  <div class="divider divider--v"></div>
  <!-- columns as a direct child of layout: it gets the layout's height budget, so overflow works -->
  <div class="columns stretch-x" data-overflow-max-cols="2" data-overflow-counter="true">
    <div class="column">
      {% for row in rows %}
        <div class="item">
          <div class="content">
            <span class="title title--small" data-clamp="1">{{ row.title }}</span>
          </div>
        </div>
      {% endfor %}
    </div>
  </div>
</div>
<div class="title_bar">…</div>
```

Don't nest the `columns` inside a grid cell here. The cell has no fixed height, so
overflow never triggers and items spill past the view.

### Half vertical (400×480): a narrow column, so stack everything

```liquid
<div class="layout layout--col gap--medium">
  <div class="grid grid--cols-2">   <!-- grid cells give data-value-fit a width to fit into; flex children don't -->
    {% for s in stats limit: 2 %}
      <div class="item">
        <div class="meta"></div>
        <div class="content">
          <span class="value value--xlarge lg:value--xxlarge value--tnums" data-value-fit="true">{{ s.value }}</span>
          <span class="label lg:label--large">{{ s.label }}</span>
        </div>
      </div>
    {% endfor %}
  </div>
  <div class="divider"></div>
  <div class="columns" data-overflow-max-cols="1" data-overflow-counter="true">
    <div class="column">
      {% for row in rows %}
        <div class="item">
          <div class="content">
            <span class="title title--small" data-clamp="1">{{ row.title }}</span>
          </div>
        </div>
      {% endfor %}
    </div>
  </div>
</div>
<div class="title_bar">…</div>
```

### Quadrant (400×240): one thing, shown well

```liquid
<div class="layout layout--col layout--center">
  <span class="value value--xxlarge lg:value--mega value--tnums" data-value-fit="true">{{ hero }}</span>
  <span class="label lg:label--large" data-clamp="1">{{ hero_label }}</span>
</div>
<div class="title_bar">…</div>
```

---

## Building blocks

### Stat cell (value + caption)
```liquid
<div class="item">
  <div class="meta"></div>
  <div class="content">
    <span class="value value--xlarge lg:value--xxlarge value--tnums" data-value-fit="true">{{ n }}</span>
    <span class="label lg:label--large">{{ caption }}</span>
  </div>
</div>
```
Put 2–4 of these in `grid grid--cols-N`. Use `flex flex--col flex--center` instead
of an item when the stat should be centered and needs no meta bar.

### Horizontal stats with vertical dividers (full / half_horizontal only)
```liquid
<div class="flex flex--row flex--center gap--large">
  <div class="flex flex--col flex--center">
    <span class="value value--xxlarge lg:value--xxxlarge value--tnums">{{ a }}</span>
    <span class="label">{{ a_label }}</span>
  </div>
  <div class="divider divider--v"></div>
  <div class="flex flex--col flex--center">
    <span class="value value--xxlarge lg:value--xxxlarge value--tnums">{{ b }}</span>
    <span class="label">{{ b_label }}</span>
  </div>
</div>
```
Flex children size to their content, so big values overflow in 400px-wide views.
Use `grid grid--cols-2` with `data-value-fit` there instead (see Half vertical).

### Grouped list (headers stay with their items across columns)
```liquid
<div class="columns" data-overflow-max-cols="3" data-overflow-counter="true">
  <div class="column">
    {% for group in groups %}
      <span class="label label--filled group-header" data-group-header="true">{{ group.name }}</span>
      {% for it in group.items %}
        <div class="item">
          <div class="meta"></div>
          <div class="content">
            <span class="title title--small" data-clamp="1">{{ it.title }}</span>
            <span class="description">{{ it.when }}</span>
          </div>
        </div>
      {% endfor %}
    {% endfor %}
  </div>
</div>
```

### Progress bar (the official markup; inline width on `.fill` is the sanctioned exception)
```liquid
{% assign pct = done | times: 100 | divided_by: total | at_most: 100 %}
<div class="progress-bar progress-bar--small lg:progress-bar--base w--full">
  <div class="content">
    <span class="label label--small">{{ caption }}</span>
    <span class="value value--xxsmall value--tnums">{{ pct }}%</span>
  </div>
  <div class="track"><div class="fill" style="width: {{ pct }}%"></div></div>
</div>
```

### Status chips
```liquid
<span class="label label--small label--filled">{{ count }}</span>
<span class="label label--small label--outline">Tentative</span>
<span class="label label--small label--error">Overdue</span>   <!-- renders gray on grayscale screens, still reads as a chip -->
```

### Empty state (every view needs one)
```liquid
{% if rows == empty %}
  <div class="flex flex--col flex--center stretch">
    <span class="title title--small">Nothing due</span>
    <span class="description">New items show up here.</span>
  </div>
{% else %}
  …
{% endif %}
```

---

## Liquid snippets

```liquid
{%- comment -%} static plugin: custom fields {%- endcomment -%}
{% assign cf = trmnl.plugin_settings.custom_fields_values %}
{{ cf.title | default: "Untitled" }}
{% assign limit = cf.limit | default: 5 | plus: 0 %}

{%- comment -%} select values arrive lowercase {%- endcomment -%}
{% if cf.show_completed == "yes" %}…{% endif %}

{%- comment -%} dates {%- endcomment -%}
{{ ts | date: "%b %-d" }}   {{ ts | date: "%-I:%M %p" }}

{%- comment -%} mashup-safe JS ids {%- endcomment -%}
{% assign root_id = "myplugin-full-" | append_random %}
```

---

## Responsive cascade

- Give every text element an OG size, plus an `lg:` override when X should be
  larger: `value--xlarge lg:value--xxlarge`, `label lg:label--large`,
  `title--small lg:title--base`. Use `--base` to reset at a breakpoint.
- Give list columns an `lg:` override too: `data-overflow-max-cols="2" data-overflow-max-cols-lg="3"`.
- Portrait: `portrait:grid--cols-1`, `portrait:flex--col`, `data-clamp-portrait="1"`.
- 1-bit: use `1bit:label--filled 4bit:label--outline` when a style dithers badly.

---

## Gotchas

- **A bare `layout--row` on an inner div does nothing.** Use `flex flex--row`.
- **`h--full` defeats centering.** A child that fills its parent's height has no
  room to be centered. Center its own children instead (`flex flex--col flex--center`).
- **Small gray labels turn to dither on 1-bit.** `label--small label--gray` becomes an unreadable
  speckle on OG. Use `description` for secondary text instead.
- **Proportional splits go in grid, not flex.** Content-sized flex children overflow narrow views.
- **Sizes that don't exist fail silently:** `label--xsmall`, `title--medium`,
  `description--small`, `value--medium`, `pt--small`, `m--[8px]`.
- **`image-dither` does nothing locally.** The TRMNL platform dithers photos when it renders on the server.
- **Features newer than the plugin's `framework_version` silently do nothing.**
  For example, `image--adaptive` and `border--h-40` need 3.2+.
- **Don't split a list into several `column` elements by hand.** Use one `column` and let overflow distribute the items.

---

## `.trmnlp.yml` skeletons

Use real data. Copy a real payload (from the API, `demo-payload.json`, or the
plugin's merge variables) instead of inventing field names. Include at least
one long string and enough items to overflow, so clamp and overflow actually run.

### Static plugin (custom fields)
```yaml
watch:
  - src
  - .trmnlp.yml

variables:
  trmnl:
    plugin_settings:
      instance_name: "Plugin Label"
      custom_fields_values:
        field_one: "Example value"
        limit: "5"
        show_completed: "yes"     # select values are lowercase
```

### Polling / webhook plugin (payload keys at the root)
```yaml
watch:
  - src
  - .trmnlp.yml

variables:
  rows:
    - title: "First item with a deliberately long title to exercise clamping"
      detail: "Detail A"
    - title: "Second item"
      detail: "Detail B"
  updated_at: "2026-03-07T09:00:00Z"
  trmnl:
    plugin_settings:
      instance_name: "Plugin Label"
```
