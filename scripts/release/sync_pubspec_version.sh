#!/usr/bin/env bash
# sync_pubspec_version.sh <X.Y.Z> <build> <pubspec.yaml>
#
# Rewrites the `version:` line of a pubspec.yaml so the release tag vX.Y.Z and
# the app's pubspec version stay in lockstep (TASK-011 acceptance criterion 6,
# Doc 09 v3.9). Build number = the CI run number; idempotent.
set -euo pipefail

VERSION="${1:-}"
BUILD="${2:-}"
PUBSPEC="${3:-}"

if [[ -z "$PUBSPEC" ]]; then
  echo "usage: sync_pubspec_version.sh <X.Y.Z> <build> <pubspec.yaml>" >&2
  exit 2
fi
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "sync_pubspec_version.sh: invalid SemVer version: '$VERSION'" >&2
  exit 2
fi
if [[ ! "$BUILD" =~ ^[0-9]+$ ]]; then
  echo "sync_pubspec_version.sh: invalid build number: '$BUILD'" >&2
  exit 2
fi
if [[ ! -f "$PUBSPEC" ]]; then
  echo "sync_pubspec_version.sh: pubspec not found: $PUBSPEC" >&2
  exit 2
fi

PUBSPEC="$PUBSPEC" VERSION="$VERSION" BUILD="$BUILD" python3 - <<'PY'
import os, re, sys

path = os.environ["PUBSPEC"]
version = os.environ["VERSION"]
build = os.environ["BUILD"]
with open(path, encoding="utf-8") as handle:
    lines = handle.read().splitlines(keepends=True)

replaced = False
pattern = re.compile(r"^version:\s*.*$")
for index, line in enumerate(lines):
    if pattern.match(line):
        newline = "\n" if line.endswith("\n") else ""
        lines[index] = f"version: {version}+{build}{newline}"
        replaced = True
        break

if not replaced:
    sys.stderr.write(f"sync_pubspec_version.sh: no 'version:' line in {path}\n")
    sys.exit(1)

tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as handle:
    handle.writelines(lines)
os.replace(tmp, path)
print(f"synchronized {path} -> version: {version}+{build}")
PY
