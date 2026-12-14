#!/usr/bin/env bash
#
# install-dev-ios.sh — LifeOS Stage 1 direct device install (Doc 06 §5.2, TASK-005).
#
# Builds the codesigned debug app and installs it on the founder's iPhone over
# USB or local Wi-Fi with xcrun devicectl — one command, no TestFlight, no review.
#
# Usage: scripts/install-dev-ios.sh [--device <UDID-or-name>] [--dry-run]
# Requires: Xcode 15+ (xcrun devicectl), Flutter, a paired iPhone
#           (Xcode ▸ Window ▸ Devices and Simulators; tick "Connect via network"
#           for Wi-Fi installs).

set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
APP="$REPO/client/apps/lifeos_app"
APP_PATH="$APP/build/ios/iphoneos/Runner.app"
DEVICE=""
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --device)
      DEVICE="${2:-}"
      [[ -n "$DEVICE" ]] || { echo "missing value for --device"; exit 1; }
      shift 2
      ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) sed -n '3,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $1"; exit 1 ;;
  esac
done

for bin in xcrun flutter; do
  command -v "$bin" >/dev/null || { echo "missing dependency: $bin"; exit 1; }
done
[[ -d "$APP/ios/Runner.xcworkspace" ]] || {
  echo "missing workspace: client/apps/lifeos_app/ios/Runner.xcworkspace"; exit 1; }

if [[ -z "$DEVICE" ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    DEVICE="<first-paired-device>"
  else
    DEVICE="$(xcrun devicectl list devices 2>/dev/null \
      | awk 'NR > 2 && /connected/ { print $3; exit }')"
    [[ -n "$DEVICE" ]] || {
      echo "no paired iPhone found — connect one, or pass --device <UDID-or-name>"; exit 1; }
  fi
fi

run() { echo "+ $*"; [[ "$DRY_RUN" -eq 1 ]] || "$@"; }
# Run inside the Flutter app (the repo root is only a pub workspace — no ios/ there).
run_in_app() { echo "+ (cd client/apps/lifeos_app && $*)"; [[ "$DRY_RUN" -eq 1 ]] || ( cd "$APP" && "$@" ); }

# ── Stage 1 build: debug, automatic signing (1 year with a paid membership) ──
if [[ "$DRY_RUN" -eq 0 ]] && ! grep -q "DEVELOPMENT_TEAM" "$APP/ios/Runner.xcodeproj/project.pbxproj"; then
  echo "no DEVELOPMENT_TEAM in the iOS project — open Runner.xcodeproj ▸ Runner target ▸"
  echo "Signing & Capabilities, pick your team once (Doc 06 §5.2), then rerun this script."
  exit 1
fi
run_in_app flutter build ios --debug
[[ "$DRY_RUN" -eq 1 || -d "$APP_PATH" ]] || {
  echo "missing build output: $APP_PATH"; exit 1; }

# ── Stage 1 install: devicectl over USB or local Wi-Fi ──
run xcrun devicectl device install app --device "$DEVICE" "$APP_PATH"

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "✔ dry run — commands verified, nothing built or installed"
else
  echo "✔ LifeOS installed on $DEVICE"
fi
