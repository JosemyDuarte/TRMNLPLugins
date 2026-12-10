# JavaScript Patterns for TRMNL Plugins

## Mandatory Rules

| Rule | Why |
|---|---|
| Use `DOMContentLoaded` only — never `window.onload` | `window.onload` fires too late or not at all in TRMNL rendering |
| Charts/maps: wait for `window.TRMNLCharts` / `window.TRMNLMaps` with the official short poll (see Charts below) | The adapters ship with the framework runtime, which may load after your script |
| Never use `async function` | Async execution is not guaranteed during TRMNL's render snapshot |
| Always use `append_random` for every element ID | Prevents collisions when multiple plugin instances appear in a mashup |
| Guard shared modules with `window.MyPlugin` check | Prevents re-initialization across layout keys sharing `markup_shared` |
| Guard per-instance runs with a `bound` registry | Prevents duplicate computation when `DOMContentLoaded` fires multiple times |
| Use `var` over `let`/`const` | Broadest compatibility across TRMNL rendering contexts |

---

## Standard Initialization Pattern

```javascript
document.addEventListener("DOMContentLoaded", function () {
  var el = document.getElementById("{{ root_id }}-value");
  if (!el) return;
  // render logic here
});
```

Always guard with `if (!el) return` — the element may not exist in a different layout.

---

## Shared Helper via `markup_shared` (Module Pattern)

Use this when JS logic is shared across multiple layout keys.

### In `markup_shared`:

```javascript
document.addEventListener("DOMContentLoaded", function () {
  if (window.MyPlugin) return;  // prevent re-initialization
  window.MyPlugin = (function () {
    var api = { bound: {} };

    api.render = function (opts) {
      if (!opts || !opts.rootId) return;
      if (api.bound[opts.rootId]) return;  // prevent duplicate render
      api.bound[opts.rootId] = true;

      // Example: update a DOM element
      var valueEl = document.getElementById(opts.rootId + "-value");
      if (!valueEl) return;
      valueEl.textContent = computeSomething(opts.data);
    };

    function computeSomething(data) {
      // internal helper
      return data.length;
    }

    return api;
  })();
});
```

### In each layout (`markup`, `markup_half_horizontal`, etc.):

```liquid
{% assign root_id = "myplugin-full-" | append_random %}
<span id="{{ root_id }}-value">--</span>
<script>
document.addEventListener("DOMContentLoaded", function () {
  if (!window.MyPlugin) return;
  window.MyPlugin.render({
    rootId: "{{ root_id }}",
    data: {{ events | json }}
  });
});
</script>
```

**Key:** Each layout uses a different `append_random` call for `root_id`.

---

## Passing Liquid Data to JavaScript

```javascript
// Scalar number
var halfLife = {{ cf.half_life_hours | default: 5 | plus: 0 }};

// Scalar string (quote it)
var beanName = "{{ cf.bean_name | default: 'Bean' }}";

// Array of objects (json filter)
var events = {{ events | json }};

// Boolean
var showGraph = {{ cf.show_graph | default: false }};
```

**Warning:** Never pass unsanitized user strings directly without escaping or the `json` filter.

---

## Safe Number Coercion

```javascript
function toNumber(value, fallback) {
  var parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : (fallback !== undefined ? fallback : 0);
}

// Usage
var mg = toNumber(event.mg, 0);
var hours = toNumber(cf_half_life, 5);
```

---

## Timestamp Handling

Always require ISO-8601 with explicit timezone offset from webhook payloads.

```javascript
// Parse
var tsMs = Date.parse(item.ts);  // returns milliseconds

// Validate
if (!Number.isFinite(tsMs)) continue;  // skip invalid

// Filter future events
var nowMs = Date.now();
if (tsMs > nowMs) continue;

// Filter by window
var windowMs = windowHours * 3600000;
if (tsMs < nowMs - windowMs) continue;
```

---

## Elapsed Time Formatting

```javascript
function formatAgo(nowMs, eventMs) {
  var diff = Math.max(0, nowMs - eventMs);
  var hours = Math.floor(diff / 3600000);
  var mins = Math.floor((diff % 3600000) / 60000);
  if (hours <= 0 && mins <= 0) return "Just now";
  if (hours <= 0) return mins + "m ago";
  if (mins <= 0) return hours + "h ago";
  return hours + "h " + mins + "m ago";
}
```

