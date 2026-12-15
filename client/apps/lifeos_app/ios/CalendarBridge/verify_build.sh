#!/usr/bin/env bash
# TASK-205B — automated xcodebuild strict-concurrency, zero-warning gate for
# the CalendarBridge sources compiled into the Runner target (Doc 06 Gate 1,
# Doc 07 §5.5).
#
# Fails if the Runner Simulator build fails OR if the compiler emits a Swift
# warning from the CalendarBridge sources.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)"
IOS_DIR="$ROOT/client/apps/lifeos_app/ios"
DERIVED_DATA="${DERIVED_DATA:-$(mktemp -d)}"
mkdir -p "$DERIVED_DATA"
LOG="$DERIVED_DATA/calendar-bridge-build.log"

cd "$IOS_DIR"
set +e
xcodebuild \
  -project Runner.xcodeproj \
  -scheme Runner \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$DERIVED_DATA/DerivedData" \
  build \
  CODE_SIGNING_ALLOWED=NO >"$LOG" 2>&1
STATUS=$?
set -e

if [ "$STATUS" -ne 0 ]; then
  echo "xcodebuild failed (exit $STATUS); tail of log:"
  tail -40 "$LOG"
  exit "$STATUS"
fi

WARNINGS=$(grep -cE "(CalendarBridge/.*warning:|warning:.*CalendarBridge/)" "$LOG" || true)
if [ "$WARNINGS" -ne 0 ]; then
  echo "CalendarBridge emitted $WARNINGS warning(s):"
  grep -E "(CalendarBridge/.*warning:|warning:.*CalendarBridge/)" "$LOG" | sort -u
  exit 1
fi

echo "CalendarBridge strict-concurrency build succeeded with 0 warnings."
