#!/usr/bin/env bash
# test_release_tooling.sh — structural and behavioural assertions for TASK-011
# (Doc 09 v3.9): release workflow, phase-complete labeling, DMG packaging,
# README, Doc 09 v3.9 policy and Android release signing. Runs offline.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
WORKFLOW="$ROOT/.github/workflows/release.yml"
README="$ROOT/README.md"
DOC09="$ROOT/docs/09 — Execution Guards — UI Skill Routing, Device Testing & App Icon Pipeline.md"
FASTFILE="$ROOT/fastlane/Fastfile"
GRADLE="$ROOT/client/apps/lifeos_app/android/app/build.gradle.kts"
QUEUE="$ROOT/scripts/clickup-task-queue.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

failures=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; failures=$((failures + 1)); }
check_contains() { # <label> <file> <pattern>
  if [[ -f "$2" ]] && grep -qE -- "$3" "$2"; then pass "$1"; else fail "$1 (missing /$3/ in $(basename "$2"))"; fi
}
check_absent() { # <label> <file> <pattern>
  if [[ -f "$2" ]] && grep -qE -- "$3" "$2"; then fail "$1 (unexpected /$3/ in $(basename "$2"))"; else pass "$1"; fi
}

# ── 1. phase_complete.sh ────────────────────────────────────────────────────
echo "phase_complete.sh"
cat > "$TMP/task-open.json" <<'JSON'
{"id":"t1","name":"[TASK-101] X","tags":[{"name":"phase-1"}],"status":{"status":"ready for founder uat"}}
JSON
cat > "$TMP/task-no-phase.json" <<'JSON'
{"id":"t2","name":"[TASK-000] ops","tags":[],"status":{"status":"ready for founder uat"}}
JSON
cat > "$TMP/list-other-open.json" <<'JSON'
{"tasks":[
  {"id":"t1","tags":[{"name":"phase-1"}],"status":{"status":"ready for founder uat"}},
  {"id":"t9","tags":[{"name":"phase-1"}],"status":{"status":"in progress (agent)"}},
  {"id":"t10","tags":[{"name":"phase-2"}],"status":{"status":"backlog"}}
]}
JSON
cat > "$TMP/list-last-one.json" <<'JSON'
{"tasks":[
  {"id":"t1","tags":[{"name":"phase-1"}],"status":{"status":"spec ready"}},
  {"id":"t8","tags":[{"name":"phase-1"}],"status":{"status":"ready for founder uat"}},
  {"id":"t7","tags":[{"name":"phase-1"}],"status":{"status":"done"}},
  {"id":"t10","tags":[{"name":"phase-2"}],"status":{"status":"backlog"}}
]}
JSON
out="$(bash "$HERE/phase_complete.sh" --task "$TMP/task-open.json" --list "$TMP/list-other-open.json")"
[[ "$out" == noop:* ]] && pass "other phase-1 task still open → noop" || fail "expected noop, got: $out"
out="$(bash "$HERE/phase_complete.sh" --task "$TMP/task-no-phase.json" --list "$TMP/list-last-one.json")"
[[ "$out" == noop:* ]] && pass "task without phase tag → noop" || fail "expected noop, got: $out"
out="$(bash "$HERE/phase_complete.sh" --task "$TMP/task-open.json" --list "$TMP/list-last-one.json")"
[[ "$out" == "label-phase-complete phase-1" ]] && pass "last open phase-1 task → label-phase-complete phase-1" || fail "expected label-phase-complete, got: $out"

mkdir -p "$TMP/bin"
cat > "$TMP/bin/gh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$TMP/gh-calls.log"
exit 0
EOF
chmod +x "$TMP/bin/gh"
PATH="$TMP/bin:$PATH" bash "$HERE/phase_complete.sh" \
  --task "$TMP/task-open.json" --list "$TMP/list-last-one.json" \
  --apply --pr 42 --repo "$TMP" >/dev/null
