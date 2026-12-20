#!/usr/bin/env bash
# Fails if networking / cloud APIs appear in app sources. The app must stay fully offline.
set -euo pipefail
cd "$(dirname "$0")/.."
PATTERN='URLSession|URLRequest|NWConnection|NWPathMonitor|NWListener|import Network|import WebKit|WKWebView|SFSafariViewController|import CloudKit|CKContainer|NSUbiquitousKeyValueStore|CFStream|import MultipeerConnectivity'
if grep -RInE "$PATTERN" Steady Shared SteadyWidgets --include='*.swift'; then
  echo "::error::Networking or cloud API found in Steady/. This app must not contain network code."
  exit 1
fi
if cat Steady/*.entitlements SteadyWidgets/*.entitlements 2>/dev/null | grep -qE 'icloud|ubiquity|networking'; then
  echo "::error::Cloud or network entitlement found."
  exit 1
fi
echo "OK: no networking APIs in app sources."
