#!/usr/bin/env bash
# Render all 4 TRMNL layout views using trmnlp.
# Usage: ./scripts/preview.sh <PluginDir> [--variants[=portrait,dark,2bit]]
# Example: ./scripts/preview.sh Reminders
#          ./scripts/preview.sh Reminders --variants          # all extra variants
#          ./scripts/preview.sh Reminders --variants=portrait
#
# Prerequisites: Docker installed and running (the pinned trmnlp image is pulled on first use).
# Each run picks a free port, so several previews (or CI jobs) can run in parallel;
# set TRMNLP_PORT to force one.
# Output per view: {PluginDir}/previews/{view}.html      (clean, readable)
#                  {PluginDir}/previews/{view}_og.png    (OG, 800x480, 1-bit, md size class)
#                  {PluginDir}/previews/{view}_x.png     (TRMNL X, 1872x1404 physical, 4-bit, lg size class)
# The PNGs are committed alongside layout changes; the HTML is git-ignored.
#
# --variants also renders review-only PNGs into {PluginDir}/previews/variants/
# (git-ignored, never committed):
#   portrait  {view}_og_portrait.png (480x800)  {view}_x_portrait.png (1404x1872)
#   dark      {view}_og_dark.png  {view}_x_dark.png  (screen--dark-mode, as the
#             plugin's dark_mode setting renders on the device)
#   2bit      {view}_og_2bit.png  (TRMNL OG V2, 4 grays instead of 1-bit dither)

set -euo pipefail
source "$(dirname "$0")/lib/env.sh"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <PluginDir> [--variants[=portrait,dark,2bit]]" >&2
  echo "Example: $0 Reminders" >&2
  exit 1
fi

PLUGIN_ARG="${1%/}"
EXTRA_VARIANTS=""
for arg in "${@:2}"; do
  case "${arg}" in
    --variants) EXTRA_VARIANTS="portrait,dark,2bit" ;;
    --variants=*) EXTRA_VARIANTS="${arg#--variants=}" ;;
    *) echo "Error: unknown option '${arg}'." >&2; exit 1 ;;
  esac
done
for v in ${EXTRA_VARIANTS//,/ }; do
  [[ "${v}" =~ ^(portrait|dark|2bit)$ ]] || { echo "Error: unknown variant '${v}' (use portrait, dark, 2bit)." >&2; exit 1; }
done
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN_DIR="${REPO_ROOT}/${PLUGIN_ARG}"

[[ -d "${PLUGIN_DIR}" ]] || { echo "Error: directory '${PLUGIN_DIR}' not found." >&2; exit 1; }
[[ -d "${PLUGIN_DIR}/src" ]] || { echo "Error: '${PLUGIN_DIR}/src' not found. All plugins must have a src/ subfolder." >&2; exit 1; }

CONTAINER_NAME="trmnlp-preview-${PLUGIN_ARG}-$$"
PORT="${TRMNLP_PORT:-$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')}"
PREVIEWS_DIR="${PLUGIN_DIR}/previews"
VIEWS=(full half_horizontal half_vertical quadrant)

OG_CLASSES="screen%20screen--1bit%20screen--ogv2%20screen--md%20screen--1x"
X_CLASSES="screen%20screen--4bit%20screen--v2%20screen--lg%20screen--1x"
PNG_VARIANT_NAMES=(og x)
PNG_VARIANT_QUERIES=(
  "screen_classes=${OG_CLASSES}&width=800&height=480&color_depth=1"
  "screen_classes=${X_CLASSES}&width=1872&height=1404&color_depth=4"
)
# Review-only variants (--variants), written to previews/variants/.
EXTRA_NAMES=()
EXTRA_QUERIES=()
for v in ${EXTRA_VARIANTS//,/ }; do
  case "${v}" in
    portrait)
      EXTRA_NAMES+=(og_portrait x_portrait)
      EXTRA_QUERIES+=("screen_classes=${OG_CLASSES}%20screen--portrait&width=480&height=800&color_depth=1"
                      "screen_classes=${X_CLASSES}%20screen--portrait&width=1404&height=1872&color_depth=4") ;;
    dark)
      EXTRA_NAMES+=(og_dark x_dark)
      EXTRA_QUERIES+=("screen_classes=${OG_CLASSES}%20screen--dark-mode&width=800&height=480&color_depth=1"
                      "screen_classes=${X_CLASSES}%20screen--dark-mode&width=1872&height=1404&color_depth=4") ;;
    2bit)
      EXTRA_NAMES+=(og_2bit)
      EXTRA_QUERIES+=("screen_classes=screen%20screen--2bit%20screen--ogv2%20screen--md%20screen--1x&width=800&height=480&color_depth=2") ;;
  esac
