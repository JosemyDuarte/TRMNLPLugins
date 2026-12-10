# Shared settings for the scripts in scripts/. Source it, don't run it.

# The trmnlp image every script runs. It's pinned so local runs and CI render
# as closely as possible (not always byte-identical); trmnlp updates have changed rendering before (e.g.
# when webhook transforms run). To upgrade: bump the tag, run
# ./scripts/preview.sh on every plugin, and commit the regenerated PNGs in the
# same PR. Override per run with TRMNLP_IMAGE=trmnl/trmnlp:<tag>.
TRMNLP_IMAGE="${TRMNLP_IMAGE:-trmnl/trmnlp:v0.34.0}"

# Render on linux/amd64 everywhere. GitHub's runners are amd64, and arm64 (Apple
# Silicon) renders Inter with slightly different anti-aliasing, so screenshots
# rendered on a Mac would otherwise churn whenever CI re-renders them. On Apple
# Silicon, Docker Desktop emulates amd64 (slower, same pixels).
TRMNLP_PLATFORM="${TRMNLP_PLATFORM:-linux/amd64}"
