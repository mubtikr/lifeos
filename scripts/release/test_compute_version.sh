#!/usr/bin/env bash
# test_compute_version.sh — unit tests for the phase-based SemVer release tooling
# (TASK-011, Doc 09 v3.9). Runs offline against fixture PR lists and temp repos.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPUTE="$HERE/compute_version.sh"
SYNC="$HERE/sync_pubspec_version.sh"
CHANGELOG="$HERE/generate_changelog.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

failures=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; failures=$((failures + 1)); }

# assert_field <label> <output> <KEY> <expected>
assert_field() {
  local label="$1" out="$2" key="$3" expected="$4" actual
  actual="$(printf '%s\n' "$out" | awk -F= -v k="$key" '$1==k{sub(/^[^=]*=/,"");print;exit}')"
  if [[ "$actual" == "$expected" ]]; then
    pass "$label ($key=$expected)"
  else
    fail "$label — expected $key='$expected', got '$actual'"
    printf '%s\n' "$out" | sed 's/^/       /'
  fi
}

prs() { printf '%s' "$1" > "$TMP/prs.json"; echo "$TMP/prs.json"; }

run_compute() { bash "$COMPUTE" --repo "$TMP" "$@"; }

# ── 1. no bumping changes since the last tag → skip ─────────────────────────
echo "case 1: unrecognised titles → no release"
p="$(prs '[{"number":1,"title":"docs: tidy README","labels":[],"mergedAt":"2026-12-14T10:00:00Z"},{"number":2,"title":"chore: bump deps","labels":[],"mergedAt":"2026-12-14T11:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v0.4.2)"
assert_field "case 1" "$out" RELEASE no
assert_field "case 1" "$out" BUMP none

# ── 2. fix: → patch ─────────────────────────────────────────────────────────
echo "case 2: fix: → patch"
p="$(prs '[{"number":3,"title":"fix: settle transaction rounding","labels":[],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 2" "$out" RELEASE yes
assert_field "case 2" "$out" BUMP patch
assert_field "case 2" "$out" VERSION 1.1.2
assert_field "case 2" "$out" TAG v1.1.2

# ── 3. feat: → minor ────────────────────────────────────────────────────────
echo "case 3: feat: → minor"
p="$(prs '[{"number":4,"title":"feat(health): add readiness ring","labels":[],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 3" "$out" BUMP minor
assert_field "case 3" "$out" VERSION 1.2.0

# ── 4. feat + fix mixed → minor wins ────────────────────────────────────────
echo "case 4: feat + fix → minor"
p="$(prs '[{"number":5,"title":"fix: crash on empty day","labels":[],"mergedAt":"2026-12-14T10:00:00Z"},{"number":6,"title":"feat: weekly review","labels":[],"mergedAt":"2026-12-14T11:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 4" "$out" BUMP minor
assert_field "case 4" "$out" VERSION 1.2.0

# ── 5. breaking change → major ──────────────────────────────────────────────
echo "case 5: BREAKING CHANGE / ! → major"
p="$(prs '[{"number":7,"title":"feat!: drop legacy cache schema","labels":[],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.4.2)"
assert_field "case 5" "$out" BUMP major
assert_field "case 5" "$out" VERSION 2.0.0

# ── 6. phase-complete label, Phase 0 → 1.0.0 ────────────────────────────────
echo "case 6: phase-complete Phase 0 → 1.0.0"
p="$(prs '[{"number":8,"title":"chore: complete Phase 0 foundation","labels":[{"name":"phase-complete"}],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v0.7.3)"
assert_field "case 6" "$out" RELEASE yes
assert_field "case 6" "$out" BUMP major
assert_field "case 6" "$out" VERSION 1.0.0
assert_field "case 6" "$out" TAG v1.0.0

# ── 7. phase-complete label, Phase 1 → 2.0.0 ────────────────────────────────
echo "case 7: phase-complete Phase 1 → 2.0.0"
p="$(prs '[{"number":9,"title":"feat: finish Phase 1 MVP [phase-complete]","labels":["phase-complete"],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.3.0)"
assert_field "case 7" "$out" VERSION 2.0.0
assert_field "case 7" "$out" BUMP major

