# Countries Visited — World Map (TRMNL Recipe Blueprint)

## Concept
A travel dashboard. The user lists the countries they've visited as ISO codes;
the screen renders a world map with those countries **filled black** and the rest
left empty (white with a thin outline). 100% **serverless / Static strategy** —
no webhook, no OAuth, no JavaScript. All highlighting is done with a Liquid-generated
`<style>` block over an inline SVG.

## How it works
1. An inline SVG world map (314 `<path>`/`<g>` elements keyed by ISO 3166-1 **alpha-2**
   codes, lowercase: `us`, `fr`, `de`, …) is embedded directly in the Liquid template.
2. The `visited` custom field holds a comma-separated list of codes.
3. Liquid splits the list and emits CSS that fills the matching shapes black.

```liquid
{% assign visited = cf.visited | downcase | replace: " ","" | split: "," %}
<style>
  #wm-wrap svg path { fill:#fff; stroke:#000; stroke-width:.75; vector-effect:non-scaling-stroke; }
  {% for c in visited %}#{{c}},#{{c}} path,{% endfor %}.__none { fill:#000 !important; }
</style>
```

### Two gotchas baked into the template
- **`!important` is required.** The base `path { fill:#fff }` rule out-specifies a bare
  `#us` selector, so without `!important` visited countries stay white.
- **`#xx path` (descendant) is required.** ~38 countries (US, France, Canada, Russia,
  Japan, UK, …) are `<g id="xx">` groups of multiple paths. Filling the `<g>` only sets
  an *inherited* value that each child path's own `fill:#fff` overrides — so we must fill
  the descendant `path`s directly.

## Optional per-country color (color devices only)
Most TRMNL devices are 1-bit black & white, so the **default is black**. On a
color-capable device you can tint individual countries by appending `:color` to a
code in the `visited` field — e.g. `us:red, fr, de:blue, jp` fills the US red and
Germany blue while France and Japan stay black.

- **Auto-detected, no toggle.** A country is colored only if you explicitly write
  `:color`; everything else (plain codes, b&w devices) stays black. Nothing to turn on.
- **Colors are the framework's chromatic palette**, applied via its `:root` CSS
  variables so the value matches what the device treats as that color:
  `red, orange, yellow, lime, green, cyan, blue, violet, purple, pink`.
- **Unknown color → black.** The rule is `fill: var(--{color}, #000000)`, so a typo
  (`fr:blu`) silently falls back to black rather than breaking.

```liquid
{%- for entry in visited -%}
  {%- assign parts = entry | split: ":" -%}
  {%- assign code = parts[0] -%}
  {%- if code == "" -%}{%- continue -%}{%- endif -%}
  {%- assign color = "" -%}{%- if parts.size > 1 -%}{%- assign color = parts[1] -%}{%- endif -%}
  {%- if color != "" -%}
#{{ code }}, #{{ code }} path { fill: var(--{{ color }}, #000000) !important; }
  {%- else -%}
    {%- assign black_sel = black_sel | append: "#" | append: code | append: ",#" | append: code | append: " path," -%}
  {%- endif -%}
{%- endfor -%}
{% if black_sel != "" %}{{ black_sel }}.__none { fill: #000000 !important; }{% endif %}
```

Only `full` and `half_horizontal` carry the SVG, so only they honor colors; the
stat-only `half_vertical`/`quadrant` are unaffected (each `code:color` still counts
as one visited country). On a 1-bit device a colored fill just dithers to gray — b&w
users get the clean black map by simply not adding any `:color`.

## Views
| Layout key | Content |
|---|---|
| `markup` (full) | Whole world map, letterboxed (`preserveAspectRatio="xMidYMid meet"`) |
| `markup_half_horizontal` | Map filling the wide strip, polar bands cropped (`slice`) |
| `markup_half_vertical` | Stat pivot: `N` of `195` + progress bar (map too cramped here) |
| `markup_quadrant` | Single hero stat: `N` visited + percentage |

## Custom Fields (paste into the plugin's Custom Fields)

```yaml
- keyname: author_bio
  field_type: author_bio
  name: About this recipe
  description: "Countries Visited world map by YOUR_NAME. Add up to 2 categories (e.g. entertainment, social)."

- keyname: visited
  field_type: text
  name: Visited countries
  description: "Comma-separated ISO 3166-1 alpha-2 codes (lowercase or upper, spaces ok). Example: us, ca, mx, fr, de, jp, au"
  optional: false
  default: "us, ca, mx, fr, de, es, gb, it, jp, au"

- keyname: total_countries
  field_type: number
  name: Total countries (denominator)
  description: "Denominator for the 'N / total' stat. UN members = 195. Adjust to taste."
  optional: true
  default: 195
```

> **No multi-select in Static TRMNL.** Codes are entered as text. A clickable picker would
> require a (still serverless) companion page — see "Future" below. A printable ISO 3166-1
> alpha-2 cheat sheet helps; common ones: `us` USA, `gb` UK, `de` Germany, `fr` France,
> `es` Spain, `it` Italy, `jp` Japan, `cn` China, `in` India, `br` Brazil, `au` Australia.

## Map attribution (required — CC BY-SA 3.0)
The embedded SVG is **Simple World Map** by **Al MacDonald** (editor: Fritz Lekschas),
licensed **CC BY-SA 3.0** — https://github.com/flekschas/simple-world-map
Attribution must remain in this file and the plugin's public description, and any
derivative map must be shared alike. (Codes use ISO 3166-1, or `_name` where no ISO code
exists, e.g. `_somaliland`.)

## Notes / limits
- Adjacent visited countries merge into one black blob (e.g. France + Germany + Spain).
  This is inherent to a filled 1-bit map at this size and reads fine as an "impressionistic" map.
- Unknown/misspelled codes are silently ignored (no matching path) — safe by design.
- Template is ~74 KB (the SVG). Well within TRMNL static markup limits; the 2 KB/5 KB
  caps in the docs are **webhook payload** limits and do not apply here.
- **`<style>` block is a deliberate, documented exception.** The marketplace checklist
  discourages ad-hoc CSS / inline `style=` attributes, but a Liquid-generated `<style>`
  block is the *only* way to fill SVG `<path>` shapes from user input in a static, no-JS
  plugin. It is the mechanism of the choropleth, not a styling shortcut — see "Two gotchas"
  above for why `!important` and the `#xx path` descendant selector are both unavoidable.
  (The progress-bar `style="width: {{ pct }}%"` in `half_vertical` is the framework's own
  sanctioned pattern and is unrelated.)
- **Known limitation: not mashup-safe.** `full`/`half_horizontal` use hardcoded SVG IDs
  (`#wm-wrap`, `#world-map`, and ~314 ISO country path IDs) plus global selectors
  (`#wm-wrap svg path`, `#{{ c }}`). Two WorldMap instances in one mashup would produce
  duplicate IDs in a single DOM, and one instance's `#us { fill:#000 !important }` would
  bleed into the other's `#us`. This cannot be cleanly fixed — `append_random` cannot
  rewrite the `#code` choropleth selectors, which are intrinsic to the source SVG. The
  two stat-only views (`half_vertical`, `quadrant`) carry no SVG IDs and are mashup-safe.

## Future (still serverless)
A static GitHub Pages page rendering the same SVG with click-to-toggle, outputting the
`us,fr,de,…` string for the user to paste into the `visited` field. No backend needed.
(`WorldMapPicker/` already does this.) A natural next step is a color palette in the
picker: click a country, pick a swatch, and it emits `us:red, fr, de:blue, …` — the
`:color` syntax the plugin now understands.
