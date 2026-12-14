#!/usr/bin/env bash
# generate_changelog.sh — markdown release notes from the merged PRs since the
# last release (TASK-011, Doc 09 v3.9).
#
# Usage:
#   generate_changelog.sh --prs FILE [--since ISO8601] [--tag vX.Y.Z]
#                         [--last-tag vA.B.C] [--ios-status TEXT]
set -euo pipefail

PRS=""
SINCE=""
TAG=""
LAST_TAG=""
IOS_STATUS=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prs) PRS="$2"; shift 2 ;;
    --since) SINCE="$2"; shift 2 ;;
    --tag) TAG="$2"; shift 2 ;;
    --last-tag) LAST_TAG="$2"; shift 2 ;;
    --ios-status) IOS_STATUS="$2"; shift 2 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "generate_changelog.sh: unknown argument: $1" >&2; exit 2 ;;
  esac
done

PRS="$PRS" SINCE="$SINCE" TAG="$TAG" LAST_TAG="$LAST_TAG" IOS_STATUS="$IOS_STATUS" python3 - <<'PY'
import json, os, re, sys
from datetime import datetime, timezone

def parse_iso(value):
    if not value:
        return None
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
        if parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=timezone.utc)
        return parsed
    except ValueError:
        return None

since = parse_iso(os.environ.get("SINCE", ""))
prs = []
if os.environ.get("PRS"):
    with open(os.environ["PRS"], encoding="utf-8") as handle:
        data = json.load(handle)
    prs = data.get("prs", []) if isinstance(data, dict) else data

features, fixes, other = [], [], []
for pr in prs:
    merged_at = parse_iso(pr.get("mergedAt", ""))
    if since is not None and merged_at is not None and merged_at <= since:
        continue
    title = (pr.get("title") or "").strip()
    number = pr.get("number", "?")
    m = re.match(r"^([A-Za-z]+)(\([^)]*\))?(!)?:\s*(.*)$", title)
    if m and m.group(1).lower() == "feat":
        features.append(f"- {m.group(4).strip()} (#{number})")
    elif m and m.group(1).lower() == "fix":
        fixes.append(f"- {m.group(4).strip()} (#{number})")
    else:
        other.append(f"- {title} (#{number})")

tag = os.environ.get("TAG", "")
last_tag = os.environ.get("LAST_TAG", "")
print("## What's changed")
if features:
    print("\n### Features\n")
    print("\n".join(features))
if fixes:
    print("\n### Fixes\n")
    print("\n".join(fixes))
if other:
    print("\n### Other\n")
    print("\n".join(other))
if not (features or fixes or other):
    print("\n- No merged pull requests recorded for this release.")
if tag:
    print("\n## Release details\n")
    print(f"- App version / tag: `{tag}`")
    if last_tag and last_tag != "none":
        print(f"- Previous release: `{last_tag}`")
    print("- Artifacts: Android APK + AAB, macOS DMG (code-signed + notarized), Windows x64 zip")
ios_status = os.environ.get("IOS_STATUS", "")
if ios_status:
    print(f"- iOS: {ios_status}")
print("- Versioning policy: Docs 09 Addendum v3.9 (phase-based SemVer)")
PY
