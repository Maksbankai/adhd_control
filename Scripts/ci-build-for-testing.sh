#!/usr/bin/env bash
# CI only: builds the app and its tests once and packs them for the other jobs: $RUNNER_TEMP/products.tar.
# The products run only on a Mac with the same processor as this one.
set -euo pipefail
set -o pipefail
FMT="cat"; command -v xcbeautify >/dev/null && FMT="xcbeautify --renderer github-actions"
xcodebuild build-for-testing \
  -project "$PROJECT" -scheme "$SCHEME" \
  -destination "generic/platform=iOS Simulator" \
  -derivedDataPath build/DerivedData \
  -testProductsPath build/Steady.xctestproducts \
  -enableCodeCoverage NO \
  ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=NO \
  COMPILER_INDEX_STORE_ENABLE=NO \
  | $FMT
# A tar, because the artifact upload drops the executable bits.
tar -cf "$RUNNER_TEMP/products.tar" -C build Steady.xctestproducts
du -sh "$RUNNER_TEMP/products.tar"
