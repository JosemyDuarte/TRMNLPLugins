#!/usr/bin/env bash
# Publish a plugin to the TRMNL server using trmnlp.
# Usage:
#   ./scripts/push.sh <PluginDir>   Upload <PluginDir>/src/ to TRMNL
#   ./scripts/push.sh list          List your private plugins and their IDs
#
# Examples:
#   ./scripts/push.sh Reminders
#   ./scripts/push.sh list
#
# What gets uploaded: every file under <PluginDir>/src/ — the .liquid views and
# src/settings.yml. The .trmnlp.yml mock data at the plugin root is NOT uploaded.
#
# Which plugin gets updated: the `id` field inside src/settings.yml. If there is
# no settings.yml with an id, `trmnlp push` CREATES A NEW plugin on every run.
# This script refuses to do that silently — see the warning below.
#
# Prerequisites:
#   - Docker installed and running.
#   - Authenticated: run ./scripts/login.sh once, or export TRMNL_API_KEY.
#
# Adopting an existing plugin (so push updates instead of creating):
#   1. ./scripts/push.sh list                       # find the plugin's ID
#   2. Seed src/settings.yml (which carries the id + custom_fields) by pulling:
#        docker run --rm \
#          -e XDG_CONFIG_HOME=/root/.config \
#          -v "${XDG_CONFIG_HOME:-$HOME/.config}/trmnlp:/root/.config/trmnlp" \
#          -v "$PWD/<PluginDir>:/plugin" \
#          trmnl/trmnlp pull --force --id <ID>
#   3. ./scripts/push.sh <PluginDir>

set -euo pipefail
source "$(dirname "$0")/lib/env.sh"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/trmnlp"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <PluginDir>    # or: $0 list" >&2
  exit 1
fi

# Authentication: a saved config.yml or a TRMNL_API_KEY env var.
if [[ -z "${TRMNL_API_KEY:-}" && ! -f "${CONFIG_DIR}/config.yml" ]]; then
  echo "Error: not authenticated. Run ./scripts/login.sh first, or export TRMNL_API_KEY." >&2
  exit 1
fi

# Shared docker invocation: mount the credentials dir and forward TRMNL_API_KEY
# when set (config/app.rb prefers the env var over the saved key).
run_trmnlp() {
  local mount="${1:-}"; shift || true
  local plugin_mount=()
  [[ -n "${mount}" ]] && plugin_mount=(--volume "${mount}:/plugin")
  docker run --rm \
    --env XDG_CONFIG_HOME=/root/.config \
    ${TRMNL_API_KEY:+--env TRMNL_API_KEY} \
    --volume "${CONFIG_DIR}:/root/.config/trmnlp" \
    ${plugin_mount[@]+"${plugin_mount[@]}"} \
    "${TRMNLP_IMAGE}" "$@"
}

# `list` subcommand: show plugins + IDs (no plugin dir needed).
if [[ "$1" == "list" ]]; then
  run_trmnlp "" list
  exit 0
fi

PLUGIN_ARG="${1%/}"
PLUGIN_DIR="${REPO_ROOT}/${PLUGIN_ARG}"
SETTINGS="${PLUGIN_DIR}/src/settings.yml"

[[ -d "${PLUGIN_DIR}" ]]     || { echo "Error: directory '${PLUGIN_DIR}' not found." >&2; exit 1; }
[[ -d "${PLUGIN_DIR}/src" ]] || { echo "Error: '${PLUGIN_ARG}/src' not found — nothing to push." >&2; exit 1; }

# Safety net: without an id in settings.yml, `trmnlp push` creates a NEW plugin
# rather than updating an existing one. Make the operator opt in explicitly.
if [[ ! -f "${SETTINGS}" ]] || ! grep -qE '^id:[[:space:]]*[^[:space:]]' "${SETTINGS}"; then
  echo "Warning: ${PLUGIN_ARG}/src/settings.yml is missing or has no 'id'." >&2
  echo "Pushing now will CREATE A NEW plugin on TRMNL, not update an existing one." >&2
  echo "If this plugin already exists, adopt it first:  ./scripts/push.sh list   (then pull by id —" >&2
  echo "see the header of this script). Otherwise a fresh plugin will be created and its id saved" >&2
  echo "back into ${PLUGIN_ARG}/src/settings.yml." >&2
  read -r -p "Create a new plugin now? (y/N): " answer
  [[ "${answer:-}" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 1; }
fi

echo "Pushing ${PLUGIN_ARG}/src/ to TRMNL..."
# --force skips trmnlp's own overwrite prompt; the id-safety check above already
# guards the create-vs-update decision.
run_trmnlp "${PLUGIN_DIR}" push --force

echo "Done. Plugin id is recorded in ${PLUGIN_ARG}/src/settings.yml — commit it so future pushes update the same plugin."
