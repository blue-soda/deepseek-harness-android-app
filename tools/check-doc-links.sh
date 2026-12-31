#!/usr/bin/env bash
# Check relative links in the maintained documentation, from any working directory.
set -eu
cd "$(dirname "$0")/.."
bad=0
for file in README.md CONTRIBUTING.md docs/*.md android-app/{,kernel/,sdk/}README.md dsh-patches/README.md; do
  while IFS= read -r link; do
    case "$link" in http*|mailto:*|'#'*) continue ;; esac
    if [ ! -e "$(dirname "$file")/${link%%#*}" ]; then
      echo "   ✗ $file → $link"
      bad=1
    fi
  done < <(grep -oE '\]\([^)]+\)' "$file" | sed -E 's/^\]\(//; s/\)$//')
done
exit "$bad"