grep -q "label create phase-complete" "$TMP/gh-calls.log" && pass "apply creates phase-complete label" || fail "apply did not create label"
grep -q "label create phase-1-complete" "$TMP/gh-calls.log" && pass "apply creates machine-readable phase-1-complete label" || fail "apply did not create phase-N-complete label"
grep -q "pr edit 42 --add-label phase-complete,phase-1-complete" "$TMP/gh-calls.log" && pass "apply labels merged PR with both phase labels" || fail "apply did not label PR with both phase labels"

if grep -q "phase_complete.sh" "$QUEUE"; then pass "queue calls phase_complete.sh"; else fail "queue does not call phase_complete.sh"; fi

# ── 2. make_dmg.sh (macOS only) ─────────────────────────────────────────────
echo "make_dmg.sh"
if [[ "$(uname)" == "Darwin" ]]; then
  mkdir -p "$TMP/LifeOS.app/Contents/MacOS"
  echo "binary" > "$TMP/LifeOS.app/Contents/MacOS/LifeOS"
  if bash "$HERE/make_dmg.sh" "$TMP/LifeOS.app" "$TMP/out/LifeOS.dmg" >/dev/null 2>&1 && [[ -s "$TMP/out/LifeOS.dmg" ]]; then
    pass "make_dmg.sh builds a non-empty DMG with hdiutil"
  else
    fail "make_dmg.sh did not produce a DMG"
  fi
else
  pass "make_dmg.sh skipped on non-Darwin runner"
fi

# ── 3. release.yml structure ────────────────────────────────────────────────
echo "release.yml"
[[ -f "$WORKFLOW" ]] && pass "release workflow exists" || fail "missing .github/workflows/release.yml"
check_contains "triggers on push to main" "$WORKFLOW" 'branches: \[main\]'
check_contains "skips [skip release] commits" "$WORKFLOW" "\[skip release\]"
check_contains "pins Flutter 3.50.1" "$WORKFLOW" 'FLUTTER_VERSION: 3\.50\.1'
for job in version tag android macos windows ios publish; do
  check_contains "job '$job' defined" "$WORKFLOW" "^  ${job}:"
done
check_contains "version job computes SemVer from PRs" "$WORKFLOW" 'compute_version\.sh'
check_contains "version job falls back to direct-to-main commit history" "$WORKFLOW" 'direct-to-main'
version_job="$(awk '/^  version:/{f=1} f && /^  tag:/{exit} f' "$WORKFLOW")"
if printf '%s\n' "$version_job" | grep -q 'skip_release'; then
  fail "version job must still run for workflow_dispatch skip_release dry-run"
else
  pass "workflow_dispatch skip_release dry-run still computes the version"
fi
tag_job="$(awk '/^  tag:/{f=1} f && /^  android:/{exit} f' "$WORKFLOW")"
if printf '%s\n' "$tag_job" | grep -q 'skip_release != true'; then
  pass "tag job is skipped by workflow_dispatch skip_release=true"
else
  fail "tag job does not honor workflow_dispatch skip_release=true"
fi
check_contains "tag job syncs pubspec version" "$WORKFLOW" 'sync_pubspec_version\.sh'
check_contains "AC6 guard: pubspec version matches tag" "$WORKFLOW" 'pubspec\.yaml version does not match the release tag'
check_contains "creates release commit [skip release]" "$WORKFLOW" 'chore\(release\): \$\{TAG\} \[skip release\]'
check_contains "pushes the release tag" "$WORKFLOW" 'git push origin "refs/tags/\$\{TAG\}"'
check_contains "Android builds APK" "$WORKFLOW" 'flutter build apk --release'
check_contains "Android builds AAB" "$WORKFLOW" 'flutter build appbundle --release'
check_contains "Android artifact attached" "$WORKFLOW" 'dist/LifeOS-android\.apk'
check_contains "macOS DMG produced" "$WORKFLOW" 'make_dmg\.sh'
check_contains "macOS fastlane package_dmg wired" "$WORKFLOW" 'fastlane macos package_dmg'
check_contains "macOS notarization uses notarytool" "$WORKFLOW" 'notarytool store-credentials'
check_contains "Windows job on windows-latest" "$WORKFLOW" 'runs-on: windows-latest'
check_contains "Windows analyze step" "$WORKFLOW" 'melos.* run analyze|run analyze'
check_contains "Windows test step" "$WORKFLOW" 'run test|melos run test'
check_contains "Windows release build" "$WORKFLOW" 'flutter build windows --release'
check_contains "Windows zip artifact" "$WORKFLOW" 'LifeOS-windows-x64\.zip'
check_contains "iOS invokes existing internal_testflight lane" "$WORKFLOW" 'fastlane ios internal_testflight'
check_contains "publishes GitHub Release" "$WORKFLOW" 'gh release create'
for asset in dist/LifeOS-android.apk dist/LifeOS-android.aab dist/LifeOS-macos.dmg dist/LifeOS-windows-x64.zip; do
  check_contains "release attaches ${asset##*/}" "$WORKFLOW" "${asset//./\\.}"
