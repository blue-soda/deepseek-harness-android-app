#!/usr/bin/env bash
# Compare the patches with the assembled tree. Optionally pass another dshroot/lib.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
tree="${1:-$repo/android-app/staging/dshroot/lib}"
python3 "$repo/tools/overlay-recapture.py" --check --tree "$tree"
