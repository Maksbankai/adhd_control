#!/usr/bin/env bash
# CI only: selects the Xcode named in XCODE_VERSION, or the newest one installed.
set -euo pipefail

if [ -d "/Applications/Xcode_${XCODE_VERSION}.app" ]; then
  sudo xcode-select -s "/Applications/Xcode_${XCODE_VERSION}.app/Contents/Developer"
else
  NEWEST="$(ls -d /Applications/Xcode_*.app 2>/dev/null | grep -v -i beta | sort -V | tail -n 1 || true)"
  echo "::warning::Xcode ${XCODE_VERSION} not installed; using ${NEWEST:-the image default}"
  if [ -n "$NEWEST" ]; then sudo xcode-select -s "$NEWEST/Contents/Developer"; fi
fi
xcodebuild -version