done
check_contains "changelog generated" "$WORKFLOW" 'generate_changelog\.sh'

# The iOS build is private TestFlight only — no IPA is ever attached to a Release.
if grep -qE 'gh release create.*\.ipa' "$WORKFLOW" || grep -qE 'upload-artifact[^-].*\.ipa' "$WORKFLOW"; then
  fail "AC3 — an IPA is attached to the release/artifacts"
else
  pass "AC3 — iOS build is not a public artifact"
fi

for secret in LIFEOS_ANDROID_KEYSTORE_BASE64 LIFEOS_ANDROID_KEYSTORE_PASSWORD \
              LIFEOS_ANDROID_KEY_ALIAS LIFEOS_ANDROID_KEY_PASSWORD \
              MAC_CERTIFICATES_P12 MAC_CERTIFICATES_PASSWORD \
              APP_STORE_CONNECT_API_KEY_ID APP_STORE_CONNECT_ISSUER_ID \
              APP_STORE_CONNECT_API_KEY_JSON MAC_APP_SIGNING_IDENTITY \
              MAC_NOTARYTOOL_KEYCHAIN_PROFILE; do
  check_contains "secret name referenced: $secret" "$WORKFLOW" "secrets\.${secret}"
done
check_absent "no committed private key material" "$WORKFLOW" 'BEGIN (RSA |EC )?PRIVATE KEY'

# ── 4. Android signing config ───────────────────────────────────────────────
echo "Android release signing"
check_contains "gradle reads key.properties" "$GRADLE" 'key\.properties'
check_contains "gradle keeps debug fallback when key.properties is absent" "$GRADLE" 'signingConfigs\.getByName\("debug"\)'
check_contains "gradle release signingConfig from keystore properties" "$GRADLE" 'keyAlias|storePassword'

# ── 5. icon pipeline (Guard 3) ──────────────────────────────────────────────
echo "Icon pipeline"
check_contains "generate-app-icons.sh emits the Windows runner ICO from the master" "$ROOT/scripts/generate-app-icons.sh" 'app_icon\.ico'

# ── 6. fastlane package_dmg lane ────────────────────────────────────────────
echo "fastlane"
check_contains "Fastfile defines macos package_dmg lane" "$FASTFILE" 'lane :package_dmg'
check_contains "package_dmg notarizes with notarytool" "$FASTFILE" 'notarytool submit'
check_contains "package_dmg staples the DMG" "$FASTFILE" 'stapler staple'
check_contains "package_dmg uses make_dmg.sh" "$FASTFILE" 'scripts/release/make_dmg\.sh'
check_absent "Fastfile has no committed secret values" "$FASTFILE" 'BEGIN (RSA |EC )?PRIVATE KEY'

