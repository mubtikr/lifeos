# 09 — Execution Guards: UI Skill Routing, Device Testing & App Icon Pipeline

## Document Control

| Property | Value |
| --- | --- |
| **Status** | Active Addendum (v3.2) — binds every task in Docs 05/08 and every PR |
| **Purpose** | Three enforceable execution guards added after the Doc 01–08 freeze: (1) mandatory `ui-ux-pro-max` skill routing for all UI work, (2) Android-first device testing on Genymotion with mandatory iOS + macOS parity, (3) the single app-icon/brand pipeline from `design/logo/`. |
| **Supersedes** | Nothing. Extends Doc 08 §4 (Global Non-Negotiable Rules) and Doc 01 §8. All earlier rules remain in force verbatim. |

## Guard 1 — Mandatory `ui-ux-pro-max` Skill Routing (Zero-Exception UI Law)

Every piece of UI — new screens, existing screens, states, widgets, components, golden tests — **MUST be designed and implemented with the `ui-ux-pro-max` skill loaded first**.

- **Installed at:** `.opencode/skills/ui-ux-pro-max/` (mirrored at `.agents/skills/ui-ux-pro-max/` for Claude-style agents). If it is missing, stop and install it before any UI work.
- **Applies to:** every Flutter screen/card/widget in `client/`, every macOS surface, and every Golden Test fixture authoring session.
- **Enforcement:** the automated PR reviewer (`.opencode/skills/pr-review.md`, Doc 07 §5 rubric) checks the PR for evidence of skill-driven design decisions (token lists, state matrices, typography pairing from the skill's data). A UI PR opened without skill routing is a **blocking review finding**.
- `frontend-design` may be used for visual-direction exploration only; it never replaces `ui-ux-pro-max` on implementation.

## Guard 2 — Device Testing Order: Android (Genymotion) First, iOS + macOS Parity Required

The development/test loop for the Flutter app is:

1. **Iterate on the Genymotion Android device.** Genymotion is installed at `/Applications/Genymotion.app`; its bundled adb is on PATH (`/Applications/Genymotion.app/Contents/MacOS/tools/adb`). The device connects over TCP as `127.0.0.1:<port>` (currently `127.0.0.1:6555`, Android 15). Verify with `adb devices`; reconnect with `adb connect 127.0.0.1:6555`. Run with `flutter run -d <device-id>`; drive UI checks with `flutter drive`/integration tests against that device.
2. **Before any UI PR is opened, verify the same screen/flow on:**
   - **iOS** — Simulator (iPhone) at minimum; physical device when the task touches widgets/Live Activities/permissions;
   - **macOS** — `flutter run -d macos` with the 3-column responsive layout, Cmd+K palette, hover states, and min window width 1024px (Doc 01 §8, rule on Native Tactile Feel).
3. **Merge bar:** Android proves the layout logic fast; **iOS and macOS must pass perfectly** (no overflow, all 5 states, correct LifeOSTokens, golden variants) or the PR is blocked. A PR with Android-only verification is a blocking review finding.

Backend tasks are unaffected: their verification remains Testcontainers + API/integration tests (Doc 06, Doc 07 §4 fixtures).

## Guard 3 — Single Brand & Icon Pipeline (`design/logo/` → `scripts/generate-app-icons.sh`)

All app icons and brand marks are generated from the master assets — never hand-placed.

- **Master assets (in `design/logo/`):**
  - `lifeos-logo-dark.png` / `lifeos-logo-dark.svg` — dark mode: gold D-arc mark + Vitality-Emerald sparkle + "Life**OS**" wordmark on Obsidian ground (`#0E0E10`). **Default app-icon source.**
  - `lifeos-logo-light.png` / `lifeos-logo-light.svg` — light mode: same mark/wordmark on Warm Paper ground (`#FAF9F0`), ink wordmark.
- **Brand colors (locked to Doc 01 §3):** Dawn Gold `#F5B041` (mark), Vitality Emerald `#34D399` (sparkle), Obsidian `#0E0E10`, Warm Paper `#FAF9F0`, Ink `#17181C`.
- **Generated outputs (run `scripts/generate-app-icons.sh`):**
  - iOS `AppIcon.appiconset` (all sizes + `Contents.json`, single-size 1024 App Store icon included)
  - macOS `AppIcon.appiconset` (16→1024, @1x/@2x + `Contents.json`)
  - Android `mipmap-*` launcher icons (48–192), round variants, and adaptive-icon foreground/background layers
  - `web/favicon` sizes (16/32/48) and `design/logo/exports/` reference renders
- **Source requirements:** square, ≥ 1024×1024 px, no transparency in the app-icon source (Apple rejects alpha in iOS icons); the generator center-crops and pads as needed.
- **Mark-only variant:** the generator's `--mark-only` flag crops the wordmark for small-surface uses (menu bar, favicon, adaptive foreground) while keeping the exact vector geometry.

## ClickUp PRD

This doc is mirrored verbatim as page **09 — Execution Guards** in the LifeOS PRD doc (`123tp5x4ed2-915`). Every task description carries an "Execution Guards (Doc 09)" section referencing it.

## Addendum v3.3 — Deployment Defaults (Garage Object Storage & AI Model)

Two binding deployment defaults, recorded after the v3.2 freeze (live evidence wins per the deployment runbook's Guard 0):

1. **Object storage = Garage (open-source S3-compatible), not Cloudflare R2.** The bucket backend for encrypted backups, Memory Strip photos, and any object persistence is the Garage service already deployed in the Coolify **Shared** project — S3 API at `https://s3.raqemi.com` (Garage v2.3.0, `running:healthy`). Verified S3-compatible for LifeOS: signature v4, presigned URLs, multipart upload, all core endpoints, CORS, lifecycle expirations. Its limitations are baked into the design: **no bucket versioning** → backups use dated prefixes (`daily/YYYY-MM-DD/…`); **no server-side encryption** → all persisted data is encrypted client-side before upload (Doc 06 already mandates encrypted dumps); **no ACL/policies** → Garage's own key-per-bucket permission system. Env names: `S3_ENDPOINT`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `S3_BUCKET`, `S3_REGION` (`deploy/lifeos.env.example`).
2. **System 2 AI default model = `deepseek-v4.1-flash`** via the OpenCode Go provider (TASK-404 gateway, LiteLLM ZDR). All System 2 calls default to it (`SYSTEM2_PROVIDER=opencode-go`, `SYSTEM2_DEFAULT_MODEL=deepseek-v4.1-flash`); other models remain opt-in overrides. The off-peak Weekly Review scheduling and 5,500-token Smart Memory budget from Doc 06 §6 are unchanged.

`DEP-001` acceptance criterion 4 reads "backup object present in R2" as "backup object present in **Garage**".

## Addendum v3.4 — PR Size Cap Removed (Supersedes the "<800 Lines" Rule)

The former rule — "PRs strictly under 800 hand-written lines of code" (Doc 08 §4 rule 1, Doc 07 §5.1) — is **deleted**, everywhere it appears: reviewer rubric, skills, and task descriptions. Founder decision, 2026-12-13.

- **PRs have no line-count cap.** A pull request may be as long as the work genuinely requires.
- **Never trade completeness for size.** No code, feature, edge case, or test may be removed, deferred, or trimmed merely to shrink a diff — the cap was observed to push agents toward cutting tests and thinning implementations, which violates Doc 07 §5.5 (functional verification) directly.
- **What still binds:** Allowed PR Scope (scope discipline is unchanged and enforced), all Rust/Flutter/security/zero-slop gates, the 6-point rubric (with §1 amended to "Scope & Integrity"), and CI (the 7 gates never enforced a size limit).
- Enforcement: the automated PR reviewer must treat any removal of tests/code performed "to fit under the cap" as a **blocking zero-slop/functional-verification finding**.

## Addendum v3.5 — Real-Screenshot Evidence in Every UI/Network PR (Binding)

Every PR that touches UI **or** client↔server requests must attach **real screenshots** to the **PR body as embedded images** — founder decision, 2026-12-13, binding on every task and enforced by the automated reviewer.

1. **What:** device/simulator screenshots of the changed screens covering **all scenarios and states** touched by the PR — success, every failure/error variant, empty/loading/offline where relevant — captured on **Android (Genymotion), iOS, and macOS**; plus captures of the **actual network requests/responses** (endpoint, status, body) when requests are involved. Before/after pairs for bug fixes.
2. **How:** embedded in the PR body as images (`![description](url)`). **Never committed into the repository** — screenshots live in the PR body only; committing them is a blocking finding.
3. **Reviewer enforcement:** the automated PR reviewer must verify the screenshots exist, are real (not mockups), cover the scenarios the PR claims, and match the implemented behavior. A UI/network PR without complete screenshot evidence is a **blocking review finding** — same severity as a failed gate.
4. Golden Tests remain mandatory for new/changed screens (3 variants) — screenshots supplement them with human-visible evidence; neither replaces the other.

## Addendum v3.6 — Real-Data Screenshot Evidence (Golden Renders Don't Count)

Founder decision, 2026-12-13 (filed as TASK-008): the v3.5 screenshot evidence was being satisfied with **golden-test renders**, which render every text glyph as a solid block (Flutter's Ahem test font — the golden harness loads no real fonts). Binding changes:

1. **Golden harness must load the app's real fonts** (`FontLoader` in the shared test setup) and all committed goldens must be regenerated — real text, no Ahem blocks (TASK-008 implements this).
2. **v3.5 screenshot evidence must be real device/simulator captures showing real, readable, populated data** (Android/Genymotion, iOS, macOS). Golden renders are **not acceptable** as v3.5 evidence — they attach separately as golden artifacts only.
3. **The automated reviewer must reject** screenshots that are block-text, empty, or mockups presented as real evidence.

## Addendum v3.7 — First-Run Polish & Adaptive-Icon Layer Spec

Founder decision, 2026-12-13 (TASK-009 implements; Spec Ready):

1. **Theme defaults to the system** on every platform (system light → light, dark → dark); a System/Light/Dark switcher lives on the first-run introduction screen **and** in Settings, persisted and applied before the first frame. Language defaults to the **system locale** with an English/العربية switcher (full RTL), persisted the same way.
2. **Splash:** branded native launch (Android 12+ splash API with the corrected adaptive mark on the brand ground, iOS launch storyboard, macOS) + a brief in-app introduction → first-run (theme/language → auth) or home when signed in.
3. **Adaptive-icon layer spec (never regress):** adaptive **foreground** = the mark on a fully transparent canvas, centered in the ~50–60% safe zone of the 1080dp canvas — NEVER a filled square; **background** = solid brand ground; **monochrome** layer = white mark for themed icons; `mipmap-anydpi-v26/ic_launcher.xml` + round variant must exist; legacy density PNGs stay full-bleed. The generator (`scripts/generate-app-icons.sh` + `icon_tool.swift`) bakes this in permanently.
4. **First-run gap audit:** progressive OS permissions (Doc 07 §6.1) and device-pairing screens are still missing from the shipped flow — TASK-009 delivers the introduction/theme/language shell and records the remaining Doc 01 §9 / Doc 07 §6.1 gaps as follow-ups (the 3-stage onboarding itself remains TASK-101).

### Correction (2026-12-14 — TASK-008 merged into TASK-009)

The block-text screenshots are **Android-only** (iOS/macOS render real text), so the root cause is **Android font bundling in the app build** — not the golden harness alone. **TASK-008 is superseded and merged into** [TASK-009](https://app.clickup.com/t/123tp5xghp0), which carries: the Android font fix (readable glyphs on every platform), golden-harness real-font loading + regeneration of all goldens, and this v3.6 evidence rule (real-data device captures; golden renders never count as v3.5 evidence).

## Addendum v3.9 — Release & Versioning Policy (Binding)

Founder decision, 2026-12-14 (TASK-011). Every push to `main` — which is branch-protected, so every push to `main` is a merged PR — is evaluated by `.github/workflows/release.yml` and produces a release when the computed version advances.

### 1. Phase-based SemVer (Doc 05 phases)

| Change | Version bump | Example |
| --- | --- | --- |
| Bug fix | patch | 1.1.1 |
| Regular feature release (within a phase) | minor | 1.1.0 |
| Phase completed | major | 2.0.0 |

- Phase **N** completing → **(N+1).0.0** (phase 0 → 1.0.0, phase 1 → 2.0.0, … phase 5 → 6.0.0), so a version number tells the founder which Doc 05 phase the build belongs to.
- Pre-1.0 while phase 0 is still in progress: **0.x.y** (baseline `0.0.0`, aligned with the shipped pubspec placeholder `0.0.0+1`; the first `fix:` yields 0.0.1, the first `feat:` 0.1.0).
- Bump driver — **conventional PR titles** of merged PRs since the last `v*` tag: `fix:` → patch, `feat:` → minor; `!` or a `BREAKING CHANGE` footer → major. Unrecognised titles (`chore:`, `docs:`, …) bump nothing.
- A PR labelled **`phase-complete`** bumps to `(N+1).0.0` for phase N. The queue (`scripts/clickup-task-queue.sh` → `scripts/release/phase_complete.sh`) applies it automatically when the last open task of a ClickUp `phase-N` tag reaches UAT, together with the machine-readable **`phase-N-complete`** label derived from that tag — the phase number is never required in the human PR title (a title containing "Phase N" remains a fallback for manually labelled PRs; a `phase-complete` label with neither a `phase-N-complete` label nor "Phase N" in the title fails the release loudly instead of publishing a wrong bump). Because the labels land **after** the PR's own merge (which may already have produced a minor/patch release), `phase-complete` PRs are always considered regardless of their `mergedAt` vs the last tag; the monotonic guard makes an already-stamped phase a no-op and never suppresses later `fix:`/`feat:` bumps.
- A release is published only when the computed version advances past the last tag (monotonic guard); doc-only pushes publish nothing.
- Implemented and unit-tested in `scripts/release/compute_version.sh` (+ `test_compute_version.sh`).

### 2. Version sync (pubspec.yaml == release tag)

- The release workflow rewrites `client/apps/lifeos_app/pubspec.yaml` to `version: X.Y.Z+<CI run number>` (`scripts/release/sync_pubspec_version.sh`), asserts the line matches `vX.Y.Z` before tagging, commits `chore(release): vX.Y.Z [skip release]` and pushes **only the tag** `vX.Y.Z`. The commit rides on the tag because `main` is branch-protected; artifacts build from the tag tree, so the published pubspec version matches the release tag exactly.
- Any push whose head commit contains `[skip release]` is ignored by the release workflow.

### 3. Artifact matrix

| Target | Runner | Artifact | Notes |
| --- | --- | --- | --- |
| Android | `ubuntu-latest` | `LifeOS-android.apk` + `LifeOS-android.aab` | Signed when the `LIFEOS_ANDROID_KEYSTORE_*` secrets are configured (gradle reads `android/key.properties`, debug fallback otherwise) |
| macOS | `macos-latest` | `LifeOS-macos.dmg` | Developer ID signed + notarized + stapled via `fastlane macos package_dmg` (Doc 06 §5.3); unsigned DMG fallback with a CI warning when secrets are absent |
| Windows | `windows-latest` | `LifeOS-windows-x64.zip` | `flutter analyze/test` + release build on `windows-latest`; unsigned in v1 |
| iOS | `macos-latest` | Private Internal TestFlight build | `fastlane ios internal_testflight` (`distribute_external: false`) — internal testers only, **never** a public artifact |

- Secrets are referenced by **name only** (values live in GitHub Actions secrets): `LIFEOS_ANDROID_KEYSTORE_BASE64`, `LIFEOS_ANDROID_KEYSTORE_PASSWORD`, `LIFEOS_ANDROID_KEY_ALIAS`, `LIFEOS_ANDROID_KEY_PASSWORD`, `MAC_CERTIFICATES_P12`, `MAC_CERTIFICATES_PASSWORD`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_JSON`, `MAC_APP_SIGNING_IDENTITY`, `MAC_NOTARYTOOL_KEYCHAIN_PROFILE`.

### 4. Windows target (new — Doc 09 v3.8 platform-capability gating)

- The shared Dart code compiles for Windows; `client/apps/lifeos_app/windows/` is the Flutter desktop runner.
- The **platform-capability service** (`lib/core/platform/platform_capabilities.dart`) gains the Windows row: desktop-rail navigation and bounded desktop columns, while all Apple-only features (FamilyControls, Live Activities, HealthKit, menu-bar companion, Mac pairing QR) and mobile-only features (camera QR scanning, touch haptics, edge-swipe) are hidden on Windows. Zero wrong-platform instruction text.
- CI keeps Windows green on `windows-latest` (`flutter analyze --fatal-infos`, `flutter test`, `flutter build windows --release`).

### 5. Verification

- `scripts/release/test_compute_version.sh` — SemVer bump, phase-complete mapping, monotonic guard, pubspec sync, changelog grouping.
- `scripts/release/test_release_tooling.sh` — release workflow structure, phase-complete labeling, DMG packaging, README sections, this policy, Android signing config.

## Addendum v3.10 — Platform-Storage Evidence Rule (Binding)

Founder decision, 2026-12-15 (TASK-012). Extends v3.5/v3.6 to native platform-storage changes (Keychain, Keystore, secure storage options, OS permission dialogs).

1. **Before/after evidence of the OS dialog behaviour.** A PR that changes how the app talks to the OS Keychain (entitlements, access groups, `usesDataProtectionKeychain`, storage options) must embed **real device captures** in the PR body showing the OS prompt before the fix (re-appearing on every access) and after the fix (at most one prompt, then silent across repeated reads/writes in the session). Golden renders and mocks are not acceptable evidence (v3.6 unchanged). When the verifying machine has no Apple signing identity (ad-hoc/unsigned builds only) or no OS screen-capture permission, the PR must instead: (a) state the signing mode the evidence was captured under, (b) attach the **real device runtime transcript** from the macOS build (secure-storage round-trip and repeated-read timing from the integration test), and (c) list the signed-build prompt check as the founder's final verification step — never present a mock or golden as prompt evidence.
2. **States reached on the bug's platform.** The same PR must embed real captures of the affected screen's states on that platform — for TASK-012, Today Home: Populated (no eternal shimmer) **and** the calm Offline/Error face with 1-tap Retry after a timeout — plus the regression pass on Android (Genymotion) and iOS (Simulator/device) from Guard 2.
3. **Never committed.** Screenshots are embedded in the PR body only; no image binary is committed to the repository.
4. **macOS Keychain Sharing requires signing.** The `keychain-access-groups` entitlement is a restricted entitlement: it requires a signed macOS build with a provisioning profile (select an Apple development team in Xcode ▸ Runner ▸ Signing & Capabilities). Ad-hoc/unsigned builds (the local Flutter default and the CI unsigned DMG fallback) have the entitlement stripped at build time and fall back to the legacy login Keychain; signed builds use the Data Protection Keychain (silent reads). Every macOS PR must state which signing mode its evidence was captured under.

## Addendum v3.11 — Impeccable Review Oracle, Localization Gate & Visibility Gate (Binding)

Founder approval: P7 foundation (TASK T-P7-01). Extends Guard 1 and Doc 07 §5; **no new skill folder or file is created** — the existing skills are adopted as oracles.

### 1. Existing skills only (no new skill)

| Skill | Role | Location |
| --- | --- | --- |
| `ui-ux-pro-max` | Mandatory implementation routing for every UI surface (unchanged) | `.opencode/skills/ui-ux-pro-max/` |
| **Impeccable** | Design review/acceptance oracle (Operate mode + native references) | existing founder Ops tooling — referenced, never vendored |
| `ux-writing-arabic` | Copy and Arabic translation oracle | `.opencode/skills/ux-writing-arabic/` |

No agent may create, edit or vendor a new UI skill folder/file to satisfy this addendum. Optional `DESIGN.md` / `PRODUCT.md` notes, when present, are derived from `packages/design-tokens/tokens.json` and the existing docs — they are documentation, not skills.

### 2. Mandatory design-review evidence (UI PRs)

Every UI PR must cite the Impeccable references applied (`operate.md`, `mode-operate.md`, `critique-rubric.md`, `adapt.native.md`, `ios.md`, `android.md`, `harden.md`, `clarify.md`, `layout.md`, `typeset.md`, `animate.md`) and attach evidence for:

1. **Screen states:** default, hover, focus-visible, pressed, disabled, loading, empty, offline, error as applicable — all five Doc 01 states on dataset screens.
2. **Hierarchy, typography, accent:** semantic type roles from tokens, max one Dawn Gold primary CTA per viewport, restrained accent use.
3. **Motion & reduced motion:** 220–320 ms state-only motion, Reduce Motion fallback (static shimmer/instant ring) tested.
4. **Native conventions:** macOS/Windows window chrome, menu bar, hover/context menus; iOS/Android platform-adaptive controls and 44pt/48dp touch targets.
5. **Mobile vs desktop structural adaptation:** phone/tablet/desktop window classes verified structurally (not a stretched phone), per Doc 01 §8.
6. **Accessibility:** WCAG AA contrast (pinned by token contrast tests), semantics labels, keyboard focus order, 1.3× Dynamic Type overflow-free.

### 3. Localization completeness gate (blocking)

- `ux-writing-arabic` review + chapter fix-table application recorded in the PR.
- Key/placeholder parity across shared ARB, feature-local bilingual strings in `lib/features/**/l10n/` and native resources (`Localizable.strings`, menu resources).
- Zero untranslated English in Dart/native/server payloads; no value identical to English except the allowlist (`appTitle`, language endonyms, brand names).
- ICU plural/select for every count key; locale number/date/currency formatting; bidi isolation for mixed Latin/Arabic strings; RTL icon direction tests.
- 1.3× text-scale overflow/golden evidence in EN and AR RTL.

### 4. Route/surface visibility gate (blocking)

- The automated route/surface visibility test (`client/apps/lifeos_app/test/route_visibility_test.dart`) must pass: every `GoRoute` and every off-router surface (sheets, dialogs, palettes, popovers, banners) maps to a reachable entry or an explicit platform-gated state in `lib/core/router/route_catalog.dart` and the matrix in `docs/10 — Route & Surface Visibility Matrix.md`.
- No orphan route, no unreachable sheet, no dead/no-op control, no fake affordance. New routes/screens must add a catalog entry, platform gating, back semantics, states and tests in the same PR.
- Dead legacy widgets/copy are removed in the same PR that replaces them; no duplicate string resources remain.

### 5. Real-data evidence reiterated

Doc 09 v3.5/v3.6 remain in force: real, populated device/simulator screenshots embedded in the PR body only (Android Genymotion, iOS, macOS; Windows when affected), never committed, never replaced by golden renders. Goldens load the bundled real fonts and cover EN, AR RTL, dark/light and 1.3×.