done

cleanup() {
  local exit_code=$?
  docker rm -f "${CONTAINER_NAME}" >/dev/null 2>&1 || true
  exit "${exit_code}"
}
trap cleanup EXIT INT TERM

docker run \
  --detach \
  --name "${CONTAINER_NAME}" \
  --publish "127.0.0.1:${PORT}:4567" \
  --platform "${TRMNLP_PLATFORM}" \
  --volume "${PLUGIN_DIR}:/plugin" \
  "${TRMNLP_IMAGE}" serve >/dev/null

ELAPSED=0
until curl --silent --fail "http://localhost:${PORT}/render/full.html" -o /dev/null 2>&1; do
  if [[ ${ELAPSED} -ge 30 ]]; then
    echo "Error: server did not become ready within 30s." >&2
    docker logs "${CONTAINER_NAME}" >&2
    exit 1
  fi
  sleep 1
  ELAPSED=$((ELAPSED + 1))
done

# Webhook plugins with a transform: TRMNL (and trmnlp) only run the transform
# when a webhook is POSTed, so the .trmnlp.yml mock would otherwise render
# untransformed. Post the mock (minus the trmnl: block) as the webhook body.
STRATEGY=$(sed -n 's/^strategy:[[:space:]]*//p' "${PLUGIN_DIR}/src/settings.yml" 2>/dev/null | head -1)
if [[ "${STRATEGY}" == "webhook" ]] && compgen -G "${PLUGIN_DIR}/src/transform.*" >/dev/null; then
  WEBHOOK_CODE=$(docker exec "${CONTAINER_NAME}" ruby -ryaml -rjson -e '
    vars = (YAML.load_file("/plugin/.trmnlp.yml") || {})["variables"] || {}
    puts JSON.generate("merge_variables" => vars.reject { |k, _| k == "trmnl" })' \
    | curl --silent --output /dev/null --write-out "%{http_code}" \
        --header "Content-Type: application/json" --data-binary @- \
        "http://localhost:${PORT}/webhook")
  [[ "${WEBHOOK_CODE}" == "200" ]] || echo "Warning: posting the mock to /webhook returned HTTP ${WEBHOOK_CODE}" >&2
fi

download_file() {
  local url="$1" dest="$2" label="$3"
  local tmp
  tmp=$(mktemp)
  local code
  code=$(curl --silent --write-out "%{http_code}" --output "${tmp}" "${url}")
  if [[ "${code}" == "200" ]]; then
    mv "${tmp}" "${dest}"
    echo "  ✓  ${label}"
  else
    echo "  ✗  ${label}  (HTTP ${code})" >&2
    cat "${tmp}" >&2
    rm -f "${tmp}"
    FAILED=$((FAILED + 1))
  fi
}

mkdir -p "${PREVIEWS_DIR}"
FAILED=0

for VIEW in "${VIEWS[@]}"; do
  download_file \
    "http://localhost:${PORT}/render/${VIEW}.html" \
    "${PREVIEWS_DIR}/${VIEW}.html" \
    "${VIEW}.html"
done

for VIEW in "${VIEWS[@]}"; do
  for i in "${!PNG_VARIANT_NAMES[@]}"; do
    VARIANT="${PNG_VARIANT_NAMES[$i]}"
    QUERY="${PNG_VARIANT_QUERIES[$i]}"
    download_file \
      "http://localhost:${PORT}/render/${VIEW}.png?${QUERY}" \
      "${PREVIEWS_DIR}/${VIEW}_${VARIANT}.png" \
      "${VIEW}_${VARIANT}.png"
  done
done

if [[ ${#EXTRA_NAMES[@]} -gt 0 ]]; then
  VARIANTS_DIR="${PREVIEWS_DIR}/variants"
  mkdir -p "${VARIANTS_DIR}"
  for VIEW in "${VIEWS[@]}"; do
    for i in "${!EXTRA_NAMES[@]}"; do
      download_file \
        "http://localhost:${PORT}/render/${VIEW}.png?${EXTRA_QUERIES[$i]}" \
        "${VARIANTS_DIR}/${VIEW}_${EXTRA_NAMES[$i]}.png" \
        "variants/${VIEW}_${EXTRA_NAMES[$i]}.png"
    done
  done
fi

if [[ ${FAILED} -gt 0 ]]; then
  docker logs "${CONTAINER_NAME}" >&2
  echo "Warning: ${FAILED} view(s) failed to render." >&2
  exit 1
fi

echo "All previews saved to ${PLUGIN_ARG}/previews/"