# ── 6. README.md (AC5) ──────────────────────────────────────────────────────
echo "README.md"
[[ -f "$README" ]] && pass "root README.md exists" || fail "missing root README.md"
check_contains "README overview mentions LifeOS" "$README" 'LifeOS'
check_contains "README CI badge" "$README" 'actions/workflows/ci\.yml/badge\.svg'
check_contains "README release badge" "$README" 'actions/workflows/release\.yml/badge\.svg'
check_contains "README architecture section" "$README" '^##+ .*Architecture'
check_contains "README monorepo layout: backend/ crates" "$README" 'crates/domain|backend/crates'
check_contains "README monorepo layout: client/apps/lifeos_app" "$README" 'client/apps/lifeos_app'
check_contains "README quickstart: docker compose" "$README" 'docker compose up -d'
check_contains "README quickstart: backend cargo run" "$README" 'cargo run'
check_contains "README quickstart: flutter run" "$README" 'flutter run'
check_contains "README latest release link" "$README" 'releases/latest'
check_contains "README docs index" "$README" 'docs/01|Docs index|Documentation'
check_contains "README license section" "$README" '^##+ .*License'
check_contains "README mentions APK artifact" "$README" 'APK'
check_contains "README mentions DMG artifact" "$README" 'DMG'
check_contains "README mentions Windows artifact" "$README" 'Windows'

# ── 7. Doc 09 v3.9 release/versioning policy ────────────────────────────────
echo "Doc 09 v3.9"
check_contains "Doc 09 has Addendum v3.9" "$DOC09" 'Addendum v3\.9'
check_contains "v3.9 phase -> SemVer mapping" "$DOC09" 'phase 0.*1\.0\.0|Phase 0.*1\.0\.0|\(N\+1\)\.0\.0'
check_contains "v3.9 fix -> patch rule" "$DOC09" 'fix.*patch'
check_contains "v3.9 feat -> minor rule" "$DOC09" 'feat.*minor'
check_contains "v3.9 phase-complete label contract" "$DOC09" 'phase-complete'
check_contains "v3.9 artifact matrix" "$DOC09" 'TestFlight'
check_contains "v3.9 Windows target policy" "$DOC09" 'Windows'
check_contains "v3.9 pubspec sync rule" "$DOC09" 'pubspec\.yaml'

# ── 8. T-P0-01 path-filtered release & backend CI ───────────────────────────
echo "Path-filtered release + backend CI"
BACKEND_WORKFLOW="$ROOT/.github/workflows/backend-ci.yml"
CLASSIFY="$HERE/classify_changes.sh"

check_contains "release.yml push trigger is path-filtered" "$WORKFLOW" 'paths:'
check_contains "release.yml includes client/** path" "$WORKFLOW" "'client/\*\*'"
check_contains "release.yml includes packages/** path" "$WORKFLOW" "'packages/\*\*'"
check_contains "release.yml supports manual dispatch" "$WORKFLOW" 'workflow_dispatch:'
check_absent "release.yml does not trigger on docs paths" "$WORKFLOW" "'docs/\*\*'|'\*\*/\*\.md'"
check_contains "release.yml excludes Markdown under client/packages" "$WORKFLOW" "'!\*\*/\*\.md'"
check_contains "release.yml excludes MDX under client/packages" "$WORKFLOW" "'!\*\*/\*\.mdx'"
check_absent "release.yml does not trigger on backend paths" "$WORKFLOW" "'backend/\*\*'"
check_contains "release.yml keeps build-number fix (no agvtool increment)" "$FASTFILE" 'Do not call `increment_build_number`'

