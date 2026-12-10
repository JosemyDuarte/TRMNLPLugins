#!/usr/bin/env bash
# Download the official TRMNL Framework docs as Markdown for offline lookup.
# Usage:   ./scripts/fetch-framework-docs.sh [version]     (default: 3.4)
# Output:  KnowledgeBase/official/<version>/<page>.md      (git-ignored)
#
# These pages are the source of truth. KnowledgeBase/FRAMEWORK.md is a verified
# summary of them; when you need detail it doesn't cover, read the page here.
# The page list is scraped from the docs index, so new pages are picked up.

set -euo pipefail

VERSION="${1:-3.4}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${REPO_ROOT}/KnowledgeBase/official/${VERSION}"
BASE="https://trmnl.com/framework/docs/${VERSION}"

mkdir -p "${OUT_DIR}"

pages=$(curl --silent --fail --location "${BASE}" \
  | grep -oE "href=\"/framework/docs/${VERSION//./\\.}/[a-z0-9_]+\"" \
  | sed -E "s#.*/${VERSION//./\\.}/([a-z0-9_]+)\"#\1#" \
  | sort -u)

[[ -n "${pages}" ]] || { echo "Error: no pages found at ${BASE}" >&2; exit 1; }

count=0
failed=0
for page in ${pages}; do
  if curl --silent --fail --location --max-time 30 \
       --output "${OUT_DIR}/${page}.md" "${BASE}/${page}.md"; then
    count=$((count + 1))
  else
    echo "  ✗ ${page}" >&2
    rm -f "${OUT_DIR}/${page}.md"
    failed=$((failed + 1))
  fi
done

echo "Saved ${count} pages to KnowledgeBase/official/${VERSION}/ (${failed} failed)."
[[ ${failed} -eq 0 ]]
