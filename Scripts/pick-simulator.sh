#!/usr/bin/env bash
# Prints SIM_UDID=... and SIM_NAME=... (append to $GITHUB_ENV).
# Picks the newest iOS simulator runtime not newer than the selected Xcode's SDK,
# then a preferred iPhone model on it, else any iPhone, else creates one.
# Written for /bin/bash 3.2 (macOS): no mapfile, no associative arrays.
set -euo pipefail

SDK_VERSION="$(xcrun --sdk iphonesimulator --show-sdk-version)"
PREFERRED="iPhone 17|iPhone 16|iPhone 17 Pro|iPhone 16 Pro|iPhone 17e|iPhone 16e|iPhone Air|iPhone 15"

RUNTIME="$(xcrun simctl list runtimes available -j | jq -r --arg sdk "$SDK_VERSION" '
  def v: split(".") | map(tonumber);
  [ .runtimes[]
    | select((.platform // "iOS") == "iOS" and .isAvailable == true)
    | select(.identifier | contains("iOS"))
    | select((.version | v) <= ($sdk | v))
    # The foldable has a runtime of its own and no tab bar at the bottom.
    | select([.supportedDeviceTypes[]?.name] | (length == 0) or any(. == "iPhone 17")) ]
  | sort_by(.version | v) | last | .identifier // empty')"

if [ -z "$RUNTIME" ]; then
  echo "No runtime <= SDK $SDK_VERSION; trying the newest available iOS runtime" >&2
  RUNTIME="$(xcrun simctl list runtimes available -j | jq -r '
    def v: split(".") | map(tonumber);
    [ .runtimes[] | select(.isAvailable == true) | select(.identifier | contains("iOS")) ]
    | sort_by(.version | v) | last | .identifier // empty')"
fi

if [ -z "$RUNTIME" ]; then
  echo "::error::No available iOS simulator runtime" >&2
  xcrun simctl list runtimes >&2
  exit 1
fi

DEVICES="$(xcrun simctl list devices available -j | jq -r --arg rt "$RUNTIME" '
  .devices[$rt][]? | select(.name | startswith("iPhone")) | "\(.udid)|\(.name)"')"

UDID=""; NAME=""
OLDIFS="$IFS"; IFS='|'
for want in $PREFERRED; do
  LINE="$(printf '%s\n' "$DEVICES" | awk -F'|' -v n="$want" '$2 == n { print; exit }')"
  if [ -n "$LINE" ]; then UDID="${LINE%%|*}"; NAME="${LINE#*|}"; break; fi
done
IFS="$OLDIFS"

if [ -z "$UDID" ] && [ -n "$DEVICES" ]; then
  LINE="$(printf '%s\n' "$DEVICES" | head -n 1)"
  UDID="${LINE%%|*}"; NAME="${LINE#*|}"
fi

if [ -z "$UDID" ]; then
  DEVTYPE="$(xcrun simctl list devicetypes -j | jq -r '
    [.devicetypes[] | select(.name | startswith("iPhone"))] | last | .identifier')"
  NAME="CI iPhone"
  UDID="$(xcrun simctl create "$NAME" "$DEVTYPE" "$RUNTIME")"
fi

echo "Selected simulator: $NAME ($UDID) runtime $RUNTIME" >&2
echo "SIM_UDID=$UDID"
echo "SIM_NAME=$NAME"
