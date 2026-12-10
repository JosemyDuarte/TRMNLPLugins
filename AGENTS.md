# CLAUDE.md

Guidance for working in this repository.

## What this repo is

A monorepo of **TRMNL e-ink display plugins**. Each top-level directory is one
plugin (e.g. `Reminders/`, `TimeLeft/`, `EspressoRecipe/`). Plugins are built with
the **TRMNL Framework 3.4** (each plugin pins its version in `src/settings.yml` →
`framework_version`) and rendered/published with
[`trmnlp`](https://github.com/usetrmnl/trmnlp), the official self-hosted preview
& deploy tool, run here via the `trmnl/trmnlp` Docker image.

`WorldMapPicker/` is the exception — a small Cloudflare-Workers web app (a region
picker), not a TRMNL plugin. `KnowledgeBase/` and `scripts/` are shared tooling.

## Plugin structure (canonical layout)

`trmnlp` reads each plugin from a `src/` subfolder. Every plugin uses:

```
{Plugin}/
├── src/
│   ├── full.liquid              # all 4 views are REQUIRED
│   ├── half_horizontal.liquid
│   ├── half_vertical.liquid
│   ├── quadrant.liquid
│   ├── shared.liquid           # (optional) runs before every view: icon, partials, shared vars
│   ├── transform.js            # (optional) reshapes polling/webhook data before Liquid
│   └── settings.yml            # plugin config; holds the plugin `id` + `framework_version` (uploaded to TRMNL)
├── .trmnlp.yml                 # local mock data for preview (NOT uploaded)
├── plugin_form.yaml            # (optional) custom-field definitions authoring doc
├── demo-payload.json           # (optional) captured real webhook/polling payload; checked by check-data.sh
├── LAYOUT_PLAN.md              # per-view layout plan (scripts/plan.sh); the planning gate
└── previews/                   # preview PNGs (committed) + HTML renders (git-ignored)
```

- **`src/` is the convention** — chosen so `preview.sh`, `push.sh`, and all
  upstream `trmnlp` commands work with no path remapping. (Earlier this repo used
  `views/`; it was renamed in a single commit. Don't reintroduce `views/`.)
- **`.trmnlp.yml`** holds preview-only mock data under `variables:` and a
  `watch:` list (`src` + `.trmnlp.yml`). It is never uploaded to TRMNL.
- **`settings.yml`** is the only plugin file that carries the server `id`.
  It does not exist until a plugin is first created/pulled — see *Publishing*.

## KnowledgeBase/ — read this before writing layouts

`KnowledgeBase/` is the local TRMNL reference. **The source of truth is the
official Framework 3.4 docs** at https://trmnl.com/framework/docs/3.4. Every page
there is available as Markdown at `…/3.4/<page>.md`, and
`./scripts/fetch-framework-docs.sh` saves all of them to the git-ignored
`KnowledgeBase/official/3.4/`. **Start at `KnowledgeBase/INDEX.md`**, then open
the targeted file you need:

| File | For |
|---|---|
| `INDEX.md` | Navigation, key constraints, device breakpoints, which plugin to use as a reference |
| `FRAMEWORK.md` | Verified 3.4 class/engine/device reference, plus the known errors in the bundled guides. **Wins over every other local file.** |
| `LIQUID_AND_DATA.md` | Liquid templating, data access, custom-field schema |
| `PLUGIN_TYPES.md` | Choose a strategy: static / webhook / OAuth-polling |
| `JS_PATTERNS.md` | Charts (`TRMNLCharts`), SVG, mashup-safe client JS |
| `LOCAL_PREVIEW.md` | How `scripts/preview.sh` works and how to write `.trmnlp.yml` |
| `MARKETPLACE_CHECKLIST.md` | Recipe / marketplace submission |

Non-negotiable constraints (full list in `FRAMEWORK.md`): you write only a single `layout`
element (+ a sibling `title_bar`), exactly one `layout` per view, never any
`view`/`view--*` wrapper, no `<style>` and no inline `style=` (except the official
progress-bar `.fill` width), no emoji, no `async`/`window.onload` (use
`DOMContentLoaded`), and all JS element IDs use `append_random` for mashup safety.

## The `trmnl-layout` skill

`.claude/skills/trmnl-layout/` encodes the layout workflow (the 4-view mandate,
the preview-iterate loop, cross-device rules for TRMNL OG and TRMNL X). **It
auto-triggers when building or editing any plugin layout** — let it. It pulls
from `KnowledgeBase/` and the scripts below.

## Scripts

All scripts run from the repo root and use the `trmnl/trmnlp` Docker image
(Docker must be installed and running). The image tag is **pinned** in
`scripts/lib/env.sh` (currently `v0.34.0`) so local runs and CI render as closely as possible
screenshots. To upgrade trmnlp, bump the tag there, re-render every plugin, and commit
the new PNGs in the same PR. `TRMNLP_IMAGE=…` overrides the tag for one run.
`preview.sh` also renders on **`linux/amd64`** (`TRMNLP_PLATFORM`), even on Apple Silicon
where Docker emulates it: arm64 anti-aliases Inter slightly differently, so Mac renders
would otherwise differ more from CI's. Renders still aren't always byte-identical across
machines, which is why CI reports screenshot differences instead of committing them.

### `scripts/preview.sh <PluginDir>` — render locally

Renders all 4 views to `{PluginDir}/previews/` as HTML + two PNG variants each
(`*_og.png` = 800×480 TRMNL OG, 1-bit; `*_x.png` = TRMNL X at 1872×1404 physical
pixels, which is its 1040×780 CSS layout at 1.8×, 4-bit). Uses
`{PluginDir}/.trmnlp.yml` mock data. Read the PNGs with the `Read` tool to
inspect them. The PNGs are committed, so they show how each plugin looks in the
repo and in PR diffs. Run after every layout change, and commit the regenerated PNGs
in the same change (the HTML renders are git-ignored).

`--variants[=portrait,dark,2bit]` also renders review-only PNGs into
`{PluginDir}/previews/variants/` (git-ignored): portrait (sideways screen), dark mode
(the `dark_mode` setting) and 2-bit (TRMNL OG V2). Check them once per layout change.

```bash
./scripts/preview.sh Reminders
```

### `scripts/check-data.sh <PluginDir>` — data-first gate

Checks that every variable path the views read exists in the data they render with
(the same data `preview.sh` uses: source data + `.trmnlp.yml` overrides + transform; for
webhook plugins the transform runs as on a webhook post). It parses with TRMNL's own Liquid
and follows `for` loops and `assign` aliases. `--payload demo-payload.json` checks a captured
real payload instead of the mock. `--shape` prints the data shape (run it before writing markup).

```bash
./scripts/check-data.sh TraktWastedTime --payload demo-payload.json
```

### `scripts/plan.sh <PluginDir>` — planning gate

Creates `{PluginDir}/LAYOUT_PLAN.md` (blocks, space shares, main axis, cuts and X changes
for each of the 4 views, pre-filled with the real data shape). `--check` fails while any
TODO is left. Commit the plan with the plugin.

```bash
./scripts/plan.sh TraktWastedTime --check
```

### `scripts/lint.sh <PluginDir>` — trmnlp's best-practice checks

Runs `trmnlp lint`: nested layouts, title bar inside layout, classes that don't exist in
the plugin's pinned `framework_version`, inline styles, async JS, unknown filters, and more.

```bash
./scripts/lint.sh TraktWastedTime
```

### `scripts/fetch-framework-docs.sh [version]` — official docs offline

Downloads every official Framework docs page (default `3.4`) as Markdown into
`KnowledgeBase/official/<version>/` (git-ignored). Use it when you need detail that
`KnowledgeBase/FRAMEWORK.md` doesn't cover. Those pages are the source of truth.

```bash
./scripts/fetch-framework-docs.sh
```

### `scripts/login.sh` — authenticate (run once)

Runs `trmnlp login` and saves your API key to
`~/.config/trmnlp/config.yml` on the host (persisted across the throwaway
container, reused by `push.sh`). Paste your key from https://trmnl.com/account
when prompted. CI/non-interactive alternative: export `TRMNL_API_KEY` and skip
this.

```bash
./scripts/login.sh
```

### `scripts/push.sh <PluginDir>` — publish

Uploads `{PluginDir}/src/` (the `.liquid` views + `settings.yml`) to TRMNL.
`.trmnlp.yml` is not uploaded. Also: `./scripts/push.sh list` shows your plugins
and their IDs.

```bash
./scripts/push.sh Reminders
./scripts/push.sh list
```

**⚠️ The plugin-id lifecycle — read before first push.** `trmnlp push` decides
*which* server plugin to update from the `id` in `src/settings.yml`:

- **No `settings.yml` / no `id`** → push **creates a brand-new plugin** on every
  run (and writes the new id back into `settings.yml`). `push.sh` detects this
  and prompts for explicit confirmation so you don't accidentally create
  duplicates.
- **To update a plugin that already exists** on TRMNL (e.g. one built in the web
  editor): adopt it first so `settings.yml` gets seeded with its id —

  ```bash
  ./scripts/push.sh list            # find the ID
  # then pull it once to create src/settings.yml with that id + its custom_fields:
  docker run --rm -e XDG_CONFIG_HOME=/root/.config \
    -v "${XDG_CONFIG_HOME:-$HOME/.config}/trmnlp:/root/.config/trmnlp" \
    -v "$PWD/<PluginDir>:/plugin" \
    trmnl/trmnlp pull --force --id <ID>
  ./scripts/push.sh <PluginDir>     # now updates that plugin
  ```

- **Commit `src/settings.yml`** after the first push/pull so the id is durable
  and future pushes keep updating the same plugin.

Note: `plugin_form.yaml` (where present) is an authoring doc for custom-field
definitions; the authoritative copy lives under `custom_fields` in
`settings.yml` once the plugin is pulled.

## CI (GitHub Actions)

- **`.github/workflows/plugins.yml`** runs on every PR. For each plugin the PR touches
  (or every plugin, when `scripts/` or the workflow changes) it runs `lint.sh`,
  `check-data.sh` (plus `--payload demo-payload.json` when present) and
  `plan.sh --check` (a warning if the plugin has no `LAYOUT_PLAN.md` yet). It then
  renders the plugins the PR changed, uploads them as a **previews** artifact, and lists
  in the run summary any committed screenshots that differ. The PR checks never commit.
- **`.github/workflows/screenshots-main.yml`** keeps `main`'s screenshots current: after
  a merge it re-renders the plugins whose `src/` or `.trmnlp.yml` changed (every plugin
  when `preview.sh`/`env.sh` change, or on a manual run) and commits changed PNGs to `main`
  as `github-actions[bot]` with `[skip ci]`. Committing screenshots in your PR is still
  useful for review, but `main` ends up with the re-rendered ones either way.
- CI never publishes. Plugins reach TRMNL through its GitHub sync or a local
  `./scripts/push.sh`.
- **Known flake:** on the X render, the clamp engine sometimes measures text before the
  Inter web font loads, so a clamped line can flip between two truncations ("…la ren…"
  vs "…la renta") across runs. CI therefore never fails on screenshot differences, and
  only re-renders plugins the PR changed. If an unrelated screenshot flips, re-run
  `preview.sh` or revert that PNG.

## Typical workflows

**New plugin**

1. `mkdir -p NewPlugin/src` and write the 4 `.liquid` views (the `trmnl-layout`
   skill guides this; consult `KnowledgeBase/`).
2. Add `NewPlugin/.trmnlp.yml` with realistic mock data exercising every branch
   (always include `trmnl.plugin_settings.instance_name` or the title bar is blank).
3. `./scripts/preview.sh NewPlugin` and inspect the PNGs; iterate. Before pushing, run
   `./scripts/lint.sh`, `./scripts/check-data.sh` and `./scripts/plan.sh --check`.
4. `./scripts/login.sh` (once), then `./scripts/push.sh NewPlugin`.

**Edit an existing plugin**

1. Read its current `src/*.liquid` first.
2. Edit → `./scripts/preview.sh <Plugin>` → inspect → repeat.
3. `./scripts/push.sh <Plugin>` (its `src/settings.yml` already has the id).

## Official TRMNL agent references

The official TRMNL agent prompt and design guides are kept alongside the rest of
this repository's documentation in `KnowledgeBase/`:

| File | Use it for |
|---|---|
| `AGENT_PROMPT.md` | Core markup rules and workflow, including data-first checks, design constraints, and screenshot review |
| `TEMPLATE_GUIDE.md` | View adaptation strategy, e-ink design rules, production examples, and custom-field schema |
| `FRAMEWORK_V3_GUIDE.md` | Framework v3 palette, CSS variables, and label variants |

These are verbatim copies of TRMNL's production references; never hand-edit them.
They predate parts of Framework 3.4 and contain a few errors (for example
`data-progress`, which doesn't exist). `KnowledgeBase/FRAMEWORK.md` lists each one, and
it wins wherever they disagree. Read `AGENT_PROMPT.md`
for markup work, then consult only the relevant sections of the design guides.
The prompt includes instructions for TRMNL's in-app assistant; external agents
should ignore its chat-editor-only rules and use available local preview tools
for verification. Its design constraints and data-first principle still apply:
inspect the available data and its shape before writing templates, and verify
rendered output after changes.

For local development, this repository's `scripts/preview.sh` workflow remains
the source of truth for rendering all four plugin views. The official guide's
MCP-only operations (account access, live markup writes, recipe operations, and
remote screenshots) require a configured TRMNL MCP connection and are not
required for local plugin work.
