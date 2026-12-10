# Plugin Types & Architecture Strategies

## Decision Tree

```
Q1: Does the data require per-user authentication (OAuth)?
  YES → Third-Party / Public Plugin (OAuth)
  NO  →
    Q2: Is the data pushed by an external client (phone shortcut, server script)?
      YES → Private Plugin, Webhook strategy
      NO  → Private Plugin, Static strategy (custom fields only)
```

---

## Static Plugin

**When to use:** Display-only data the user sets manually via custom fields. No external data source.

**Examples:** EspressoRecipe, Days Left This Year, any personal dashboard with static inputs.

### Setup Steps

1. Create a **Private Plugin** in TRMNL dashboard.
2. Choose **Static** strategy.
3. Define custom fields (no webhook URL needed).
4. Template accesses fields via: `{% assign cf = trmnl.plugin_settings.custom_fields_values %}`
5. Publish as **Recipe** for marketplace sharing.

### Refresh Behavior

Manual save triggers re-render. Device shows latest rendered output on next refresh cycle.

### Template Pattern

```liquid
{% assign cf = trmnl.plugin_settings.custom_fields_values %}
<section class="layout layout--col layout--top gap--small">
  <span class="title">{{ cf.title | default: "My Plugin" }}</span>
  <span class="value value--xxlarge">{{ cf.metric | default: "--" }}</span>
  <span class="description" data-clamp="2">{{ cf.notes | default: "" }}</span>
</section>
```

---

## Webhook Plugin

**When to use:** An external client (iOS Shortcut, cron script, automation) pushes data to TRMNL on events. Data is user-specific and originates from their own device/network.

**Examples:** Reminders (a script posts the reminder lists).

### Setup Steps

1. Create a **Private Plugin** in TRMNL dashboard.
2. Choose **Webhook** strategy.
3. Add a `copyable_webhook_url` custom field so the user can copy their unique endpoint.
4. External client POSTs JSON to the webhook URL.
5. Payload variables become available at root Liquid scope on next render.

### Webhook URL Custom Field

```yaml
- name: webhook_url
  label: Webhook URL
  field_type: copyable_webhook_url
  description: "Copy this URL into your iOS Shortcut or script"
```

### Client Posting Pattern

```
POST {webhook_url}
Content-Type: application/json

{
  "events": [
    { "ts": "2026-03-01T08:30:00-05:00", "mg": 80, "label": "Espresso" }
  ],
  "last_updated": "2026-03-01T08:30:00-05:00"
}
```

### Payload Constraints

| Plan | Limit | Safe target |
|---|---|---|
| Standard | 2kb | ≤ 1850 bytes |
| TRMNL+ | 5kb | ≤ 4800 bytes |

**Rules:**
- Always include arrays even when empty: `{ "events": [] }`
- All timestamps must be ISO-8601 with explicit timezone offset: `"2026-03-01T08:30:00-05:00"`. Never assume UTC.
- Prune oldest entries first when approaching size limit.
- Keep schema stable — TRMNL caches last payload; partial updates replace the whole context.

### Accessing Payload in Liquid

```liquid
{{ last_updated | date: "%b %-d at %-I:%M %p" }}
{% for event in events limit:10 %}
  <span class="label" data-clamp="1">{{ event.label }}</span>
  <span class="description">{{ event.ts | date: "%-I:%M %p" }}</span>
{% endfor %}
```

### Passing to JavaScript

```liquid
var events = {{ events | json }};
var lastUpdated = "{{ last_updated }}";
```

---

## Third-Party / Public Plugin (OAuth)

**When to use:** User data from an external API requiring per-account authentication (OAuth 2.0).

**Examples:** TraktWastedTime, GitHub (official), Reddit.

### Architecture Overview

```
User installs plugin
  → TRMNL redirects to installation_url (your server)
  → Your server begins OAuth flow with provider
  → Provider redirects back with auth code
  → Your server POSTs to installation_success_webhook_url with tokens
  → TRMNL stores user_uuid ↔ your_server association
  → On each device refresh, TRMNL calls plugin_markup_url
  → Your server fetches cached data, returns rendered HTML for all layout keys
```

### Required Server Endpoints

| TRMNL key | Your endpoint responsibility |
|---|---|
| `installation_url` | Begin OAuth; redirect user to provider authorization URL |
| `installation_success_webhook_url` | Receive auth code; exchange for tokens; store by `user_uuid` |
| `plugin_management_url` | Settings page shown in TRMNL (reconnect, preferences) |
| `plugin_markup_url` | Return rendered markup object with all 4 layout keys |
| `uninstallation_webhook_url` | Clean up stored tokens for the given `user_uuid` |

### `plugin_markup_url` Response Shape

```json
{
  "markup": "<section class=\"layout\">...</section>",
  "markup_half_horizontal": "...",
  "markup_half_vertical": "...",
  "markup_quadrant": "...",
  "markup_shared": "..."
}
```

### Caching Rules

- Cache aggregates keyed by `user_uuid`.
- Honor `force_refresh=true` query param: trigger immediate re-poll of external API.
  - Maximum every 5 minutes (rate-limit your re-poll).
- If external API is unreachable: return last cached snapshot + a `description` warning label.
- Polling cadence: every 30–60 minutes is appropriate for most APIs.

### Error State Handling

| Condition | Response |
|---|---|
| Token missing / first install | Show label + description: "Visit settings to connect your account" |
| 401 from external API | Attempt token refresh. If still 401: surface "Reconnect" CTA in management page |
| Unexpected payload shape | Log, return cached snapshot, surface description warning |
| External API unreachable | Return cached snapshot + warning label |

### Token Storage Best Practices

- Store tokens encrypted at rest.
- Key by `user_uuid` (never globally).
- Store both `access_token` and `refresh_token` with `expires_at`.
- On `expires_at` approach: proactively refresh before the next `plugin_markup_url` call.

### Private Fallback (No Server)

Some third-party APIs allow users to generate personal tokens manually:
- User pastes `access_token` + `username` into custom fields.
- No OAuth flow required, no server needed.
- Limitation: tokens expire and require manual refresh.
- Best for: APIs with long-lived tokens (Trakt read-only tokens, API keys).

---

## Plugin Data API (Debugging)

```
GET https://api.usetrmnl.com/private_api/plugin/{uuid}/data
```

Returns the latest plugin JSON including rendered markup and last payload. Useful for:
- Verifying what a webhook delivered
- Debugging rendering differences across layouts
- Checking last-updated timestamps

---

## Refresh and Polling Summary

| Strategy | What triggers re-render |
|---|---|
| Static | User saves custom fields in dashboard |
| Webhook | Each POST to webhook URL triggers re-render on next device refresh |
| Third-party | `plugin_markup_url` called on every device refresh cycle |

Device refresh schedule is set by the user in TRMNL settings (e.g. every 15–60 min).

---

## Marketplace vs Private vs Recipe vs Public

| Type | Visibility | Requirements |
|---|---|---|
| **Private Plugin** | Personal use only | Any strategy; no author_bio needed |
| **Recipe** | Community marketplace | All 4 layout keys + `author_bio` field + icon + title ≤ 50 chars |
| **Public Plugin** | Full marketplace listing | Recipe requirements + hosted OAuth server |

### Author Bio Field (Required for Recipe/Public)

```yaml
- name: author_bio
  field_type: author_bio
  categories:
    - health_fitness
    - productivity
```

Available categories: `health_fitness`, `productivity`, `finance`, `entertainment`, `sports`, `news`, `social`, `weather`, `home`, `developer`.
