#!/usr/bin/env bash
# TASK-105 — automated xcodebuild strict-concurrency, zero-warning gate for the
# three Focus Shield extension targets (Doc 06 Gate 1, Doc 07 §5.5).
#
# Each extension target pins SWIFT_STRICT_CONCURRENCY = complete in
# project.pbxproj; this script fails if any build fails OR if the compiler
# emits a Swift warning from the Focus Shield sources.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)"
IOS_DIR="$ROOT/client/apps/lifeos_app/ios"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

SCHEMES=(
  ShieldConfigurationExtension
  ShieldActionExtension
  DeviceActivityMonitorExtension
)

cd "$IOS_DIR"
for scheme in "${SCHEMES[@]}"; do
  LOG="$WORK/$scheme.log"
  set +e
  xcodebuild \
    -project Runner.xcodeproj \
    -scheme "$scheme" \
    -configuration Debug \
    -destination 'generic/platform=iOS Simulator' \
    build \
    CODE_SIGNING_ALLOWED=NO >"$LOG" 2>&1
  STATUS=$?
  set -e

  if [ "$STATUS" -ne 0 ]; then
    echo "xcodebuild failed for $scheme (exit $STATUS); tail of log:"
    tail -40 "$LOG"
    exit "$STATUS"
  fi

  WARNINGS=$(grep -cE "(FocusShieldExtensions/.*warning:|warning:.*FocusShieldExtensions/)" "$LOG" || true)
  if [ "$WARNINGS" -ne 0 ]; then
    echo "$scheme emitted $WARNINGS Focus Shield warning(s):"
    grep -E "(FocusShieldExtensions/.*warning:|warning:.*FocusShieldExtensions/)" "$LOG" | sort -u
    exit 1
  fi
  echo "$scheme strict-concurrency build succeeded with 0 warnings."
done

if ! grep -q "SWIFT_STRICT_CONCURRENCY = complete" Runner.xcodeproj/project.pbxproj; then
  echo "Focus Shield targets are missing SWIFT_STRICT_CONCURRENCY = complete"
  exit 1
fi

echo "Focus Shield extension strict-concurrency builds succeeded with 0 warnings."