---

## Half-Life Decay Formula

```javascript
function remainingMg(mg, elapsedHours, halfLifeHours) {
  return mg * Math.pow(0.5, elapsedHours / halfLifeHours);
}

// Sum active events
var nowMs = Date.now();
var totalMg = 0;
for (var i = 0; i < events.length; i++) {
  var tsMs = Date.parse(events[i].ts);
  if (!Number.isFinite(tsMs) || tsMs > nowMs) continue;
  var elapsedHours = (nowMs - tsMs) / 3600000;
  totalMg += remainingMg(events[i].mg, elapsedHours, halfLifeHours);
}
```

---

## SVG Polyline Graph (No Dependencies)

Minimal inline SVG pattern. No external libraries needed.

### HTML (Liquid template):

```html
{% assign root_id = "myplugin-full-" | append_random %}
<svg class="w--full" viewBox="0 0 300 90" role="img" aria-label="Trend line">
  <!-- baseline -->
  <polyline points="0,86 300,86" fill="none" stroke="currentColor" stroke-width="1"></polyline>
  <!-- data line (initial fallback) -->
  <polyline id="{{ root_id }}-line" points="0,86 300,86"
    fill="none" stroke="currentColor" stroke-width="2"></polyline>
</svg>
```

### JavaScript:

```javascript
function buildPolyline(series, width, height, pad) {
  var maxY = 0;
  for (var i = 0; i < series.length; i++) {
    if (series[i].y > maxY) maxY = series[i].y;
  }
  if (maxY < 1) maxY = 1;
  var innerW = width - pad * 2;
  var innerH = height - pad * 2;
  var denom = Math.max(1, series.length - 1);
  var out = [];
  for (var i = 0; i < series.length; i++) {
    var x = pad + (i / denom) * innerW;
    var y = height - pad - (series[i].y / maxY) * innerH;
    out.push(x.toFixed(2) + "," + y.toFixed(2));
  }
  return out.join(" ");
}

// Get actual viewBox dimensions at render time
var lineEl = document.getElementById("{{ root_id }}-line");
if (lineEl) {
  var vb = lineEl.ownerSVGElement.viewBox.baseVal;
  var w = (vb && vb.width) ? vb.width : 300;
  var h = (vb && vb.height) ? vb.height : 90;
  var points = buildPolyline(series, w, h, 4);
  lineEl.setAttribute("points", points);
}
```

### Building a time series from events:

```javascript
var windowMs = windowHours * 3600000;
var startMs = nowMs - windowMs;
var steps = 40;  // number of sample points
var series = [];
for (var s = 0; s <= steps; s++) {
  var sampleMs = startMs + (s / steps) * windowMs;
  var mg = 0;
  for (var i = 0; i < events.length; i++) {
    var tsMs = Date.parse(events[i].ts);
    if (!Number.isFinite(tsMs) || tsMs > sampleMs) continue;
    var elapsedH = (sampleMs - tsMs) / 3600000;
    mg += events[i].mg * Math.pow(0.5, elapsedH / halfLifeHours);
  }
  series.push({ y: mg });
}
```

---

## Charts: `TRMNLCharts` (Framework 3.2+, preferred)

