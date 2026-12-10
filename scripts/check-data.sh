#!/usr/bin/env bash
# Data-first gate: check that every variable the views read exists in the data
# they render with. This is TRMNL's "never write markup without real data" rule,
# runnable locally.
#
# Usage:
#   ./scripts/check-data.sh <PluginDir>                    check against the preview data
#   ./scripts/check-data.sh <PluginDir> --shape            print the data shape (do this BEFORE writing markup)
#   ./scripts/check-data.sh <PluginDir> --payload FILE     check against a real payload instead of the mock
#
# "The preview data" is exactly what scripts/preview.sh renders with: trmnlp's
# source data (static_data / cached polled data / webhook data) with the
# .trmnlp.yml `variables:` deep-merged on top, run through src/transform.js if
# there is one. --payload FILE (JSON or YAML, path relative to <PluginDir>)
# replaces the source data and keeps only the mock's `trmnl:` block, so it tests
# the real payload rather than the mock. Use a captured API response or
# webhook body, e.g. demo-payload.json.
#
# Parsing uses TRMNL's own Liquid environment (from the trmnl/trmnlp image), with
# real scoping: for-loop variables resolve to their collection, and
# `assign x = a.b` aliases are followed. Computed values (filters, captures)
# are treated as template-local and not checked.
#
# Exit code: 0 when every path resolves, 1 otherwise.

set -euo pipefail
source "$(dirname "$0")/lib/env.sh"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <PluginDir> [--shape] [--payload FILE]" >&2
  exit 1
fi

PLUGIN_ARG="${1%/}"; shift
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN_DIR="${REPO_ROOT}/${PLUGIN_ARG}"

[[ -d "${PLUGIN_DIR}/src" ]] || { echo "Error: '${PLUGIN_ARG}/src' not found." >&2; exit 1; }

docker run --rm \
  --volume "${PLUGIN_DIR}:/plugin" \
  --volume "${REPO_ROOT}/scripts/lib:/tools:ro" \
  --workdir /app \
  --entrypoint bundle \
  "${TRMNLP_IMAGE}" exec ruby /tools/check_data.rb "$@"