[[ -f "$BACKEND_WORKFLOW" ]] && pass "backend CI workflow exists" || fail "missing .github/workflows/backend-ci.yml"
check_contains "backend CI triggers on backend/**" "$BACKEND_WORKFLOW" "'backend/\*\*'"
check_contains "backend CI triggers on docker-compose.yml" "$BACKEND_WORKFLOW" "'docker-compose\.yml'"
check_contains "backend CI triggers on infra/**" "$BACKEND_WORKFLOW" "'infra/\*\*'"
check_contains "backend CI triggers on deploy/**" "$BACKEND_WORKFLOW" "'deploy/\*\*'"
check_contains "backend CI triggers on its own workflow file" "$BACKEND_WORKFLOW" "'\.github/workflows/backend-ci\.yml'"
check_contains "backend CI excludes Markdown under backend/infra/deploy" "$BACKEND_WORKFLOW" "'!\*\*/\*\.md'"
check_contains "backend CI excludes MDX under backend/infra/deploy" "$BACKEND_WORKFLOW" "'!\*\*/\*\.mdx'"
check_contains "backend CI supports pull_request" "$BACKEND_WORKFLOW" 'pull_request:'
check_contains "backend CI supports manual dispatch" "$BACKEND_WORKFLOW" 'workflow_dispatch:'
check_contains "backend CI runs cargo fmt" "$BACKEND_WORKFLOW" 'cargo fmt --check'
check_contains "backend CI runs cargo clippy" "$BACKEND_WORKFLOW" 'cargo clippy --all-targets --all-features -- -D warnings'
check_contains "backend CI runs tests" "$BACKEND_WORKFLOW" 'nextest --workspace'
check_absent "backend CI never builds Flutter" "$BACKEND_WORKFLOW" 'flutter (build|test|pub)'
check_absent "backend CI never triggers a release" "$BACKEND_WORKFLOW" 'gh release create'

if [[ -x "$CLASSIFY" ]]; then
  cls="$(bash "$CLASSIFY" PLAN.md 'docs/01 — UX.md' TASKS.md)"
  [[ "$cls" == *"DOCS_ONLY=yes"* && "$cls" == *"RELEASE=no"* && "$cls" == *"BACKEND_CI=no"* ]] \
    && pass "classifier: docs-only → no release, no backend CI" || fail "classifier docs-only: $cls"
  cls="$(bash "$CLASSIFY" client/apps/lifeos_app/lib/app.dart)"
  [[ "$cls" == *"RELEASE=yes"* && "$cls" == *"BACKEND_CI=no"* ]] \
    && pass "classifier: client-only → release only" || fail "classifier client-only: $cls"
  cls="$(bash "$CLASSIFY" backend/src/main.rs)"
  [[ "$cls" == *"RELEASE=no"* && "$cls" == *"BACKEND_CI=yes"* ]] \
    && pass "classifier: backend-only → backend CI only" || fail "classifier backend-only: $cls"
  cls="$(bash "$CLASSIFY" docker-compose.yml infra/litellm/config.yaml)"
  [[ "$cls" == *"RELEASE=no"* && "$cls" == *"BACKEND_CI=yes"* ]] \
    && pass "classifier: infra/compose → backend CI only" || fail "classifier infra: $cls"
  cls="$(bash "$CLASSIFY" client/apps/lifeos_app/README.md)"
  [[ "$cls" == *"DOCS_ONLY=yes"* && "$cls" == *"RELEASE=no"* && "$cls" == *"BACKEND_CI=no"* ]] \
    && pass "classifier: markdown-only change under client/ → no release, no backend CI (matches !**/*.md)" || fail "classifier md: $cls"
  cls="$(bash "$CLASSIFY" deploy/DEPLOY_RELEASE_POLICY.md)"
  [[ "$cls" == *"DOCS_ONLY=yes"* && "$cls" == *"RELEASE=no"* && "$cls" == *"BACKEND_CI=no"* ]] \
    && pass "classifier: markdown-only change under deploy/ → no backend CI (matches !**/*.md)" || fail "classifier deploy md: $cls"
  cls="$(bash "$CLASSIFY" .github/workflows/backend-ci.yml)"
  [[ "$cls" == *"BACKEND=yes"* && "$cls" == *"RELEASE=no"* && "$cls" == *"BACKEND_CI=yes"* ]] \
    && pass "classifier: backend-ci workflow change → backend CI only" || fail "classifier backend-ci workflow: $cls"
else
  fail "missing scripts/release/classify_changes.sh"
fi

if [[ "$failures" -gt 0 ]]; then
  echo "FAILED: $failures test(s)"
  exit 1
fi
echo "All release tooling tests passed."
