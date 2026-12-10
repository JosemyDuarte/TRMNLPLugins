#!/usr/bin/env bash
# Planning gate: scaffold or check a plugin's LAYOUT_PLAN.md.
#
# Usage:
#   ./scripts/plan.sh <PluginDir>            create <PluginDir>/LAYOUT_PLAN.md from the template,
#                                            pre-filled with framework_version and the real data shape
#   ./scripts/plan.sh <PluginDir> --check    fail if the plan is missing, a view section is missing,
#                                            or any TODO is left
#
# Fill the plan in BEFORE writing markup: blocks, space shares, main axis, what gets cut,
# and what TRMNL X adds, for each of the 4 views (TEMPLATE_GUIDE.md §15). Commit it with
# the plugin, so the design intent is reviewable and the next edit starts from it.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <PluginDir> [--check]" >&2
  exit 1
fi

PLUGIN_ARG="${1%/}"
MODE="${2:-create}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN_DIR="${REPO_ROOT}/${PLUGIN_ARG}"
PLAN="${PLUGIN_DIR}/LAYOUT_PLAN.md"
TEMPLATE="${REPO_ROOT}/.claude/skills/trmnl-layout/templates/LAYOUT_PLAN.md"

[[ -d "${PLUGIN_DIR}" ]] || { echo "Error: directory '${PLUGIN_ARG}' not found." >&2; exit 1; }

if [[ "${MODE}" == "--check" ]]; then
  [[ -f "${PLAN}" ]] || { echo "✗ ${PLUGIN_ARG}/LAYOUT_PLAN.md is missing. Run: $0 ${PLUGIN_ARG}" >&2; exit 1; }
  status=0
  for view in full half_horizontal half_vertical quadrant; do
    grep -q "^### ${view}" "${PLAN}" || { echo "✗ no '### ${view}' section" >&2; status=1; }
  done
  todos=$(grep -n 'TODO' "${PLAN}" | grep -v '^[0-9]*:Replace every TODO\|--check. fails while' || true)
  if [[ -n "${todos}" ]]; then
    echo "✗ unfilled TODOs in ${PLUGIN_ARG}/LAYOUT_PLAN.md:" >&2
    echo "${todos}" | sed 's/^/    line /' >&2
    status=1
  fi
  [[ ${status} -eq 0 ]] && echo "✓ ${PLUGIN_ARG}/LAYOUT_PLAN.md is complete. Planning gate passed."
  exit ${status}
fi

[[ -f "${PLAN}" ]] && { echo "Error: ${PLUGIN_ARG}/LAYOUT_PLAN.md already exists; edit it instead." >&2; exit 1; }

VERSION=$(sed -n 's/^framework_version:[[:space:]]*//p' "${PLUGIN_DIR}/src/settings.yml" 2>/dev/null | head -1)
SHAPE_FILE=$(mktemp)
trap 'rm -f "${SHAPE_FILE}"' EXIT
# Prefer a captured real payload over the mock when the plugin has one.
SHAPE_ARGS=(--shape)
[[ -f "${PLUGIN_DIR}/demo-payload.json" ]] && SHAPE_ARGS+=(--payload demo-payload.json)
if ! "${REPO_ROOT}/scripts/check-data.sh" "${PLUGIN_ARG}" "${SHAPE_ARGS[@]}" > "${SHAPE_FILE}"; then
  echo "(could not read the data shape; run ./scripts/check-data.sh ${PLUGIN_ARG} --shape)" > "${SHAPE_FILE}"
fi

PLUGIN="${PLUGIN_ARG}" VERSION="${VERSION:-unset (add framework_version to src/settings.yml)}" \
SHAPE_FILE="${SHAPE_FILE}" python3 -I -c '
import os, sys
text = open(sys.argv[1]).read()
text = text.replace("{{PLUGIN}}", os.environ["PLUGIN"]).replace("{{FRAMEWORK_VERSION}}", os.environ["VERSION"])
text = text.replace("{{DATA_SHAPE}}", open(os.environ["SHAPE_FILE"]).read().rstrip(), 1)
open(sys.argv[2], "w").write(text)
' "${TEMPLATE}" "${PLAN}"

echo "Created ${PLUGIN_ARG}/LAYOUT_PLAN.md. Fill in every TODO, then run: $0 ${PLUGIN_ARG} --check"
