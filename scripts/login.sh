#!/usr/bin/env bash
# Authenticate with the TRMNL server so scripts/push.sh can upload plugins.
# Usage: ./scripts/login.sh
#
# Runs `trmnlp login` inside the trmnl/trmnlp Docker image (the same image
# scripts/preview.sh uses) and persists the saved API key to the host at
#   ${XDG_CONFIG_HOME:-$HOME/.config}/trmnlp/config.yml
# so it survives the throwaway container and is reused by scripts/push.sh.
#
# You will be prompted to paste an API key — grab it from:
#   https://trmnl.com/account
#
# Prerequisites: Docker installed and running.
#
# CI / non-interactive alternative: set TRMNL_API_KEY in the environment and
# skip this step entirely; scripts/push.sh forwards it to the container.

set -euo pipefail
source "$(dirname "$0")/lib/env.sh"

CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/trmnlp"
mkdir -p "${CONFIG_DIR}"

echo "Launching 'trmnlp login' (paste your API key from https://trmnl.com/account when prompted)..."

# --interactive --tty: login reads the API key from stdin.
# XDG_CONFIG_HOME is pinned so trmnlp writes config.yml to the mounted dir
# regardless of the image's HOME.
docker run --rm --interactive --tty \
  --env XDG_CONFIG_HOME=/root/.config \
  --volume "${CONFIG_DIR}:/root/.config/trmnlp" \
  "${TRMNLP_IMAGE}" login "$@"

echo "Credentials saved to ${CONFIG_DIR}/config.yml"
echo "You can now publish a plugin with: ./scripts/push.sh <PluginDir>"
