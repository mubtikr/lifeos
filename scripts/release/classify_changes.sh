#!/usr/bin/env bash
# classify_changes.sh — offline mirror of the release/backend path filters
# (T-P0-01, Doc 09 v3.9). Reads changed file paths (one per line; args or stdin)
# and prints KEY=yes|no lines consumed by tooling tests and docs:
#   CLIENT=     client/** , packages/** , root pubspec.yaml/pubspec.lock
#   BACKEND=    backend/** , docker-compose.yml , infra/** , deploy/** ,
#               .github/workflows/backend-ci.yml
#   DOCS_ONLY=  every changed path is Markdown or under docs/
#   RELEASE=    a client release must run for these changes
#   BACKEND_CI= backend CI must run for these changes
# Workflow path filters in release.yml / backend-ci.yml are kept in lockstep
# with these rules (including the `!**/*.md` / `!**/*.mdx` exclusions) and
# asserted by test_release_tooling.sh.
set -euo pipefail

if [[ $# -gt 0 ]]; then
  paths="$(printf '%s\n' "$@")"
else
  paths="$(cat)"
fi

CLIENT=no
BACKEND=no
NON_DOCS=no

while IFS= read -r path; do
  [[ -n "$path" ]] || continue
  case "$path" in
    docs/*|*.md|*.mdx) ;;
    *)
      NON_DOCS=yes
      case "$path" in
        client/*|packages/*|pubspec.yaml|pubspec.lock) CLIENT=yes ;;
        backend/*|docker-compose.yml|infra/*|deploy/*|.github/workflows/backend-ci.yml) BACKEND=yes ;;
      esac
      ;;
  esac
done <<< "$paths"

DOCS_ONLY=no
if [[ "$NON_DOCS" == "no" ]]; then
  DOCS_ONLY=yes
fi

RELEASE="$CLIENT"
BACKEND_CI="$BACKEND"
if [[ "$DOCS_ONLY" == "yes" ]]; then
  # Docs-only changes can never trigger a release or backend CI even if a doc
  # happens to live under client/ or backend/.
  RELEASE=no
  BACKEND_CI=no
fi

echo "CLIENT=$CLIENT"
echo "BACKEND=$BACKEND"
echo "DOCS_ONLY=$DOCS_ONLY"
echo "RELEASE=$RELEASE"
echo "BACKEND_CI=$BACKEND_CI"
