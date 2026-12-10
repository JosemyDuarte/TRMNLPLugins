# Liquid Templating & Data Access

## Variable Scope by Plugin Type

### Static Plugin (custom fields)

```liquid
{% assign cf = trmnl.plugin_settings.custom_fields_values %}
{{ cf.field_name | default: "Fallback" }}
```

### Webhook Plugin (payload root variables)

Variables from the JSON webhook payload are available directly at root scope:

```liquid
{{ events | json }}       ← serialize array for JavaScript
{{ logged_at }}           ← scalar string field
{{ total_count }}         ← scalar number field
{% for event in events %}{{ event.title }}{% endfor %}
```

No `cf.` prefix needed — payload keys are top-level.

### Third-Party / Public Plugin

Same access pattern as webhook: server response sets top-level variables. **No `trmnl.` prefix** for API response data — access nested objects directly at root scope.

```liquid
{{ movies.watched }}         ← nested object key, NOT trmnl.movies.watched
{{ episodes.minutes }}
{{ shows.watched }}
{{ username }}
{{ last_updated }}
```

> **Confirmed pattern (TraktWastedTime):** The Trakt `/users/{slug}/stats` response is available directly as `movies`, `episodes`, `shows`, etc. Using `trmnl.movies.watched` fails silently (renders blank). Always access at root scope.

The `trmnl.` prefix is only for platform-provided metadata:

```liquid
{{ trmnl.plugin_settings.icon_url }}
{{ trmnl.plugin_settings.instance_name }}
{{ trmnl.plugin_settings.custom_fields_values.my_field }}
```

---

## Common Liquid Filters

```liquid
{{ value | default: "N/A" }}
{{ value | upcase }}
{{ value | downcase }}
{{ value | capitalize }}
{{ value | json }}                       ← serialize for JavaScript
{{ value | plus: 0 }}                    ← coerce to number
{{ value | round: 1 }}                   ← round to 1 decimal
{{ value | date: "%b %-d, %Y" }}         ← date formatting
{{ value | truncate: 50, "..." }}
{{ value | strip_html }}
{{ value | size }}                       ← array or string length
{{ value | split: "," }}                 ← string to array
{{ array | join: ", " }}                 ← array to string
{{ value | replace: "old", "new" }}
{{ value | prepend: "Prefix " }}
{{ value | append: " suffix" }}
{{ value | strip }}                      ← trim whitespace
{{ value | floor }}   {{ value | ceil }}
{{ value | divided_by: 100.0 }}
{{ value | times: 1.5 }}
{{ value | modulo: 7 }}
{{ value | abs }}
{{ value | at_least: 0 }}                ← max(value, 0)
{{ value | at_most: 100 }}               ← min(value, 100)
```

---

## Date Formatting Patterns

```liquid
{{ cf.roast_date | date: "%b %-d, %Y" }}    → Mar 1, 2026
{{ last_updated | date: "%Y-%m-%d" }}        → 2026-03-01
{{ timestamp | date: "%-I:%M %p" }}          → 9:30 AM
{{ timestamp | date: "%A, %B %-d" }}         → Sunday, March 1
```

---

## Conditionals

```liquid
{% if cf.notes and cf.notes != "" %}
  <span class="description">{{ cf.notes }}</span>
{% endif %}

{% if value > 100 %}
  <span class="label label--filled">High</span>
{% elsif value > 50 %}
  <span class="label">Medium</span>
{% else %}
  <span class="label label--gray">Low</span>
{% endif %}

{% unless cf.hide_footer %}
  <div class="title_bar">...</div>
{% endunless %}
```

---

## Loops

```liquid
{% for item in items %}
  <div class="item">
    <div class="meta"><span class="index">{{ forloop.index }}</span></div>
    <div class="content">
      <span class="label" data-clamp="1">{{ item.title }}</span>
      <span class="description">{{ item.subtitle }}</span>
    </div>
  </div>
{% endfor %}

<!-- With limits and offset -->
{% for item in items limit:5 %}...{% endfor %}
{% for item in items limit:3 offset:2 %}...{% endfor %}

<!-- forloop helpers -->
forloop.index      ← 1-based position
forloop.index0     ← 0-based position
forloop.first      ← true on first iteration
forloop.last       ← true on last iteration
forloop.length     ← total count
```

---

## Capture for Reuse

```liquid
{% capture icon_movies %}
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">
  <path d="..." fill="currentColor"/>
</svg>
{% endcapture %}

<!-- Use multiple times -->
{{ icon_movies }}
```

---

## Assign and Variables

```liquid
{% assign display_name = cf.name | default: "Unknown" | upcase %}
{% assign total = movies_watched | plus: tv_episodes %}
{% assign percentage = watched | divided_by: total | times: 100 | round %}
```

---

## `append_random` (TRMNL-Specific, Critical)

