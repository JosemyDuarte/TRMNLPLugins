#!/usr/bin/env bash
# Run trmnlp's built-in best-practice checks on a plugin.
# Usage: ./scripts/lint.sh <PluginDir> [--format json]
#
# Checks include: nested layouts, title bar inside layout, classes that don't
# exist in the plugin's pinned framework_version, inline styles, async/onload JS,
# unknown Liquid filters, unused custom fields, and gray text without a 1-bit
# variant. Skip a rule per plugin with `ignored_lint_rules:` in .trmnlp.yml.
# Exit code: 0 when every check passes.

set -euo pipefail
source "$(dirname "$0")/lib/env.sh"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <PluginDir> [--format json]" >&2
  exit 1
fi

PLUGIN_ARG="${1%/}"; shift
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN_DIR="${REPO_ROOT}/${PLUGIN_ARG}"

[[ -d "${PLUGIN_DIR}/src" ]] || { echo "Error: '${PLUGIN_ARG}/src' not found." >&2; exit 1; }

docker run --rm --volume "${PLUGIN_DIR}:/plugin" "${TRMNLP_IMAGE}" lint "$@"
