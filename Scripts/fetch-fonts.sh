#!/usr/bin/env bash
# Downloads the app fonts from Fontshare into Steady/Resources/Fonts (git-ignored).
# Chillax is under the ITF Free Font License: apps may embed it, but the files may not be
# redistributed from a public repository, so CI fetches them at build time.
# Nunito (SIL OFL) is fetched the same way to keep one path.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="Steady/Resources/Fonts"
mkdir -p "$dest"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fetch() { # slug, then the OTF names to keep
  local slug="$1"; shift
  for attempt in 1 2 3 4; do
    if curl -fsSL --retry 2 -o "$tmp/$slug.zip" "https://api.fontshare.com/v2/fonts/download/$slug"; then break; fi
    echo "Fontshare download of $slug failed (attempt $attempt), retrying..." >&2; sleep $((attempt * 5))
  done
  unzip -q -o "$tmp/$slug.zip" -d "$tmp/$slug"
  for name in "$@"; do
    local file; file="$(find "$tmp/$slug" -path '*/OTF/*' -name "$name.otf" | head -1)"
    if [ -z "$file" ]; then echo "error: $name.otf missing from the $slug download" >&2; exit 1; fi
    cp "$file" "$dest/$name.otf"
  done
}

fetch chillax Chillax-Medium Chillax-Semibold
fetch nunito Nunito-Regular Nunito-Medium Nunito-SemiBold Nunito-Bold
ls -l "$dest"
