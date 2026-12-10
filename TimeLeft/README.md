# TimeLeft

A TRMNL plugin that shows how much time is left in the current day, week, month, and year.

---

## Plugin Strategy

**Static plugin, no custom fields required.** All metrics are derived from Liquid's `"now"` pseudo-variable, which is evaluated fresh at each device refresh cycle — no external data source, no webhook, no user input.

---

## Metrics

| Metric | Liquid source | Formula |
|---|---|---|
| Hours left in day | `"now" \| date: "%-H"` | `23 - current_hour` |
| Days left in week | `"now" \| date: "%u"` (ISO: Mon=1, Sun=7) | `7 - day_of_week` (0 on Sunday) |
| Days left in month | `"now" \| date: "%-d"` + month lookup | `days_in_month - current_day` |
| Days left in year | `"now" \| date: "%j"` + leap year check | `days_in_year - day_of_year` |

---

## Liquid Computation Details

**Days in month** — requires a `{% case month %}` lookup table (31/30/28/29) since Liquid has no built-in `days_in_month` filter.

**Leap year** — `year | modulo: 4 == 0` is sufficient for practical date ranges. February gets 29 days on leap years.

**No JavaScript needed** — all computation is pure Liquid arithmetic; no `<script>` blocks required.

---

## Refresh Behavior

The template re-evaluates `"now"` on every device refresh cycle (15–60 min, user-configured). This is the resolution limit: metrics update at each refresh, not in real-time. **Hours left in day** will lag by up to ~1 hour between refreshes — acceptable for an e-ink display.

---

## Timezone Limitation

`"now"` resolves in the TRMNL server's timezone (UTC or platform-configured). Without a `time_zone` custom field, the "hours left in day" will be off for users in non-UTC timezones. Since the requirement is zero input, this is a known constraint.

---

## Custom Fields

Only `author_bio` (required for Recipe/marketplace submission). No other fields.

---

## Files

```
TimeLeft/
├── src/
│   ├── full.liquid
│   ├── half_horizontal.liquid
│   ├── half_vertical.liquid
│   └── quadrant.liquid
└── .trmnlp.yml          ← mock with hardcoded trmnl.plugin_settings.instance_name only
```

The `.trmnlp.yml` mock data can be minimal since all metrics are computed from `"now"` at render time — the preview will show real values from the moment the preview script runs.
