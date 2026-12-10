# Local Preview Workflow

## Overview

Use `scripts/preview.sh` to render all 4 layout views as PNG screenshots locally without deploying to TRMNL. The script starts a `trmnl/trmnlp` Docker container, renders each view, saves the PNGs, and stops the container automatically.

## Convention: All Plugins Must Use `src/`

Every plugin must have a `src/` subfolder containing its liquid files. This is
the layout `trmnlp` expects natively, so the same folder is used by
`preview.sh`, `push.sh`, and the upstream `trmnlp serve`/`build`/`push`/`pull`
commands without any remapping:

```
{Plugin}/
├── src/
│   ├── full.liquid
│   ├── half_horizontal.liquid
│   ├── half_vertical.liquid
│   ├── quadrant.liquid
│   ├── shared.liquid  ← optional; runs before every view (uploaded as markup_shared)
│   └── settings.yml   ← plugin config (uploaded to TRMNL); holds the plugin `id`
│                        and `framework_version`, which picks the CSS/JS trmnlp renders with
└── .trmnlp.yml        ← mock data for local preview (NOT uploaded)
```

The script mounts the plugin root as `/plugin/`, so trmnlp finds both `src/`
and `.trmnlp.yml` in their native locations.

## Prerequisites

- Docker installed and running
- The pinned image (`scripts/lib/env.sh`) is pulled automatically on first use

## Usage

Run from the repo root:

```bash
./scripts/preview.sh <PluginDir>

# Examples
./scripts/preview.sh Reminders
./scripts/preview.sh EspressoRecipe
```

Output is written to `{PluginDir}/previews/`. The PNGs are committed (commit them with the
layout change that produced them), and the HTML is git-ignored. For each view
(`full`, `half_horizontal`, `half_vertical`, `quadrant`) you get:

| File | What it is |
|---|---|
| `{view}.html` | Rendered HTML |
| `{view}_og.png` | TRMNL OG: 800×480, 1-bit (`screen--1bit`, `md` size class) |
| `{view}_x.png` | TRMNL X: 1872×1404 physical pixels (1040×780 CSS px at 1.8×), 4-bit, `lg` size class |

Webhook plugins with `src/transform.*`: TRMNL runs the transform only when a webhook is
POSTed, so `preview.sh` POSTs the `.trmnlp.yml` mock (minus `trmnl:`) to trmnlp's
`/webhook` before rendering. Write the mock as the **raw webhook body**, not the transform
output. `./scripts/check-data.sh <Plugin>` checks the views against the transformed result.

### Review-only variants (`--variants`)

```bash
./scripts/preview.sh <PluginDir> --variants                 # portrait, dark and 2bit
./scripts/preview.sh <PluginDir> --variants=portrait,dark   # pick some
```

Writes extra PNGs to `{PluginDir}/previews/variants/`, which is git-ignored (these are for
review, not committed):

| Variant | Files | Screen |
|---|---|---|
| `portrait` | `{view}_og_portrait.png` (480×800), `{view}_x_portrait.png` (1404×1872) | `screen--portrait`, a sideways-mounted screen |
| `dark` | `{view}_og_dark.png`, `{view}_x_dark.png` | `screen--dark-mode`, the plugin's `dark_mode` setting. Images are not inverted. |
| `2bit` | `{view}_og_2bit.png` | TRMNL OG V2: 4 solid grays instead of 1-bit dither |

Local renders differ from the device in two ways:
- `image-dither` is applied by the TRMNL platform, not by trmnlp, so photos show undithered.
- The framework version comes from `src/settings.yml` → `framework_version`, so classes newer than
  that pin do nothing here, and they do nothing on the device either.

Read the PNGs using the `Read` tool — it renders images inline for visual inspection.

## Mock Data: `.trmnlp.yml`

`trmnlp` reads `.trmnlp.yml` from the plugin root to inject mock data into Liquid templates during preview. Without this file, templates render with empty/default values.

### Structure

```yaml
watch:
  - src
  - .trmnlp.yml

variables:
  # Top-level Liquid variables your views use
  has_data: true
  list_name: "Groceries"
  reminders:
    - title: "Buy oat milk"
      due: "2026-03-07T18:00:00Z"
      priority: 1
    - title: "A deliberately long reminder title that should clamp in narrow views"
      due: "2026-03-08T09:00:00Z"
      priority: 0
  updated_at: "2026-03-07 09:00 UTC"

  # trmnl metadata (required for title_bar rendering)
  trmnl:
    plugin_settings:
      instance_name: "My Plugin Label"
```

### Tips

- **Use the real data shape.** Take it from the API response, the plugin's `demo-payload.json`, or the webhook client. Every `{{ variable }}` in the views must exist here (this is TRMNL's data-first rule).
- **Exercise the edge cases:** include one very long string and enough items to overflow, then temporarily empty the arrays to check the empty state.
- **Use multiple items in arrays** (at least 2) to exercise loop rendering and verify overflow in smaller views.
- The `trmnl.plugin_settings.instance_name` variable populates the `title_bar` — always include it.

## How the Docker Mount Works

The script mounts the plugin root with a single `--volume` flag — trmnlp reads
`src/` and `.trmnlp.yml` from their native locations:

```bash
docker run \
  --volume "${PLUGIN_DIR}:/plugin" \  # plugin root → /plugin (src/ + .trmnlp.yml)
  trmnl/trmnlp serve
```

No symlinks or file modifications are needed at any point.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Timeout waiting for server | First run still pulling the image, or Docker is not running | Re-run; check `docker info` |
| HTTP 404 for a view | `.liquid` filename missing or wrong | Check `src/full.liquid`, `src/half_horizontal.liquid`, etc. exist |
| Blank title bar in PNG | `trmnl:` block missing from `.trmnlp.yml` | Add `trmnl.plugin_settings.instance_name` under `variables:` |
| All variables blank/default | Wrong top-level key in `.trmnlp.yml` | Ensure variables are under `variables:`, not `data:` |
| A screenshot changes with no layout change | Clamp ran before the Inter font loaded (X renders), or the plugin depends on the clock (TimeLeft) | Re-run `preview.sh`; revert unrelated PNG changes |