# ── 8. phase-complete without a Phase number → hard error ───────────────────
echo "case 8: phase-complete without Phase N is rejected"
p="$(prs '[{"number":10,"title":"chore: phase finished","labels":["phase-complete"],"mergedAt":"2026-12-14T10:00:00Z"}]')"
if run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.0.0 >/dev/null 2>&1; then
  fail "case 8 — expected non-zero exit for unparseable phase-complete marker"
else
  pass "case 8 (rejected unparseable phase-complete marker)"
fi

# ── 9. monotonic guard: computed ≤ last tag → skip ──────────────────────────
echo "case 9: phase-complete already released → skip"
p="$(prs '[{"number":11,"title":"chore: complete Phase 0","labels":["phase-complete"],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.0.0)"
assert_field "case 9" "$out" RELEASE no
assert_field "case 9" "$out" VERSION ""

# ── 10. PRs merged before the last tag are ignored ──────────────────────────
echo "case 10: pre-tag PRs ignored"
p="$(prs '[{"number":12,"title":"feat: old work","labels":[],"mergedAt":"2026-12-01T10:00:00Z"},{"number":13,"title":"fix: small fix","labels":[],"mergedAt":"2026-12-14T12:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 10" "$out" BUMP patch
assert_field "case 10" "$out" VERSION 1.1.2

# ── 9b. phase carried by the queue's machine-readable label (no Phase in title) ─
echo "case 9b: phase-N-complete label works without Phase N in the PR title"
p="$(prs '[{"number":17,"title":"[TASK-101] — 3-Stage Onboarding Excavation","labels":[{"name":"phase-complete"},{"name":"phase-0-complete"}],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v0.4.0)"
assert_field "case 9b" "$out" RELEASE yes
assert_field "case 9b" "$out" BUMP major
assert_field "case 9b" "$out" VERSION 1.0.0
p="$(prs '[{"number":18,"title":"[TASK-108] — last Phase 1 task","labels":["phase-1-complete"],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.3.0)"
assert_field "case 9b2" "$out" VERSION 2.0.0

# ── 10b. phase-complete applied after merge (PR predates last tag) → major ──
echo "case 10b: phase-complete label applied after merge still major-bumps"
p="$(prs '[{"number":15,"title":"feat: final phase 0 task [phase-complete]","labels":[{"name":"phase-complete"}],"mergedAt":"2026-12-13T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v0.3.0)"
assert_field "case 10b" "$out" RELEASE yes
assert_field "case 10b" "$out" BUMP major
assert_field "case 10b" "$out" VERSION 1.0.0

# ── 10c. an already-stamped phase-complete PR never suppresses later bumps ──
echo "case 10c: old phase-complete label does not suppress a later fix release"
p="$(prs '[{"number":15,"title":"chore: complete Phase 0 [phase-complete]","labels":["phase-complete"],"mergedAt":"2026-12-01T10:00:00Z"},{"number":16,"title":"fix: settle rounding after 1.0","labels":[],"mergedAt":"2026-12-14T12:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.2.3)"
assert_field "case 10c" "$out" RELEASE yes
assert_field "case 10c" "$out" BUMP patch
assert_field "case 10c" "$out" VERSION 1.2.4

# ── 11. pre-1.0 baseline: no tags yet, feat → 0.1.0 ─────────────────────────
echo "case 11: no tags, feat → 0.1.0"
p="$(prs '[{"number":14,"title":"feat: first automated release","labels":[],"mergedAt":"2026-12-14T12:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "" --last-tag none)"
assert_field "case 11" "$out" VERSION 0.1.0
assert_field "case 11" "$out" LAST_TAG none

# ── 12. git-history fallback (no --prs): commit subjects ────────────────────
echo "case 12: git log fallback reads conventional commit subjects"
git -C "$TMP" init -q -b main
git -C "$TMP" -c user.email=t@t -c user.name=t commit -q --allow-empty -m "chore: initial"
git -C "$TMP" -c user.email=t@t -c user.name=t commit -q --allow-empty -m "fix: handle offline queue"
out="$(bash "$COMPUTE" --repo "$TMP" --last-tag none)"
assert_field "case 12" "$out" VERSION 0.0.1
assert_field "case 12" "$out" BUMP patch
git -C "$TMP" -c user.email=t@t -c user.name=t commit -q --allow-empty -m "feat: release pipeline"
out="$(bash "$COMPUTE" --repo "$TMP" --last-tag none)"
assert_field "case 12b" "$out" VERSION 0.1.0

