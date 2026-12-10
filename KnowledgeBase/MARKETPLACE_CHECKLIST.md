# Marketplace & Recipe Submission Checklist

## When to Use This

- Publishing a Private Plugin as a **Recipe**
- Submitting a **Public (Third-Party OAuth) Plugin**
- Self-reviewing before sharing or handing off

---

## 1. Structure and Markup Compliance

- [ ] Root wrapper uses the `layout` class (e.g. `layout layout--col`); no `view`/`view--*` wrapper
- [ ] Exactly **one** `layout` element per view
- [ ] `title_bar` is a **sibling** of `layout`, not a child
- [ ] Semantic hierarchy used: `title` → `value` → `label` → `description`
- [ ] No `<style>` blocks and no inline `style="..."`, except the progress-bar `.fill` width and chart/map library DOM
- [ ] No emoji characters
- [ ] Only classes that exist in the plugin's `framework_version` (see `FRAMEWORK.md`)
- [ ] No non-TRMNL utility frameworks (no Tailwind, no Bootstrap)
- [ ] Dividers use `divider` class, not CSS borders
- [ ] Vertical separations use `divider divider--v`
- [ ] Photos use `image-dither`; monochrome icons use `image--adaptive` (3.2+)
- [ ] Title-bar icon is inline (SVG/base64 in `shared.liquid`), not a remote URL
- [ ] Text clamping uses `data-clamp="{n}"` (not legacy `clamp--{n}` classes)
- [ ] Borders use shade steps `border--h-{10…75}` / `border--v-{10…75}` (numbered `1–7` are deprecated)

---

## 2. All Layout Keys Populated Meaningfully

- [ ] `markup` — full screen (800×480), shows primary content
- [ ] `markup_half_horizontal` — horizontal half view, meaningful abbreviated content
- [ ] `markup_half_vertical` — vertical half view, meaningful abbreviated content
- [ ] `markup_quadrant` — 2×2 quadrant, most essential metric only
- [ ] No layout shows placeholder text (e.g. "coming soon", "TODO")
- [ ] Each layout is independently useful — not just a smaller copy of another

---

## 3. JavaScript Rules

- [ ] Uses `DOMContentLoaded` only (no `window.onload`)
- [ ] No `async function` anywhere
- [ ] All element IDs reference `append_random` (e.g. `{% assign root_id = "prefix-" | append_random %}`)
- [ ] Every ID used in JS is generated with a separate `append_random` call per layout
- [ ] Shared JS lives in `markup_shared` with `if (window.MyPlugin) return;` guard
- [ ] Per-layout JS guards with `api.bound[rootId]` registry
- [ ] All JS uses `var` (not `let` or `const`)
- [ ] All globals namespaced under `window.MyPlugin` (or equivalent)
- [ ] Tested in mashup (2×2) — no ID collisions across plugin instances

---

## 4. Custom Fields

- [ ] `author_bio` field present with 1–2 categories (required for marketplace)
- [ ] `copyable_webhook_url` field present (webhook strategy only)
- [ ] All custom fields have `keyname`, `field_type`, a clear `name`, and a `description`
- [ ] All custom fields are actively used in at least one layout
- [ ] Optional fields are marked `optional: true`
- [ ] Sensible `default` values provided for all non-optional fields (select defaults are lowercase)
- [ ] No unused custom fields

---

## 5. Data Contracts (Webhook Plugins)

- [ ] Payload always includes arrays even when empty: `{ "events": [] }`
- [ ] All timestamps are ISO-8601 with explicit timezone offset: `"2026-03-01T08:30:00-05:00"`
- [ ] Payload stays under 2kb (standard) or 5kb (TRMNL+)
- [ ] Client prunes oldest entries first when approaching size limit
- [ ] Webhook schema is documented in the plugin's README or RECIPE.md

---

## 6. Third-Party OAuth (Public Plugin Only)

- [ ] All 5 server endpoints implemented and reachable
- [ ] Tokens stored per `user_uuid`, not globally
- [ ] Polling cadence: no faster than 30 minutes
- [ ] `force_refresh=true` handled (max re-poll every 5 minutes)
- [ ] Cached snapshot returned when external API is unreachable
- [ ] 401 triggers token refresh; persistent 401 surfaces Reconnect CTA
- [ ] `uninstallation_webhook_url` cleans up stored tokens
- [ ] Server handles multiple concurrent `user_uuid` values independently

---

## 7. Metadata and Presentation

- [ ] Plugin title starts with uppercase, is ≤ 50 characters
- [ ] Icon is configured and renders clearly at small sizes
- [ ] Content is family-friendly and moderation-safe
- [ ] Demo-safe data shown in all layouts (no real personal tokens/credentials)
- [ ] Plugin name and description accurately describe what the plugin does

---

## 8. Smart Engines Applied Correctly

- [ ] `data-value-fit="true"` on value elements showing large or variable-length numbers
- [ ] `data-value-format="true"` on values that could reach 5+ digits
- [ ] `data-clamp="{n}"` on text that may exceed its container; lists use one `columns` > `column` with `data-overflow-max-cols`
- [ ] `data-content-limiter="true"` used on rich text blocks that vary in length
- [ ] `data-overflow-counter="true"` present if overflow items should be counted

---

## 9. TRMNL X Compatibility (lg: breakpoint)

- [ ] `lg:` responsive prefixes tested where layout benefits from larger sizes
- [ ] `--base` reset modifier used where needed at `lg:` breakpoint
- [ ] Container query units (`cqw`/`cqh`) used if viewport-relative sizing is needed in mashups
- [ ] Arbitrary pixel sizes (`w--[Npx]` / `h--[Npx]`) stay within 0–128px; larger sizes use the fixed scale or `cqw`/`cqh`

---

## 10. Final Review

- [ ] Each layout previewed in the TRMNL plugin editor at all 4 view sizes
- [ ] Tested with empty/null data — graceful fallback label shown (not blank or broken)
- [ ] Tested with maximum data — no overflow errors, smart engines handle correctly
- [ ] Tested with multiple plugin instances in a mashup (2×2) — no ID collisions
- [ ] README or RECIPE.md written with: setup steps, custom field descriptions, payload contract (if webhook)
- [ ] All checklist items above are cleared

---

## Quick Fixes Reference

| Problem | Fix |
|---|---|
| Text overflows container | Add `data-clamp="{n}"` or `data-overflow="true"` |
| Large number truncated weirdly | Add `data-value-fit="true"` |
| Big number not abbreviated | Add `data-value-format="true"` |
| ID collision in mashup | Add `append_random` to all element IDs |
| JS runs twice | Add `if (api.bound[rootId]) return;` guard |
| JS module re-initialized | Add `if (window.MyPlugin) return;` in markup_shared |
| Blank chart in TRMNL | Add `animation: false` to Highcharts config |
| Divider wrong contrast | Use `divider--on-white` / `divider--on-dark` manual override |
| Border too heavy | Use a lighter shade step (`border--h-10` darkest … `border--h-75` lightest) |
| Clamping not working | v2: use `data-clamp="{n}"` — automatic clamping was removed |
