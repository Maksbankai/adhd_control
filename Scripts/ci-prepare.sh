#!/usr/bin/env bash
# CI only: selects Xcode, fetches the fonts and generates Steady.xcodeproj.
set -euo pipefail

if [ -d "/Applications/Xcode_${XCODE_VERSION}.app" ]; then
  sudo xcode-select -s "/Applications/Xcode_${XCODE_VERSION}.app/Contents/Developer"
else
  NEWEST="$(ls -d /Applications/Xcode_*.app 2>/dev/null | grep -v -i beta | sort -V | tail -n 1 || true)"
  echo "::warning::Xcode ${XCODE_VERSION} not installed; using ${NEWEST:-the image default}"
  if [ -n "$NEWEST" ]; then sudo xcode-select -s "$NEWEST/Contents/Developer"; fi
fi
xcodebuild -version

bash Scripts/fetch-fonts.sh
# The release build, not Homebrew: on Intel Macs that compiles XcodeGen from source for ten minutes.
XCODEGEN_VERSION=2.49.1
XCODEGEN_SHA=85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b
TOOLS="$(mktemp -d)"
curl -fsSL --retry 4 -o "$TOOLS/xcodegen.zip" \
  "https://github.com/yonaskolb/XcodeGen/releases/download/$XCODEGEN_VERSION/xcodegen.zip"
echo "$XCODEGEN_SHA  $TOOLS/xcodegen.zip" | shasum -a 256 -c -
unzip -q "$TOOLS/xcodegen.zip" -d "$TOOLS"
"$TOOLS/xcodegen/bin/xcodegen" generate --spec project.yml