# ── 13. sync_pubspec_version.sh ─────────────────────────────────────────────
echo "case 13: pubspec version sync"
cp client/apps/lifeos_app/pubspec.yaml "$TMP/pubspec.yaml"
bash "$SYNC" 0.1.0 42 "$TMP/pubspec.yaml"
grep -q '^version: 0\.1\.0+42$' "$TMP/pubspec.yaml" && pass "case 13 (version line rewritten)" || fail "case 13 — version line not rewritten"
# idempotent: re-running yields the same line
bash "$SYNC" 0.1.0 42 "$TMP/pubspec.yaml"
[[ "$(grep -c '^version: ' "$TMP/pubspec.yaml")" == "1" ]] && pass "case 13b (single version line)" || fail "case 13b — duplicate version lines"
if bash "$SYNC" "not-a-version" 1 "$TMP/pubspec.yaml" >/dev/null 2>&1; then
  fail "case 13c — invalid version accepted"
else
  pass "case 13c (invalid version rejected)"
fi

# ── 14. generate_changelog.sh groups PR titles ──────────────────────────────
echo "case 14: changelog grouping"
p="$(prs '[{"number":1,"title":"fix: a bug","labels":[],"mergedAt":"2026-12-14T10:00:00Z"},{"number":2,"title":"feat: a feature","labels":[],"mergedAt":"2026-12-14T11:00:00Z"},{"number":3,"title":"chore: housekeeping","labels":[],"mergedAt":"2026-12-14T12:00:00Z"}]')"
cl="$(bash "$CHANGELOG" --prs "$p" --since "2026-12-14T09:00:00Z" --tag v1.2.0)"
printf '%s\n' "$cl" | grep -q '### Features' && printf '%s\n' "$cl" | grep -q 'a feature (#2)' && pass "case 14 (features listed)" || fail "case 14 — features missing"
printf '%s\n' "$cl" | grep -q '### Fixes' && printf '%s\n' "$cl" | grep -q 'a bug (#1)' && pass "case 14b (fixes listed)" || fail "case 14b — fixes missing"
printf '%s\n' "$cl" | grep -q 'housekeeping (#3)' && pass "case 14c (other listed)" || fail "case 14c — other missing"


# ── 11. queue-title classifier: [TASK-XXX] PRs bump like conventional PRs ───
echo "case 11a: bare [TASK-XXX] — Title -> minor"
p="$(prs '[{"number":20,"title":"[TASK-104] — iOS Lock Screen Widgets","labels":[],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 11a" "$out" RELEASE yes
assert_field "case 11a" "$out" BUMP minor
assert_field "case 11a" "$out" VERSION 1.2.0

echo "case 11b: [TASK-XXX] — Fix … -> patch"
p="$(prs '[{"number":21,"title":"[TASK-007] — Fix Sign-up flow: mode-aware auth errors","labels":[],"mergedAt":"2026-12-14T10:00:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 11b" "$out" RELEASE yes
assert_field "case 11b" "$out" BUMP patch
assert_field "case 11b" "$out" VERSION 1.1.2

echo "case 11c: chore/docs titles still produce no release"
p="$(prs '[{"number":22,"title":"chore: unblock CI gates","labels":[],"mergedAt":"2026-12-14T10:00:00Z"},{"number":23,"title":"docs: record merge-gating policy","labels":[],"mergedAt":"2026-12-14T10:05:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 11c" "$out" RELEASE no
assert_field "case 11c" "$out" VERSION ""

echo "case 11d: mixed queue batch -> highest rank wins"
p="$(prs '[{"number":24,"title":"chore: readme tweak","labels":[],"mergedAt":"2026-12-14T10:00:00Z"},{"number":25,"title":"[TASK-110] — Knowledge acquisition engine","labels":[],"mergedAt":"2026-12-14T10:05:00Z"},{"number":26,"title":"[TASK-011] — Fix release classifier","labels":[],"mergedAt":"2026-12-14T10:10:00Z"}]')"
out="$(run_compute --prs "$p" --since "2026-12-14T09:00:00Z" --last-tag v1.1.1)"
assert_field "case 11d" "$out" RELEASE yes
assert_field "case 11d" "$out" BUMP minor
assert_field "case 11d" "$out" VERSION 1.2.0

if [[ "$failures" -gt 0 ]]; then
  echo "FAILED: $failures test(s)"
  exit 1
fi
echo "All compute_version/sync/changelog tests passed."