Framework 3.4 bundles `TRMNLCharts`, a Highcharts adapter that takes series colors, grid
lines and chart text from the framework. Charts then adapt to 1-bit, 4-bit, dark mode and
themes with no hard-coded colors. This is the official pattern
(https://trmnl.com/framework/docs/3.4/chart). Wait for the runtime, then build inside
`TRMNLCharts.watch()`:

```html
{% assign root_id = "chart-full-" | append_random %}
<div id="{{ root_id }}" class="w--full"></div>
<script src="https://trmnl.com/js/highcharts/12.3.0/highcharts.js"></script>
<script>
(function () {
  var el = "{{ root_id }}";
  var data = {{ series_points | json }};
  function build() {
    TRMNLCharts.watch(el, function () {
      var px = function (v) { return TRMNLPaint.px(v, { el: el }); };
      return Highcharts.chart(el, TRMNLCharts.merge(TRMNLCharts.options({ el: el }), {
        chart: { height: px(220) },
        plotOptions: { series: { lineWidth: px(3) } },
        series: [{ data: data, color: TRMNLCharts.series(0, 1, { el: el }) }]
      }));
    });
  }
  var tries = 0;
  (function whenReady() {
    if (window.TRMNLCharts && window.Highcharts) return build();
    if (++tries > 200) return;
    setTimeout(whenReady, 50);
  })();
})();
</script>
```

- `TRMNLCharts.options()` returns the recommended settings: a transparent background, no animation, no chrome, and framework-resolved axes and text. Layer your overrides on top with `merge()`.
- Color series with `TRMNLCharts.series(i, n)`, never a literal hex value.
- For legend swatches, tag elements with `data-chart-series="i" data-chart-series-count="n"`, then call `TRMNLCharts.applySwatches({ el })`.
- Convert pixel numbers with `TRMNLPaint.px()` so they follow the screen scale.
- For line/multi-series/bar/gauge examples and the Chartkick variant, see the official Chart page.

### Plain Highcharts (plugins pinned below 3.2)

Without `TRMNLCharts`, `animation: false` is mandatory, or charts render blank:

```html
{% assign root_id = "chart-full-" | append_random %}
<div id="{{ root_id }}-chart" class="w--full h--full"></div>
<script src="https://trmnl.com/js/highcharts/12.3.0/highcharts.js"></script>
<script>
document.addEventListener("DOMContentLoaded", function () {
  var el = document.getElementById("{{ root_id }}-chart");
  if (!el) return;
  Highcharts.chart(el, {
    chart: { animation: false, backgroundColor: "transparent" },
    title: { text: null },
    legend: { enabled: false },
    credits: { enabled: false },
    plotOptions: { series: { animation: false, enableMouseTracking: false, marker: { enabled: false } } },
    series: [{ type: "line", color: "#000000", data: {{ data_array | json }} }]
  });
});
</script>
```

### Multi-Series (Grayscale with Pattern Fill)

```javascript
// Include pattern-fill plugin
// <script src="https://trmnl.com/js/highcharts/12.3.0/pattern-fill.js"></script>
series: [
  { data: [...], color: "#000000" },
  { data: [...], color: {
    pattern: {
      path: { d: "M 0 5 L 5 0 M -1 1 L 1 -1 M 4 6 L 6 4", strokeWidth: 2 },
      width: 5, height: 5, color: "#000000"
    }
  }}
]
```

### Gauge Chart

```javascript
{
  chart: { type: "solidgauge", animation: false },
  yAxis: {
    min: 0, max: 100,
    lineWidth: 0,
    tickPositions: []
  },
  series: [{
    innerRadius: "60%",
    data: [75]
  }],
  pane: {
    startAngle: -140,
    endAngle: 140,
    background: [{ outerRadius: "100%", innerRadius: "60%", backgroundColor: "#e0e0e0" }]
  }
}
```

---

## Mashup Safety Rules

1. **Every ID must be unique per instance.** Use `append_random` on every layout.
2. **`window.MyPlugin` guard** in `markup_shared` prevents re-initialization.
3. **`api.bound[rootId]` registry** prevents duplicate computation per element.
4. **Never assume your plugin is the only one in the document.** Another plugin runs in the same DOM.
5. **Never use global variables** that could clash with other plugins. Namespace everything under `window.MyPlugin`.
6. **Test in mashup** (2x2 layout) before submitting — ID collisions only appear in mashup context.

### Checklist for Every JS Block

```
- [ ] ID uses append_random
- [ ] DOMContentLoaded (not window.onload)
- [ ] Guard: if (!el) return
- [ ] Guard: if (api.bound[rootId]) return
- [ ] No async function
- [ ] var (not let/const)
- [ ] All globals namespaced under window.MyPlugin
```

---

## DOM Update Patterns

### Update text content

```javascript
var el = document.getElementById("{{ root_id }}-value");
if (el) el.textContent = formattedValue;
```

### Update SVG attribute

```javascript
var polyline = document.getElementById("{{ root_id }}-line");
if (polyline) polyline.setAttribute("points", pointsString);
```

### Show/hide an element

```javascript
var el = document.getElementById("{{ root_id }}-status");
if (el) el.style.display = showIt ? "block" : "none";
```

### Update progress bar fill

The official progress-bar markup sets `.fill` width inline (`<div class="fill" style="width: 40%">`).
Prefer computing it in Liquid. When it must come from JS:

```javascript
var fill = document.getElementById("{{ root_id }}-fill");
if (fill) fill.style.width = percentage.toFixed(1) + "%";
```
