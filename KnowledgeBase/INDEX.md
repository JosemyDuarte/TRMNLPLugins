# TRMNL Plugin Development — Knowledge Base Index

Reference for building, previewing and publishing TRMNL plugins in this repo.
The target is **TRMNL Framework 3.4**. The source of truth is the official docs at
https://trmnl.com/framework/docs/3.4. Every page there is also available as Markdown
(`…/3.4/<page>.md`), and `./scripts/fetch-framework-docs.sh` saves them all to
`KnowledgeBase/official/3.4/` for offline lookup.

## Which file to open

| File | Open it when you need to… |
|---|---|
| `FRAMEWORK.md` | Look up a class, size ladder, engine attribute, device or responsive prefix. **Verified against the live 3.4 CSS.** Also lists the known errors in the bundled guides. |
| `LIQUID_AND_DATA.md` | Access plugin data, write Liquid, define custom fields |
| `PLUGIN_TYPES.md` | Pick a strategy (static / polling / webhook / OAuth) |
| `JS_PATTERNS.md` | Add client JS, charts (`TRMNLCharts`), SVG, or mashup-safe scripts |
| `LOCAL_PREVIEW.md` | Render previews with `scripts/preview.sh` and write `.trmnlp.yml` mock data |
| `MARKETPLACE_CHECKLIST.md` | Self-review before publishing a recipe or public plugin |

### Bundled official TRMNL agent guides (verbatim; never hand-edit)

| File | Use it for |
|---|---|
| `AGENT_PROMPT.md` | TRMNL's own agent workflow: data-first gate, spatial proportioning, hard design rules |
| `TEMPLATE_GUIDE.md` | Design guidance: view adaptation strategy (§15), e-ink design philosophy (§16), production examples (§17–18), custom-field schema (§19) |
| `FRAMEWORK_V3_GUIDE.md` | v3 palette, grayscale scale, and v2→v3 migration |

These guides predate some of 3.4 and contain a few errors (for example `data-progress`,
which doesn't exist). **Where they disagree with `FRAMEWORK.md`, `FRAMEWORK.md` wins.**
It lists each known conflict.

## Plugins in this repo (use one as a structural reference)

| Plugin | Strategy | Framework | Good reference for |
|---|---|---|---|
| `Reminders` | Webhook | 3.1.1 | Lists: `columns` + `item`, grouped sections, count chips, portrait rules |
| `TimeLeft` | Static | 3.1.1 | Progress bars, hero values, custom fields |
| `Pregnancy` | Polling | 3.1.1 | Progress bars, grid stats |
| `EspressoRecipe` | Static | 2.3.7 | Pure Liquid with custom fields and `item` (older framework pin) |
| `USMap` | Static | 3.4.0 | `shared.liquid`, SVG maps |
| `WorldMap` | Static | 3.1.1 | SVG maps (uses `<style>` blocks; don't copy that) |
| `TraktWastedTime` | Polling (OAuth) | 2.3.7 | OAuth polling (WIP; uses a remote URL title-bar icon; don't copy that) |

No plugin follows every 3.4 practice yet. Take structure from them, and take
class names from `FRAMEWORK.md`.

## Key constraints

- You write a single `layout` element (+ an optional sibling `title_bar`). Never write any `view` / `view--*` wrapper.
- Exactly one `layout` per view. `layout--*` modifiers need `layout` on the same element. Inner wrappers use `flex` / `grid` / `columns`.
- No `<style>` and no inline `style=`. The exceptions are the progress-bar `.fill` width and DOM created by chart/map libraries.
- No emoji. Use `trmnl.com`, never `usetrmnl.com`.
- JS: `DOMContentLoaded` (no `window.onload`, no `async function`); every element ID uses `append_random`.
- All 4 views must exist and each must show meaningful content.
- Webhook payload limit: 2kb standard, 5kb TRMNL+.
- The plugin's `framework_version` (in `src/settings.yml`) decides which classes exist when it renders. See `FRAMEWORK.md` → "Framework version per plugin".

## Device breakpoints

| Prefix | Device | Layout space |
|---|---|---|
| (none) / `md:` | TRMNL OG (1-bit), OG V2 (2-bit) | 800×480 |
| `lg:` | TRMNL X (4-bit, Inter font) | 1040×780 CSS px (1872×1404 physical, 1.8×) |

## Runtime engine order

Images → Index Widths → Value Formatting → Fit Value → Grid Gaps → Column Gaps → Overflow → Clamp → Table Overflow → Content Limiter → Pixel-Perfect Fonts
