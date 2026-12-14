#!/usr/bin/env bash
# make_dmg.sh <app_path> <out.dmg>
#
# Packages a built macOS .app into a compressed DMG with the stock hdiutil
# (TASK-011, Doc 06 §5.3-5 — no third-party create-dmg dependency).
set -euo pipefail

APP="${1:-}"
OUT="${2:-}"
if [[ -z "$APP" || -z "$OUT" ]]; then
  echo "usage: make_dmg.sh <app_path> <out.dmg>" >&2
  exit 2
fi
if [[ ! -d "$APP" ]]; then
  echo "make_dmg.sh: app bundle not found: $APP" >&2
  exit 2
fi
APP_NAME="$(basename "$APP")"

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

cp -R "$APP" "$STAGING/$APP_NAME"
ln -sfn /Applications "$STAGING/Applications"

mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
hdiutil create \
  -volname "LifeOS" \
  -srcfolder "$STAGING" \
  -ov \
  -format UDZO \
  "$OUT" >/dev/null
echo "created DMG: $OUT"