Appends a short random string to prevent ID collisions in mashups.
**Required on every element ID referenced by JavaScript.**

```liquid
{% assign root_id = "myplugin-full-" | append_random %}
```

Multiple IDs from one root:

```html
<span id="{{ root_id }}-value">...</span>
<svg id="{{ root_id }}-chart">...</svg>
<div id="{{ root_id }}-container">...</div>
```

JavaScript reference:

```javascript
var valueEl = document.getElementById("{{ root_id }}-value");
var chartEl = document.getElementById("{{ root_id }}-chart");
```

**Never reuse IDs between layouts** — each layout gets its own `append_random` call.

---

## `markup_shared` Scoping

Locally this is `src/shared.liquid` (`trmnlp` uploads it as `markup_shared`). It runs before every view, so variables and captures defined there are available in all 4 layouts.

```liquid
<!-- markup_shared -->
{% assign cf = trmnl.plugin_settings.custom_fields_values %}
{% assign events_json = events | json %}
{% capture shared_icon %}...{% endcapture %}

<!-- markup (full layout) — cf and events_json available here -->
{{ cf.title }}
```

**Also use `markup_shared` for shared JavaScript modules** — see `JS_PATTERNS.md`.

---

## Plugin Metadata Variables

```liquid
{{ trmnl.plugin_settings.instance_name }}   ← user-named plugin instance
{{ trmnl.plugin_settings.uuid }}             ← unique plugin UUID
{{ trmnl.plugin_settings.icon_url }}         ← icon (if configured)
```

---

## Custom Fields (`settings.yml` → `custom_fields`)

The authoritative schema is `TEMPLATE_GUIDE.md` §19, and every `settings.yml` in this repo follows it.
Each field **requires** `keyname`, `field_type` and `name` (the display label).
Optional keys: `description`, `help_text`, `optional` (default `false`, which means required),
`default`, `placeholder`, `options`, `min`/`max`/`step`, `rows`, `maxlength`,
`multiple`, and conditional visibility via `when`.

```yaml
custom_fields:
- keyname: half_life_hours
  field_type: number
  name: Half-Life (hours)
  description: Caffeine half-life in hours
  default: 5
  min: 1
  max: 12
- keyname: show_completed
  field_type: select
  name: Show completed
  options: ['Yes', 'No']
  default: "no"            # select values are stored LOWERCASE; default must match the value
```

Common `field_type` values: `string`, `number`, `text`, `code`, `password`, `url`,
`select`, `boolean`, `date`, `time`, `time_zone`, `multi_string`, `hidden`, `copyable`,
`copyable_webhook_url` (webhook strategy), `author_bio` (required for the marketplace; keys
`category`, `github_url`, `learn_more_url`, `email_address`), `xhrSelect`,
`xhrSelectSearch`, `plugin_instance_select`. See §19 for the full list.

Values are read via `trmnl.plugin_settings.custom_fields_values.<keyname>`, or directly by keyname
(`{{ half_life_hours }}`). In local previews, mock them under
`trmnl.plugin_settings.custom_fields_values` in `.trmnlp.yml`.

### Number field with a default

```liquid
{% assign limit = cf.show_limit | default: 5 | plus: 0 %}
{% for item in items limit:limit %}...{% endfor %}
```

---

## Webhook Payload Patterns

### Posting from a client

```
POST {webhook_url}
Content-Type: application/json

{
  "events": [...],
  "last_updated": "2026-03-01T08:00:00-05:00"
}
```

### Accessing scalars in Liquid

```liquid
{{ last_updated | date: "%b %-d at %-I:%M %p" }}
```

### Accessing arrays in Liquid

```liquid
{% for event in events %}
  <span class="label" data-clamp="1">{{ event.title }}</span>
{% endfor %}
```

### Passing array to JavaScript

```liquid
var events = {{ events | json }};
```

### Payload size discipline

- Standard plan: ≤ 2kb (target ≤ 1850 bytes for safety)
- TRMNL+: ≤ 5kb
- Always include arrays even when empty: `{ "events": [] }`
- Timestamps must be ISO-8601 with timezone offset: `"2026-03-01T08:30:00-05:00"`
- Prune oldest entries first when approaching limit

---

## Handling Optional Fields Safely

```liquid
<!-- String optional field -->
{% if cf.subtitle and cf.subtitle != "" %}
  <span class="description" data-clamp="1">{{ cf.subtitle }}</span>
{% endif %}

<!-- Boolean optional field -->
{% if cf.show_graph %}
  <svg>...</svg>
{% endif %}

<!-- Number with default -->
{% assign window_hours = cf.window_hours | default: 24 | plus: 0 %}

<!-- Array that might be nil -->
{% if events and events.size > 0 %}
  {% for event in events %}...{% endfor %}
{% else %}
  <span class="label label--gray">No events yet</span>
{% endif %}
```
