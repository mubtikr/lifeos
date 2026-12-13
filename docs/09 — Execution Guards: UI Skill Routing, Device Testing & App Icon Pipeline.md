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

### Merge gating — enforced on `main` (branch protection, 2026-12-13)

A pull request **cannot merge** into `main` unless ALL of the following hold (GitHub enforces this; admins included):

1. **The changes arrive via a pull request** — direct pushes to `main` are rejected.
2. **Every required runner is green**, even when the PR is not the cause: all 7 CI gates (Backend, Client, Goldens, Contract drift, Security, Anti-slop, Docker) **+ the OpenCode reviewer check**, with "require branches up to date" enabled.
3. **At least one approval** exists (the reviewer bot's approval counts) — and any push after the approval **dismisses it**, forcing a fresh review before merge.
4. **Every review conversation is resolved** before the merge button unlocks.
