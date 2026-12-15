#!/usr/bin/env bash
# TASK-104 AC-1 — automated xcodebuild strict-concurrency, zero-warning gate
# for the LifeOSWidgets extension target (Doc 06 Gate 1, Doc 07 §5.5).
#
# The target pins SWIFT_STRICT_CONCURRENCY = complete in project.pbxproj; this
# script fails if the build fails OR if the compiler emits any warning.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." && pwd)"
IOS_DIR="$ROOT/client/apps/lifeos_app/ios"
DERIVED_DATA="${DERIVED_DATA:-$(mktemp -d)}"
LOG="$DERIVED_DATA/lifeos-widgets-build.log"

cd "$IOS_DIR"
set +e
xcodebuild \
  -project Runner.xcodeproj \
  -scheme LifeOSWidgets \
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

WARNINGS=$(grep -c "warning:" "$LOG" || true)
if [ "$WARNINGS" -ne 0 ]; then
  echo "strict-concurrency build emitted $WARNINGS warning(s):"
  grep "warning:" "$LOG" | sort -u
  exit 1
fi

if ! grep -q "SWIFT_STRICT_CONCURRENCY = complete" Runner.xcodeproj/project.pbxproj; then
  echo "LifeOSWidgets target is missing SWIFT_STRICT_CONCURRENCY = complete"
  exit 1
fi

echo "LifeOSWidgets strict-concurrency build succeeded with 0 warnings."
