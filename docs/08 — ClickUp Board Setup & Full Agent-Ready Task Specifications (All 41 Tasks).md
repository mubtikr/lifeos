# 08 — ClickUp Board Setup & Full Agent-Ready Task Specifications (All 39 Tasks)

Part 1: Document Control, Board Setup, Master SOT Reference Index, Global PR Rules, and Full Task Specifications for Phase 0, Phase 1, and Phase 2 (TASK-001 through TASK-205B).

## Document Control

| Property | Value |
| --- | --- |
| **Status** | Frozen Execution Playbook (v3.0) |
| **Purpose** | Complete ClickUp board schema + 39 self-contained, dependency-ordered engineering tasks ready for an autonomous ClickUp agent to populate onto your board, and ready for Spec-Kit, autonomous coding agents, and automated GitHub Action PR Reviewer execution. |
| **Total Workstream Tasks** | 39 Atomic Tasks across 6 ClickUp Lists (Phase 0: 5, Phase 1: 8, Phase 2: 7, Phase 3: 4, Phase 4: 7, Phase 5: 8). Every task represents 1 focused PR under 800 hand-written lines. |
| **Scope of Part 1** | Configuration Blueprint, System Instructions, Reference Index, Global PR Rules, and Phases 0–2 (20 Tasks Total). |

## 1. ClickUp Board Configuration Blueprint

Configure the ClickUp Workspace with this exact hierarchy before importing or running task ingestion scripts.

### Workspace Hierarchy

1. **Space / Folder:** LifeOS

2. **Target Lists (6 Ordered Sequences):**

  1. Phase 0 — Foundation & CI Gates (5 tasks)

  2. Phase 1 — MVP: Feel Every Day (8 tasks)

  3. Phase 2 — Laya System 1, Egypt Finance & ClickUp (7 tasks)

  4. Phase 3 — Health, Energy & Gradual Habits (4 tasks)

  5. Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room) (7 tasks)

  6. Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses) (8 tasks)

### Custom Statuses Pipeline

Configure the statuses in this precise linear progression:

Backlog -> Spec Ready -> In Progress (Agent) -> PR Open -> AI Review Changes -> Ready for Founder UAT -> Done

### Custom Field Definitions

Create these fields at the Space/Folder level so all lists inherit them:

| Field Name | Type | Options / Format Configuration |
| --- | --- | --- |
| Task ID | Text (Short) | Unique task key (e.g., TASK-001, TASK-103A). |
| Layer | Dropdown | Infra/CI, Backend Rust, Flutter UI, Native Swift/Pigeon, AI/Laya, Full-Stack, Backend Rust + Mac Bridge |
| Spec Docs | Multi-select | Doc 01, Doc 02, Doc 03, Doc 04, Doc 05, Doc 06, Doc 07 |
| Depends On | Text (Short) | Comma-separated Task IDs, alongside ClickUp Waiting On links. |
| Golden Tests Required | Checkbox | true enforces PR Reviewer and CI validation of 3-variant golden screenshots. |
| PR URL | URL | Web link populated automatically by execution script when PR is created. |

## 2. Agent Ingestion Instructions

When parsing this document to generate ClickUp tasks, autonomous agents must adhere to the following ingestion protocols:

1. **Task Name:** Use the exact header format: [Task ID] — [Task Title].

2. **Description Body:** Copy the complete task section verbatim into the task description, including Allowed PR Scope, Source References, Full Implementation Context, and Acceptance Criteria.

3. **Custom Fields Injection:** Extract metadata properties directly from the Custom Fields bullet in each specification.

4. **Dependencies:** Wire ClickUp native blocking relationships based on the Depends On field.

## 3. Master Source-of-Truth Reference Index

Every ClickUp task links to authoritative requirements in the frozen design and system architecture documentation:

| Document Key | Title & Canonical URI | Primary Engineering Domain |
| --- | --- | --- |
| **Doc 01** | [01 — UX/UI Design System, Color Schema & Cross-Platform Screens](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) | Obsidian/Paper design tokens, 4-card home, motion physics, and screen layouts. |
| **Doc 02** | [02 — Core Modules Spec: Identity, Time/Focus/Blocking & Spiritual/Relational](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) | Identity excavation, temporal horizon strip, astronomical prayer engine, screen shields. |
| **Doc 03** | [03 — Core Modules Spec: Automated Finance, Health/Habits, Knowledge & Integrations](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) | Multi-wallet ledger, Egyptian SMS engines, health pipelines, connectors SDK. |
| **Doc 04** | [04 — AI Engine (Laya System 1 + OpenCode Go), Cross-Module Logic & Notification Matrix](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) | Laya decision schemas, conformal routing, 4-tier notifications, context bus. |
| **Doc 05** | [05 — Master PRD & Prioritized Agent Execution Backlog (Source of Truth)](https://docs.google.com/document/d/1XAI4AXuweKrVOOQ8w6tjhKvOrzWbS38MdbWzYgGfi6g/edit) | High-level PRD requirements, acceptance gates, and strategic roadmap. |
| **Doc 06** | [06 — Engineering Constitution, Best-Practice Rules & Private iOS Distribution Guide](https://docs.google.com/document/d/19TAkPazP2R-vDf3ChlK2rDhryKDtkkNUGHhLretMkU4/edit) | Rust/Flutter non-negotiables, 7 CI gates, security protocols, private signing. |
| **Doc 07** | [07 — Spec-Kit Contracts, API & Schema Baseline, Test Fixtures & PR Reviewer Rubric](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) | Monorepo layout, 41-table SQL schema, Pigeon contracts, test fixtures, PR rubric. |

## 4. Global Non-Negotiable Rules

The automated GitHub Action PR Reviewer evaluates every incoming pull request against these immutable criteria:

1. **PR Size & Scope:** Strictly under 800 hand-written lines of code (excluding auto-generated OpenAPI, Pigeon, and Golden binary files). Edits must remain strictly within the declared Allowed PR Scope.

2. **Rust Laws (Doc 06):** #![forbid(unsafe_code)] declared workspace-wide. Must compile clean with cargo clippy --all-targets -- -D warnings. Zero .unwrap(), .expect(), or panic!() invocations outside test code. Offline verification via sqlx prepare --check. Financial data must use rust_decimal::Decimal and NUMERIC(18,4). Every query must enforce tenancy: WHERE user_id = $auth_user_id. RFC 7807 Problem Details for all error envelopes.

3. **Flutter UI Laws (Doc 01):** Zero hardcoded hex colors, layout margins, or padding literals; reference LifeOSTokens exclusively. Support all 5 standard states (Loading obsidian shimmer, Empty, Populated, Offline/Cached, Error). Use directional RTL spacing (EdgeInsetsDirectional). Wrap dynamic rings and live timers in RepaintBoundary. Limit Today Home to <= 4 top-level cards above the fold. 3-variant Golden Tests (Dark EN, Light EN, Dark RTL AR) required when flagged.

4. **Security & Clean Code:** Zero TODO, FIXME, or unimplemented stubs in production paths. Clean reports from gitleaks and cargo audit. Total PII stripping before passing data to cloud AI services. Real PostgreSQL, TimescaleDB, and pgvector Testcontainers for integration suites.

## PHASE 0 — Foundation & CI Gates (5 Tasks)

### TASK-001 — Monorepo Bootstrap & 7-Gate CI Pipeline

5. **ClickUp List:** Phase 0 — Foundation & CI Gates

6. **Custom Fields:** Task ID: TASK-001 | Layer: Infra/CI | Priority: Urgent | Depends On: None | Golden Tests Required: false | Spec Docs: Doc 06, Doc 07

7. **Allowed PR Scope:** /, backend/, client/, services/laya-service/, packages/design-tokens/, .github/workflows/, docker-compose.yml

8. **Source References:** [Doc 06](https://docs.google.com/document/d/19TAkPazP2R-vDf3ChlK2rDhryKDtkkNUGHhLretMkU4/edit) (Sections 2, 3, 4), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Sections 1, 5)

9. **Full Implementation Context:**

  1. Bootstrap the monorepo matching Doc 07 Section 1 exactly: Cargo workspace (backend/crates/{domain,application,infrastructure,interface}), Melos/Flutter workspace (client/apps/lifeos_app targeting iOS, macOS, and Android scaffold; client/packages/{lifeos_ui,native_bridge,api_client}), services/laya-service/ stub Dockerfile, and packages/design-tokens/.

  2. Enforce workspace-wide Rust lints in Cargo.toml (unsafe_code = "forbid", pedantic clippy, deny unwrap_used/expect_used/panic/todo/unimplemented) and Dart very_good_analysis with strict-casts/strict-inference/strict-raw-types.

  3. Provide docker-compose.yml launching PostgreSQL 16 + TimescaleDB + pgvector, Redis/Valkey, and health endpoints /health/live and /health/ready on the Rust Axum skeleton.

  4. Configure GitHub Actions workflow implementing all 7 Doc 06 CI Gates (fmt/clippy/sqlx-check, Testcontainers tests + coverage, Flutter analyze/test/goldens, OpenAPI + Pigeon drift check, cargo audit + gitleaks, anti-slop grep gate, multi-stage Docker build <40MB).

10. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a clean checkout, *when* docker compose up -d and cargo run execute, *then* /health/live and /health/ready return 200 OK verifying DB and Valkey connectivity.

  2. *Given* a PR introducing .unwrap() in backend/crates/domain or a TODO comment, *when* CI runs, *then* Gate 1 / Gate 6 fails automatically.

  3. *Given* flutter analyze --fatal-infos, *when* run across client/, *then* it exits 0 with zero warnings.

### TASK-002 — Unified Context Graph Schema v3.0 (41 Tables)

11. **ClickUp List:** Phase 0 — Foundation & CI Gates

12. **Custom Fields:** Task ID: TASK-002 | Layer: Backend Rust | Priority: Urgent | Depends On: TASK-001 | Golden Tests Required: false | Spec Docs: Doc 04, Doc 07

13. **Allowed PR Scope:** backend/migrations/, backend/.sqlx/, backend/crates/infrastructure/src/db/

14. **Source References:** [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 2 — All 41 Tables), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Sections 5, 6)

15. **Full Implementation Context:**

  1. Author clean, versioned, reversible SQLx migrations creating all 41 authoritative tables listed in Doc 07 Section 2 across Auth/Devices, Modules 1–6, AI Smart Memory, Laya feedback, Connectors, Universal MCP Hub, and Ambient Sensory Bus.

  2. Enable PostgreSQL extensions: pgcrypto, timescaledb, vector. Convert activity_sessions and biometric_samples into TimescaleDB hypertables.

  3. Enforce id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL with leading composite indexes on (user_id, ...), NUMERIC(18,4) on all monetary/metric fields, VECTOR(1024) with HNSW cosine indexes, and TSVECTOR GIN indexes on memory_facts and knowledge_chunks.

  4. Generate and commit offline .sqlx/ query metadata so CI Gate 2 (cargo sqlx prepare --check) passes without live prod DB access.

16. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a fresh TimescaleDB+pgvector Testcontainer, *when* sqlx migrate run executes, *then* all 41 tables, hypertables, HNSW vector indexes, and GIN FTS indexes create with zero errors.

  2. *Given* sqlx migrate revert, *when* executed down to baseline and re-applied, *then* down/up roundtrip succeeds cleanly.

  3. *Given* schema inspection tests, *then* zero FLOAT/DOUBLE columns exist on any financial table and all 41 tables enforce user_id NOT NULL.

### TASK-003 — Email+Password Auth (Argon2id/JWT), Account Deletion & WebSocket Hub

17. **ClickUp List:** Phase 0 — Foundation & CI Gates

18. **Custom Fields:** Task ID: TASK-003 | Layer: Backend Rust | Priority: Urgent | Depends On: TASK-002 | Golden Tests Required: false | Spec Docs: Doc 06, Doc 07

19. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/, client/packages/api_client/

20. **Source References:** [Doc 06](https://docs.google.com/document/d/19TAkPazP2R-vDf3ChlK2rDhryKDtkkNUGHhLretMkU4/edit) (Sections 2.4, 5.3), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 3.1)

21. **Full Implementation Context:**

  1. Implement first-party Email + Password auth (POST /api/v1/auth/register, /login, /refresh, /logout) using argon2 (Argon2id, OWASP params), Ed25519 JWT access tokens (15m), and rotating opaque refresh tokens (30d, hashed in refresh_tokens, reuse detection revokes family).

  2. Implement 6-digit password reset (POST /api/v1/auth/forgot-password, /reset-password) with pluggable EmailSender trait (Resend/Brevo free adapter + mock test adapter), 15m TTL, and Redis/Valkey rate limit (5 attempts/hr).

  3. Implement Apple Guideline 5.1.1(v) compliance endpoints: GET /api/v1/account/export (full JSON export) and DELETE /api/v1/account (cascading full data wipe).

  4. Implement Device Registration, Mac-to-iPhone 6-digit/QR Pairing, APNs a2 token registration, and authenticated WebSocket room hub (GET /api/v1/ws) scoped by user_id delivering JSON envelopes within 200ms.

  5. Export OpenAPI 3.1 via utoipa and auto-generate strongly-typed Dart client into client/packages/api_client/.

22. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a registered user, *when* logging in and refreshing, *then* old refresh token is revoked and reusing it invalidates the session.

  2. *Given* two WebSocket clients paired under the same user_id, *when* one broadcasts a laser.sync event, *then* the peer receives it in <200ms while a different user_id receives nothing.

  3. *Given* DELETE /api/v1/account, *when* called by an authenticated user, *then* all rows across user tables are purged and subsequent JWT calls return 401 RFC 7807 Problem Details.

### TASK-004 — Design Tokens (tokens.json), lifeos_ui Kit & Auth/Permissions Screens

23. **ClickUp List:** Phase 0 — Foundation & CI Gates

24. **Custom Fields:** Task ID: TASK-004 | Layer: Flutter UI | Priority: Urgent | Depends On: TASK-001, TASK-003 | Golden Tests Required: true | Spec Docs: Doc 01, Doc 06, Doc 07

25. **Allowed PR Scope:** packages/design-tokens/, client/packages/{lifeos_ui,native_bridge}/, client/apps/lifeos_app/lib/{core,features/auth,features/settings}/

26. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 3, 4, 7, 8), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Sections 3.2, 6.1, 6.5)

27. **Full Implementation Context:**

  1. Author canonical packages/design-tokens/tokens.json with exact Obsidian Sanctuary Dark (#0B0D12, #131722, #1B2130), Warm Paper Light (#F7F6F2, #FFFFFF), and all 6 semantic pillar colors (#F5B041, #2DD4BF, #34D399, #60A5FA, #F472B6, #A78BFA) + Tier 2/3 status colors. Generate LifeOSTokens for Flutter AND SwiftUI extensions.

  2. Build client/packages/lifeos_ui/ shared components: LifeCard, MomentumRing (RepaintBoundary), ObsidianShimmer (Loading state), EmptySanctuaryView, OfflineBanner, CalmErrorView, and tabular numeral styles. Configure app_en.arb + app_ar.arb RTL localization.

  3. Build First-Run Screens (Doc 07 Sec 6.1 & 6.5): Email+Password Login/Sign-Up, 6-digit Password Reset, Face ID/Touch ID Pigeon LocalAuthService toggle, Mac-to-iPhone QR/6-digit Pairing Sheet, Progressive OS Permission Pre-Prompt component (with Denied-State Recovery Banner), and Settings shell (Grace Mode switch, Export All Data, Delete Account).

  4. Configure Drift SQLCipher local offline cache + flutter_secure_storage Keychain JWT interceptor in Dio.

28. **Acceptance Criteria (Given / When / Then):**

  1. *Given* every screen built in this task, *when* Golden Tests run, *then* 3 variants (Obsidian Dark EN, Warm Paper Light EN, Obsidian Dark RTL AR) render with zero RenderFlex overflow at 1.3x text scale.

  2. *Given* static grep over client/, *then* zero hardcoded hex color literals exist outside generated LifeOSTokens.

### TASK-005 — Private iOS Signing, fastlane Internal TestFlight & App Store Readiness

29. **ClickUp List:** Phase 0 — Foundation & CI Gates

30. **Custom Fields:** Task ID: TASK-005 | Layer: Infra/CI | Priority: High | Depends On: TASK-001, TASK-004 | Golden Tests Required: false | Spec Docs: Doc 06

31. **Allowed PR Scope:** client/apps/lifeos_app/ios/, client/apps/lifeos_app/macos/, fastlane/, scripts/install-dev-ios.sh, .github/workflows/

32. **Source References:** [Doc 06](https://docs.google.com/document/d/19TAkPazP2R-vDf3ChlK2rDhryKDtkkNUGHhLretMkU4/edit) (Section 5 — Private iOS Installation & App Store Readiness)

33. **Full Implementation Context:**

  1. Configure PrivacyInfo.xcprivacy (declaring Required Reason APIs + HealthKit/Screen Time disclosures) and human-friendly Info.plist usage strings (NSHealthShareUsageDescription, NSHealthUpdateUsageDescription, NSLocationWhenInUseUsageDescription, NSPhotoLibraryUsageDescription, NSFaceIDUsageDescription).

  2. Configure com.apple.developer.family-controls.development entitlements for immediate Stage 1 local device installs and add scripts/install-dev-ios.sh using xcrun devicectl device install app for 1-command USB/Wi-Fi deploy to founder's iPhone.

  3. Add fastlane/Fastfile lane for Stage 2 **Private Internal TestFlight** OTA builds (App Store Connect API key auth, zero public listing) and macOS Developer ID + notarytool notarization lane.

  4. Add docs/apple-family-controls-manifest.md listing the exact main app + Screen Time extension bundle IDs (DeviceActivityMonitor, ShieldConfiguration, ShieldAction) for Apple's Distribution entitlement request.

34. **Acceptance Criteria (Given / When / Then):**

  1. *Given* fastlane ios validate_config, *when* executed in CI, *then* PrivacyInfo.xcprivacy, all Info.plist keys, and signing lanes validate cleanly with zero errors.

## PHASE 1 — MVP: Feel Every Day (8 Tasks)

### TASK-101 — 3-Stage Onboarding Excavation (API + Flutter Wizard)

35. **ClickUp List:** Phase 1 — MVP: Feel Every Day

36. **Custom Fields:** Task ID: TASK-101 | Layer: Full-Stack | Priority: Urgent | Depends On: TASK-003, TASK-004 | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02, Doc 07

37. **Allowed PR Scope:** backend/crates/*/identity/, client/packages/api_client/, client/apps/lifeos_app/lib/features/onboarding/

38. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 1), [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Section 5 Onboarding)

39. **Full Implementation Context:**

  1. Implement Rust Identity CRUD (/api/v1/identity/profile, /pillars, /goals) emitting identity.season_changed. Enforce Over-Constraint Protection in domain/ (rejecting weekly pillar floor hours exceeding audited discretionary hours).

  2. Build the distraction-free 3-stage Flutter Onboarding Wizard: Stage 1 (Anti-Vision narrative, 3-Year Vision across 7 pillars, Identity Statements), Stage 2 (Reality Audit: fixed job hours, health baseline, chronotype preset, non-negotiables), Stage 3 (Active Season, 1–3 Boss Fights, starter micro-habit Capacity Cap confirmation).

  3. Support automatic local Drift drafting so users can pause mid-wizard and resume cleanly across 72 hours.

40. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a user enters pillar floor targets totaling more than available discretionary hours, *when* submitting Stage 2, *then* domain validation returns RFC 7807 422 with exact hour deficit shown calmly in UI.

  2. *Given* a user quits mid-Stage 2 offline, *when* reopening the app, *then* draft answers restore from Drift and sync idempotently on completion.

  3. *Given* UI Golden Tests, *then* all 3 stages pass Dark EN, Light EN, and Dark RTL AR snapshots.

### TASK-102 — Astronomical Prayer Engine & Temporal Horizon Strip

41. **ClickUp List:** Phase 1 — MVP: Feel Every Day

42. **Custom Fields:** Task ID: TASK-102 | Layer: Full-Stack | Priority: Urgent | Depends On: TASK-004 | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02

43. **Allowed PR Scope:** backend/crates/domain/src/prayer/, client/packages/lifeos_ui/lib/widgets/temporal_horizon/, client/apps/lifeos_app/lib/features/spiritual/

44. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.2, Module 6.2), [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 3B, 5)

45. **Full Implementation Context:**

  1. Implement deterministic astronomical solar prayer calculation in pure Rust (domain/prayer) AND pure Dart (for 100% offline iPhone/Mac rendering) supporting regional standards: **Egyptian General Authority of Survey** (default for Egypt), ISNA, MWL, and Umm al-Qura—with Friday (Jumu'ah) and Ramadan schedule awareness.

  2. Build the Flutter TemporalHorizonStrip widget (wrapped in RepaintBoundary) slicing the waking day across Fajr -> Dhuhr -> Asr -> Maghrib -> Isha -> Sleep with Sanctuary Teal (#2DD4BF) anchors, glowing "You are here" dot, and tabular remaining-awake-hours countdown.

46. **Acceptance Criteria (Given / When / Then):**

  1. *Given* coordinates for Cairo/Damietta, Egypt on 2026-12-12, *when* calculating prayer times in both Rust and Dart, *then* all 5 times match official Egyptian General Authority benchmarks within +-1 minute and agree between Rust and Dart.

  2. *Given* Golden Tests on TemporalHorizonStrip, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### TASK-103A — Daily Highlight, Rituals & Memory Strip API (Backend Rust)

47. **ClickUp List:** Phase 1 — MVP: Feel Every Day

48. **Custom Fields:** Task ID: TASK-103A | Layer: Backend Rust | Priority: Urgent | Depends On: TASK-101, TASK-102 | Golden Tests Required: false | Spec Docs: Doc 02, Doc 07

49. **Allowed PR Scope:** backend/crates/*/time_focus/, client/packages/api_client/

50. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.2), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Sections 2, 3)

51. **Full Implementation Context:**

  1. Implement REST endpoints for Daily Highlights (POST/PATCH /api/v1/highlights/today, enforcing 1 active Highlight per date, emitting highlight.locked and highlight.completed), Evening Memory Anchors (POST /api/v1/memory-anchors, GET /api/v1/memory-anchors?range=week|month), and Cloudflare R2 presigned upload URLs for optional daily Memory Strip photos.

  2. Support offline idempotent writes (Idempotency-Key / client_event_id) and optimistic version LWW conflict handling (409 Conflict with latest server payload).

52. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a user locks a Highlight with category = satisfaction, *when* completing Evening Shutdown with 1 sentence + energy/focus ratings (1–5), *then* memory_anchors persists cleanly and weekly filmstrip endpoint returns 7 ordered day slots.

  2. *Given* a replayed offline POST /api/v1/memory-anchors with identical Idempotency-Key, *then* no duplicate row is created.

### TASK-103B — Today Home, Morning Ritual, Evening Memory Strip & Filmstrip (Flutter UI)

53. **ClickUp List:** Phase 1 — MVP: Feel Every Day

54. **Custom Fields:** Task ID: TASK-103B | Layer: Flutter UI | Priority: Urgent | Depends On: TASK-103A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02

55. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/{today,rituals,memory_filmstrip}/

56. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 5, 8), [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.2)

57. **Full Implementation Context:**

  1. Build the 4-tab Navigation Shell (Today, Horizon, Pulse, Future Self) + Quick-Capture FAB.

  2. Build **Today Home** strictly honoring the **4-Card Above-the-Fold Cap**: (1) TemporalHorizonStrip, (2) Dawn Gold Hero Card (Today's Highlight + single primary Enter Laser Mode CTA in thumb zone), (3) Collapsible Pending Triage Banner, (4) Compact Micro-Habits/Spiritual pills + Next Up items.

  3. Build the 90-second **Morning Highlight Ritual** modal, 60-second **Evening Shutdown & Memory Anchor** modal (sentence + optional photo picker + 1–5 Energy/Focus sliders), and horizontal **Weekly Memory Filmstrip**.

  4. Implement all 5 required states (Loading shimmer, Empty, Populated, Offline/Cached, Error) with iOS haptics and Drift offline caching.

58. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Today Home widget tests, *then* top-level card count is strictly <= 4 and at most 1 primary #F5B041 CTA is visible per viewport.

  2. *Given* Golden Tests across Today Home, Morning Ritual, Evening Shutdown, and Filmstrip, *then* Dark EN, Light EN, and Dark RTL AR variants pass with zero overflow.

### TASK-104 — iOS Lock Screen Widgets & Dynamic Island Live Activities

59. **ClickUp List:** Phase 1 — MVP: Feel Every Day

60. **Custom Fields:** Task ID: TASK-104 | Layer: Native Swift/Pigeon | Priority: High | Depends On: TASK-103B | Golden Tests Required: false | Spec Docs: Doc 01, Doc 02, Doc 06, Doc 07

61. **Allowed PR Scope:** client/packages/native_bridge/, client/apps/lifeos_app/ios/LifeOSWidgets/, client/apps/lifeos_app/lib/features/today/

62. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Section 5 Lock Screen/Dynamic Island), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 3.2 WidgetLiveActivityService)

63. **Full Implementation Context:**

  1. Implement Pigeon WidgetLiveActivityService writing shared JSON snapshots into the iOS App Group container and triggering WidgetCenter.shared.reloadAllTimelines().

  2. Build thin SwiftUI WidgetKit widgets consuming generated Swift LifeOSTokens: Circular Lock Screen widget (Day Remaining % ring + next prayer countdown) and Rectangular Lock Screen widget (Today's Highlight title + status).

  3. Build ActivityKit Dynamic Island & Lock Screen Live Activity for active Laser Mode (Dawn Gold countdown bar + "Protecting Focus" + Pause/Complete AppIntents).

64. **Acceptance Criteria (Given / When / Then):**

  1. *Given* xcodebuild strict concurrency check on the Widget extension target, *then* it compiles with zero warnings.

  2. *Given* calling startLaserLiveActivity from Flutter, *then* snapshot writes to App Group and updates Live Activity state deterministically.

### TASK-105 — iOS Screen Time Focus Shield & Emergency Pass

65. **ClickUp List:** Phase 1 — MVP: Feel Every Day

66. **Custom Fields:** Task ID: TASK-105 | Layer: Native Swift/Pigeon | Priority: Urgent | Depends On: TASK-103B | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02, Doc 06, Doc 07

67. **Allowed PR Scope:** client/packages/native_bridge/, client/apps/lifeos_app/ios/FocusShieldExtensions/, client/apps/lifeos_app/lib/features/focus_shield/

68. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Modules 2.2, 2.3), [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Section 5 Focus Shield), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 3.2)

69. **Full Implementation Context:**

  1. Implement Pigeon FocusShieldService (clean Android-ready abstraction) backed on iOS by Swift FamilyControls (.individual authorization), DeviceActivity, and ManagedSettings.

  2. Build SwiftUI ShieldConfigurationExtension & ShieldActionExtension rendering the frosted Obsidian Shield quoting Today's Highlight, remaining focus time, and the Pattern Interrupt question (*"Does opening this move you toward your 3-Year Vision?"*).

  3. Implement Laser Mode bypass channels (Doc 02 Sec 2.3): 180-second Thermal Delay, Intentionality Friction statement, and Emergency 5-Minute Pass requiring reason category (Family, Urgent Work, Financial, Boredom/Bypass) logged to laser_sessions.bypass_logs.

70. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Laser Mode starts on iOS, *when* applyShield is invoked, *then* selected ApplicationToken/WebDomainToken sets are shielded via ManagedSettingsStore.

  2. *Given* user requests Emergency 5-Min Pass, *when* selecting a reason, *then* shield clears for 300s, auto-reapplies on expiry, and logs the bypass event to the backend.

### TASK-106 — macOS Menu Bar Companion & Passive Telemetry Daemon

71. **ClickUp List:** Phase 1 — MVP: Feel Every Day

72. **Custom Fields:** Task ID: TASK-106 | Layer: Native Swift/Flutter | Priority: Urgent | Depends On: TASK-003, TASK-004, TASK-103A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02, Doc 06, Doc 07

73. **Allowed PR Scope:** client/packages/native_bridge/, client/apps/lifeos_app/macos/, client/apps/lifeos_app/lib/features/macos_menubar/, backend/crates/*/time_focus/

74. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Section 6A), [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.2 macOS Daemon), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 3.2 MacTelemetryService)

75. **Full Implementation Context:**

  1. Build thin native Swift macOS LaunchAgent (<25MB RAM, <1% CPU) polling NSWorkspace frontmost app + Accessibility window title + active browser domain (Safari, Chrome, Brave, Arc) every 5 seconds. Zero screenshots, zero keystrokes; strip sensitive URL query params locally; pause accumulation after 120s idle (CGEventSourceSecondsSinceLastEventType).

  2. Buffer 1-minute aggregated activity blocks in local SQLite offline and flush idempotently (client_event_id) to Rust POST /api/v1/telemetry/sessions/batch.

  3. Build macOS MenuBarExtra pill ([Gold Dot] 42m · Highlight or [Teal Dot] Asr in 28m) opening a 380x520px Flutter Popover with Laser toggle, live focus breakdown, and global hotkey Cmd+Shift+Space quick capture.

76. **Acceptance Criteria (Given / When / Then):**

  1. *Given* the Mac daemon runs offline for 10 minutes, *when* network restores, *then* all aggregated sessions sync to TimescaleDB activity_sessions with zero duplicates and zero query-string secrets stored.

  2. *Given* Golden Tests on the Menu Bar Popover, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### TASK-107 — Cross-Device Laser Sync (<2s) & macOS Drift Interceptor

77. **ClickUp List:** Phase 1 — MVP: Feel Every Day

78. **Custom Fields:** Task ID: TASK-107 | Layer: Full-Stack | Priority: Urgent | Depends On: TASK-105, TASK-106 | Golden Tests Required: true | Spec Docs: Doc 02, Doc 04, Doc 07

79. **Allowed PR Scope:** backend/crates/*/time_focus/, client/apps/lifeos_app/macos/, client/apps/lifeos_app/lib/features/focus_shield/

80. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Modules 2.2, 6.2), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 7 Matrix)

81. **Full Implementation Context:**

  1. Wire Rust WebSocket + APNs silent push (a2) so starting, pausing, or completing Laser Mode on Mac engages/releases iOS FocusShieldService in <2,000ms (and vice versa).

  2. Implement macOS floating translucent **Drift Interceptor Banner** (triggered when telemetry logs >=10m on drift domains while Highlight is incomplete, displaying user's Anti-Vision + 1-click Close Tab & Resume Highlight) plus local domain shielding during Strict Laser Mode.

  3. Wire **Prayer Auto-Pause**: optionally pauses active Laser timer cleanly at Adhan for up to 20 minutes without docking Focus Score.

82. **Acceptance Criteria (Given / When / Then):**

  1. *Given* paired Mac and iOS clients connected to WebSocket hub, *when* POST /api/v1/laser/start fires from Mac, *then* iOS receives laser.sync and applies shield in <2s.

  2. *Given* Adhan triggers while Laser Mode is active with auto-pause enabled, *then* timer pauses cleanly and resumes without recording a bypass penalty.

## PHASE 2 — Laya System 1, Egypt Finance & ClickUp (7 Tasks)

### TASK-201 — Local Laya System 1 Service & Typed Rust Client

83. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

84. **Custom Fields:** Task ID: TASK-201 | Layer: AI/Laya | Priority: Urgent | Depends On: TASK-001, TASK-002 | Golden Tests Required: false | Spec Docs: Doc 04, Doc 07

85. **Allowed PR Scope:** services/laya-service/, backend/crates/infrastructure/src/laya/, backend/crates/application/src/laya/

86. **Source References:** [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 2 — Schemas #1–#5 & Cold-Start Rule)

87. **Full Implementation Context:**

  1. Containerize laya-multilingual (mmBERT-base, laya[serve] HTTP/Unix-socket service protected by LAYA_API_KEY) alongside a strongly-typed Rust LayaClient with circuit breaker and timeout (500ms).

  2. Implement all 5 typed Laya decision schemas from Doc 04 Sec 2.2: #1 Finance Triage + Asset Linkage, #2 macOS Screen Telemetry, #3 Notification/Health Urgency, #4 Egyptian Market Listing Sanitizer, #5 Ambient Utterance Gatekeeper.

  3. Enforce **Conformal Routing** (route == "auto" vs "review" — never raw confidence thresholds) and the **Days 1–14 Cold-Start Rule** (force conservative "review" routing until >=150 rows accumulate in laya_feedback_samples).

88. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a batch-size-1 classification call, *when* laya-service evaluates an Arabic/English payload, *then* it responds in <150ms returning typed choice/score/noul + conformal route.

  2. *Given* <150 feedback rows for a user, *when* an ambiguous transaction arrives, *then* Rust client forces route = "review" and logs user confirmation into laya_feedback_samples.

### TASK-202 — 4-Tier Notification Orchestrator (apalis + APNs a2)

89. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

90. **Custom Fields:** Task ID: TASK-202 | Layer: Backend Rust | Priority: High | Depends On: TASK-102, TASK-201 | Golden Tests Required: false | Spec Docs: Doc 04, Doc 07

91. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure}/notifications/

92. **Source References:** [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 8 — 4-Tier Interruption Protocol)

93. **Full Implementation Context:**

  1. Build the event-driven apalis Notification Orchestrator consuming domain events from Redis/Valkey Streams and routing them through Tier 0 (Silent Log), Tier 1 (Scheduled Morning/Evening Digest), Tier 2 (Gentle Nudge), and Tier 3 (Urgent Time-Sensitive Interrupt).

  2. Dispatch iOS/macOS pushes directly via Rust APNs HTTP/2 (a2 crate — $0 SaaS cost).

  3. Enforce **Laser Mode Queueing** (hold non-drift, non-prayer Tier 2 alerts until Laser ends), **Sleep Quiet Hours**, **12-min Pre-Prayer Heads-Up**, and **Anti-Nagging Guardrails** (max 3 non-transactional, non-prayer Tier 2 nudges/day; 2 consecutive dismissals double cooldown: 4h -> 24h -> 72h).

94. **Acceptance Criteria (Given / When / Then):**

  1. *Given* 3 Tier 2 non-transactional nudges already sent today, *when* a 4th Tier 2 nudge arrives, *then* it is automatically demoted to Tier 1 Evening Digest.

  2. *Given* Laser Mode is active, *when* a Tier 3 Health Anomaly arrives, *then* it bypasses quiet queue immediately; *when* a Tier 2 relative reminder arrives, *then* it queues and delivers upon Laser end.

### TASK-203A — Multi-Wallet Exact Decimal Ledger & Egyptian SMS Parser

95. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

96. **Custom Fields:** Task ID: TASK-203A | Layer: Backend Rust | Priority: Urgent | Depends On: TASK-201 | Golden Tests Required: false | Spec Docs: Doc 03, Doc 04, Doc 07

97. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/finance/, client/packages/api_client/

98. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 4.1–4.4), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 4.1 — 10 Egyptian SMS Fixtures)

99. **Full Implementation Context:**

  1. Implement multi-currency accounts (EGP, USD, EUR, SAR) and double-entry transactions strictly using rust_decimal::Decimal and PostgreSQL NUMERIC(18,4) (zero floats).

  2. Implement 5-bucket intent taxonomy (essential_need, business_investment, self_growth, charity_family, lifestyle_want), Debt/IOU isolation, recurring income/bill scheduler (72h pre-charge alerts), and **Internal Transfer Deduplication** (linking Bank <-> Vodafone Cash/InstaPay pairs within 10m via transfer_pair_id with 0 net spend impact).

  3. Build deterministic Rust Regex + Laya Multilingual fallback parser for Egyptian Banks (Banque Misr, CIB, NBE, QNB), InstaPay, and Vodafone Cash (Arabic + English), plus natural language quick-add ("50 taxi cash"), emitting transaction.captured and subscription.detected.

100. **Acceptance Criteria (Given / When / Then):**

  1. *Given* all **10 canonical Egyptian SMS fixtures in Doc 07 Section 4.1**, *when* run through unit/integration tests, *then* extraction achieves **100% accuracy** on direction, exact Decimal amount, currency, merchant/counterparty, and self-transfer deduplication.

  2. *Given* duplicate POST /api/v1/finance/capture with same Idempotency-Key, *then* balance adjusts exactly once.

### TASK-204A — iOS Apple Pay & SMS Shortcuts AppIntents

101. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

102. **Custom Fields:** Task ID: TASK-204A | Layer: Native Swift/Pigeon | Priority: High | Depends On: TASK-202, TASK-203A | Golden Tests Required: false | Spec Docs: Doc 03, Doc 06, Doc 07

103. **Allowed PR Scope:** client/packages/native_bridge/, client/apps/lifeos_app/ios/FinanceIntents/

104. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 4.2), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 3.2 FinanceCaptureService)

105. **Full Implementation Context:**

  1. Expose Swift AppIntents (CaptureWalletTransactionIntent, CaptureBankSmsIntent) bridged via Pigeon FinanceCaptureService (interface ready for future Android NotificationListenerService).

  2. Handle iOS Personal Automations for Apple Pay NFC tap-to-pay (Merchant, Amount, Card, Timestamp) and incoming Bank/InstaPay/Vodafone Cash SMS (raw text + sender), generating deterministic Idempotency-Key, posting immediately to Rust /api/v1/finance/capture (or queuing offline in App Group SQLite), and triggering interactive 1-tap Confirm/Edit notification when Laya returns route = "review".

  3. Bundle downloadable .shortcut template configurations for Banque Misr, CIB, NBE, InstaPay, and Vodafone Cash.

106. **Acceptance Criteria (Given / When / Then):**

  1. *Given* invoking CaptureBankSmsIntent with an Arabic InstaPay SMS, *when* online or offline, *then* payload reaches Rust API idempotently and returns parsed triage card data in <1s.

### TASK-204B — Copilot Finance Triage Sheet, Dashboard & Shortcuts Setup Wizard (Flutter UI)

107. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

108. **Custom Fields:** Task ID: TASK-204B | Layer: Flutter UI | Priority: High | Depends On: TASK-204A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 03, Doc 07

109. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/finance/

110. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 5, 8), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 6.2 Shortcuts Wizard)

111. **Full Implementation Context:**

  1. Build the Copilot-Money-style swipeable **Finance Triage Bottom Sheet** displaying parsed amount (tabular numerals), source wallet, Arabic/English merchant/counterparty, Laya predicted intent bucket pill, impulse warning pill (if flagged), optional 1-line note, and bottom thumb-zone Confirm CTA (writing confirmed label to Laya feedback endpoint).

  2. Build the **Finance Deep View** (multi-wallet cards, 5-bucket intent ring chart in Ledger Cobalt #60A5FA & pillar colors, Monthly Cashflow vs. Business Runway bar, recurring bills, transaction search, quick manual entry).

  3. Build the **Guided iOS Shortcuts Setup Wizard** (Doc 07 Sec 6.2) with step-by-step instructions, 1-tap .shortcut downloads, and the live **"Test SMS Parser" Sandbox Box**.

112. **Acceptance Criteria (Given / When / Then):**

  1. *Given* user pastes an Arabic Vodafone Cash SMS into the Test Sandbox, *when* tapping Test, *then* exact parsed EGP amount, wallet, and predicted bucket render cleanly with RTL safety.

  2. *Given* Golden Tests on Triage Sheet, Finance Dashboard, and Setup Wizard, *then* Dark EN, Light EN, and Dark RTL AR pass with zero overflow.

### TASK-205A — Extensible ConnectorAdapter SDK & Multi-Workspace ClickUp Sync

113. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

114. **Custom Fields:** Task ID: TASK-205A | Layer: Backend Rust | Priority: High | Depends On: TASK-002, TASK-103A | Golden Tests Required: false | Spec Docs: Doc 03, Doc 07

115. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/connectors/

116. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (External Integrations Sections 1–2), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Sections 2, 3)

117. **Full Implementation Context:**

  1. Define strongly-typed Rust async ConnectorAdapter trait (authenticate, register_webhook, pull_deltas, push_mutations) with AES-256-GCM encrypted OAuth/token vault, rate-limit budgets, and apalis sync workers.

  2. Implement **Multi-Workspace ClickUp Connector** allowing N independent ClickUp accounts simultaneously (e.g., Work tagged career_income vs. Private Venture tagged business_mission) with bi-directional task status & focus-time sync into external_tasks, emitting task.synced.

118. **Acceptance Criteria (Given / When / Then):**

  1. *Given* two connected ClickUp workspaces (Work & Private), *when* webhook/delta sync runs, *then* tasks ingest with isolated workspace_tag and pillar_key without cross-contamination, and completing a task in LifeOS pushes status back to the exact source workspace.

### TASK-205B — Two-Way Calendar Sync (Google Calendar API + Apple EventKit Pigeon)

119. **ClickUp List:** Phase 2 — Laya System 1, Egypt Finance & ClickUp

120. **Custom Fields:** Task ID: TASK-205B | Layer: Full-Stack | Priority: High | Depends On: TASK-205A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02, Doc 03, Doc 07

121. **Allowed PR Scope:** backend/crates/*/connectors/calendar/, client/packages/native_bridge/, client/apps/lifeos_app/ios/CalendarBridge/, client/apps/lifeos_app/lib/features/horizon/

122. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.4 Calendar Write & Safety), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 3.2 CalendarWriteService)

123. **Full Implementation Context:**

  1. Implement Google Calendar OAuth connector (secondary connector — does NOT trigger Apple Guideline 4.8) supporting freebusy.query, events.insert, events.patch, events.delete.

  2. Implement Swift EventKit (EKEventStore) bridged via Pigeon CalendarWriteService.

  3. Enforce **Ownership Guardrail**: every LifeOS-created event stores an idempotent lifeos_event_id metadata tag; LifeOS refuses to mutate or delete external non-LifeOS events without explicit user approval.

  4. Build Flutter **Horizon Tab** calendar & ClickUp unified timeline view (showing Prayer anchors, external busy blocks, Highlight, and Work vs. Private ClickUp queues) with 3-variant Golden Tests.

124. **Acceptance Criteria (Given / When / Then):**

  1. *Given* an external coworker meeting without lifeos_event_id, *when* automated cleanup attempts mutation, *then* the guardrail rejects it with 403.

  2. *Given* Horizon Tab Golden Tests, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

## PHASE 3 — Health, Energy & Gradual Habits (4 Tasks)

### TASK-301 — Apple HealthKit Observer & Custom Wearable Webhook SDK

125. **ClickUp List:** Phase 3 — Health, Energy & Gradual Habits

126. **Custom Fields:** Task ID: TASK-301 | Layer: Full-Stack | Priority: High | Depends On: TASK-003 | Golden Tests Required: false | Spec Docs: Doc 03, Doc 06, Doc 07

127. **Allowed PR Scope:** backend/crates/*/health_habits/, client/packages/native_bridge/, client/apps/lifeos_app/ios/HealthBridge/, client/packages/api_client/

128. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 3.2), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Sections 2, 3.2 BiometricHealthService)

129. **Full Implementation Context:**

  1. Implement Swift HealthKit background observer (HKObserverQuery) reading Sleep Stages (Core/Deep/REM/Awake), RHR, HRV (SDNN/RMSSD), Steps, Active Energy, Workouts, Body Mass, and SpO2, bridged via Pigeon BiometricHealthService (abstracted for future Android Google Health Connect).

  2. Implement Rust authenticated ingestion endpoints: POST /api/v1/integrations/biometrics/ingest (idempotent via client_event_id into TimescaleDB biometric_samples, supporting DIY/custom bands & CoreBluetooth adapters) and CRUD /api/v1/health/conditions (storing chronic/temporary medical conditions and safety constraint rules).

  3. Emit biometric.synced on every batch insert.

130. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a valid Bearer token and custom ring payload posted to /api/v1/integrations/biometrics/ingest, *when* received twice with identical client_event_id, *then* exactly 1 TimescaleDB row persists in <250ms and biometric.synced emits once.

  2. *Given* an active knee-injury record in health_conditions, *when* fetched by System 2 constraints, *then* safety rules return structured contraindications (no_high_impact_running).

### TASK-302 — Daily Energy Readiness Engine (Cold-Start & Zero-Wearable) & Urgent Alerts

131. **ClickUp List:** Phase 3 — Health, Energy & Gradual Habits

132. **Custom Fields:** Task ID: TASK-302 | Layer: Backend Rust | Priority: High | Depends On: TASK-202, TASK-301 | Golden Tests Required: false | Spec Docs: Doc 03, Doc 04, Doc 07

133. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure}/health_habits/

134. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 3.2 Daily Energy Readiness Engine), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Sections 2.2 Schema #3, 7 Matrix)

135. **Full Implementation Context:**

  1. Implement pure Rust domain/ 7-day rolling Gaussian Readiness Calculator (0–100): Sleep Duration (35%), Sleep Timing/Architecture (20%), log-RMSSD HRV ratio (25%), RHR deviation (10%), Subjective Check-In (10%).

  2. Implement **Days 1–6 Baseline Calibration** (Sleep 70% + Subjective 30%, is_calibrating = true) AND **Zero-Wearable Fallback Mode** (100% functional using Morning Subjective Energy Slider 1–5 + optional manual sleep hours).

  3. Connect biometric deltas to Laya Schema #3 (score 0..3): flag 2+ nights under 5h sleep, RHR spike +10 bpm above baseline, or missed critical medication as Tier 3 Urgent Interrupt (biometric.anomaly), and scale Morning Highlight duration down (e.g., 90m -> 45m) when Readiness <55.

136. **Acceptance Criteria (Given / When / Then):**

  1. *Given* 0 wearable samples and subjective slider = 4/5, *when* readiness runs, *then* score computes without error and marks is_calibrating = true.

  2. *Given* 2 consecutive nights with <5h sleep and RHR +12 bpm over 7-day baseline, *then* biometric.anomaly fires Tier 3 notification and Morning Highlight scales down automatically.

### TASK-303A — Gradual Habit Engine (Capacity Cap, Tiny Scaling & Momentum)

137. **ClickUp List:** Phase 3 — Health, Energy & Gradual Habits

138. **Custom Fields:** Task ID: TASK-303A | Layer: Backend Rust | Priority: High | Depends On: TASK-103A, TASK-302 | Golden Tests Required: false | Spec Docs: Doc 03, Doc 07

139. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/health_habits/, client/packages/api_client/

140. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 3.3 Gradual Habit Engine)

141. **Full Implementation Context:**

  1. Implement pure Rust domain/ BJ Fogg Tiny-Habit Engine (anchor_event, seed_action, target_action) with strict **Capacity Cap = max 2 active Building habits** (seed/sprout/rooted). Attempting to activate a 3rd while existing ones have <80% stability routes it to incubator with unlock explanation.

  2. Implement 3-stage auto-progression (Seed -> Sprout +25–50% volume once 14-day consistency >80% -> Rooted -> Maintenance, freeing a Capacity Cap slot).

  3. Implement **21-Day Exponential Momentum Score (0–100%)** replacing brittle streaks (single miss drops ~7%, never resets to 0; Grace/Sick mode logs status = grace preserving momentum; 2 consecutive misses emit habit.missed_consecutive triggering a friction audit / micro-downgrade prompt).

142. **Acceptance Criteria (Given / When / Then):**

  1. *Given* 2 active seed habits at 65% stability, *when* user adds a 3rd habit, *then* API places it in stage = incubator rather than activating a 3rd concurrent building slot.

  2. *Given* a habit at 88% momentum, *when* 1 day is missed, *then* momentum drops gently (~81%) and never resets to 0; *when* 2 consecutive days are missed, *then* habit.missed_consecutive emits.

### TASK-303B — Health Readiness, Medical Conditions & Gradual Habits UI (Flutter)

143. **ClickUp List:** Phase 3 — Health, Energy & Gradual Habits

144. **Custom Fields:** Task ID: TASK-303B | Layer: Flutter UI | Priority: High | Depends On: TASK-303A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 03

145. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/health_habits/

146. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 3B, 5 Health & Habits View, 8), [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 3)

147. **Full Implementation Context:**

  1. Build the **Health & Habits Deep View** accessible from Pulse Tab using Vitality Emerald (#34D399): Daily Energy Readiness Ring (RepaintBoundary, showing Calibrating Day X/7 or manual slider when no wearable connected), Sleep/HRV trend sparklines, Active Building Habits (2/2 Capacity indicator + 66-day Seed/Sprout/Rooted ladder + Momentum Rings), Habit Incubator Queue, Medical Conditions & Safety Constraints editor (with mandatory non-diagnostic wellness disclaimer for Apple Review), and Connected Wearable / DIY Webhook status card.

148. **Acceptance Criteria (Given / When / Then):**

  1. *Given* all 5 states (Loading shimmer, Empty, Populated, Offline, Error), *when* Golden Tests run, *then* Dark EN, Light EN, and Dark RTL AR snapshots pass with zero overflow.

## PHASE 4 — Core AI Brain (Memory, Priority, System 2, War Room) (7 Tasks)

### TASK-401 — Spiritual Analytics, Zakat Hawl & Relatives Cadence Module

149. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

150. **Custom Fields:** Task ID: TASK-401 | Layer: Full-Stack | Priority: High | Depends On: TASK-102, TASK-203A, TASK-303A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02, Doc 07

151. **Allowed PR Scope:** backend/crates/*/spiritual_relations/, client/packages/api_client/, client/apps/lifeos_app/lib/features/spiritual_relations/

152. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 6), [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Section 5 Deen & Relations View)

153. **Full Implementation Context:**

  1. Implement Rust prayer logging (congregation, ontime, late, missed) with non-judgmental analytics correlating late bedtimes (>01:00) with missed Fajr, Quran/Adhkar tiny-habit presets, and **Zakat Lunar Hawl Calculator** reading exact rust_decimal liquid zakatable assets from Module 4 Finance.

  2. Implement **Relatives Circle Cadence (Silat al-Rahim)** across rings (household, close_kin, extended_kin, mentors, professional_network), AES-256 encrypted care notes, 1-tap interaction logging (visit, call, message, gift), and Floor Guard monitoring emitting relationship.floor_dipped when first-degree/inner ties go overdue.

  3. Build Flutter **Deen & Relations Deep View** (Sanctuary Teal #2DD4BF + Warm Rose #F472B6 cadence badges) with 3-variant Golden Tests.

154. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a close_kin contact with 7-day cadence last contacted 10 days ago, *when* daily floor check runs, *then* current_floor_status becomes breached and relationship.floor_dipped emits.

  2. *Given* Golden Tests on Deen & Relations view, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### TASK-402A — Knowledge, Active Subscriptions & 4-Tier Acquisition Engine (Backend Rust)

155. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

156. **Custom Fields:** Task ID: TASK-402A | Layer: Backend Rust | Priority: High | Depends On: TASK-101, TASK-205A, TASK-303A | Golden Tests Required: false | Spec Docs: Doc 03, Doc 04, Doc 07

157. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/knowledge/, client/packages/api_client/

158. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Module 5, External Integrations Sec 3 SearchProvider), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 3.3)

159. **Full Implementation Context:**

  1. Implement Owned Resources CRUD (books, courses, playlists, articles, skills) ranked by Goal Relevance Score against the Active Season, plus **Read/Watch-to-Action Experiment Converter** turning finished chapters into a 7-day experiment, Module 3 micro-habit, or Private ClickUp task (TASK-205A).

  2. Implement **Active Subscriptions Intelligence**: auto-syncs subscription.detected events from Module 4 Finance (almentor.net, Coursera, Udemy, Chess.com, OpenCode Go, etc.), runs an async apalis **Subscription Catalog Research Job** via the pluggable Rust SearchProvider trait (**Brave Search API** structural ZDR default + **SearXNG** $0 fallback, strictly PII-stripped), and indexes included courses into subscription_catalog_items.

  3. Implement the **4-Tier Value-First Acquisition Waterfall** (POST /api/v1/knowledge/acquire-research): Tier 1 Owned RAG -> Tier 2 Active Subscriptions (0 EGP) -> Tier 3 Free Alternatives Web Search -> Tier 4 Cheapest Quality Regional Paid Option + Module 4 remaining Self-Growth/Business budget check.

  4. Implement **5-Day Pre-Renewal Unused Subscription Audit** cross-referencing Module 2 telemetry (last_30d_usage_min) and emitting subscription.unused_warning.

160. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a user owns *The Lean Startup* and has an active almentor.net subscription containing a Persuasion course, *when* querying how to learn persuasion/pricing, *then* waterfall resolves at Tier 1/Tier 2 and NEVER recommends buying a duplicate paid course first.

  2. *Given* a subscription renewing in 5 days with 0 usage minutes in 30 days, *then* subscription.unused_warning triggers with annual savings math.

### TASK-402B — Knowledge Library, Subscriptions & Acquisition ROI UI (Flutter)

161. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

162. **Custom Fields:** Task ID: TASK-402B | Layer: Flutter UI | Priority: Medium | Depends On: TASK-402A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 03, Doc 07

163. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/knowledge/

164. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 3B, 5, 8), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 6.3 Knowledge/Subscriptions 3-Tab UI)

165. **Full Implementation Context:**

  1. Build the Insight Violet (#A78BFA) **Knowledge Library View** with 3 clean sub-tabs specified in Doc 07 Sec 6.3:

    1. **Owned:** Books/courses/skills sorted by Goal Relevance Score, quick intake (ISBN/URL/manual), and 1-tap Convert to Experiment / ClickUp Task.

    2. **Active Subscriptions:** Synced platforms, indexed included-courses badge, 30-day usage meter, and **5-Day Renewal Audit Card**.

    3. **Value Search:** Interactive search displaying the **4-Tier Acquisition ROI Card** (Owned -> Active Sub -> Best Free Alternative -> Best-Price Paid Option + Module 4 remaining budget indicator).

166. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Golden Tests across all 3 sub-tabs and the 4-Tier ROI Card, *then* Dark EN, Light EN, and Dark RTL AR pass with zero overflow.

### TASK-403 — Constrained Utility Priority Formula (Pure Rust domain/ Crate)

167. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

168. **Custom Fields:** Task ID: TASK-403 | Layer: Backend Rust | Priority: Urgent | Depends On: TASK-302, TASK-401, TASK-402A | Golden Tests Required: false | Spec Docs: Doc 04, Doc 07

169. **Allowed PR Scope:** backend/crates/domain/src/priority/, backend/crates/application/src/priority/

170. **Source References:** [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 4 — Constrained Utility Priority Engine), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 4.3 Priority Fixtures)

171. **Full Implementation Context:**

  1. Implement the deterministic priority engine inside pure zero-IO backend/crates/domain/src/priority/: PriorityScore(action) = (W_season * GoalImpact(action)) + SUM_over_pillars(DeficitPenalty(pillar) * PillarSupport(action, pillar)) - FrictionCost(action, EnergyReadiness).

  2. Enforce exponential DeficitPenalty scaling (0.0 green -> 0.5 amber -> 1.5 threatened -> 3.0 breached) for core Floor Guard pillars (deen, health_energy, family_relations, career_income) and biological FrictionCost scaling when EnergyReadiness < 55.

  3. Return transparent, explainable score breakdowns so System 2 and UI can show *why* each item was ranked #1.

172. **Acceptance Criteria (Given / When / Then):**

  1. *Given* **100% unit test coverage** over domain/src/priority/ including all 3 canonical fixtures in Doc 07 Section 4.3 (Case A Green Floors -> Business wins; Case B Relational Breach -> Family call overrides Business admin; Case C Low Readiness 42% -> heavy rewrite deferred below walk/admin), *then* all assertions pass deterministically.

### TASK-406 — 3-Tier Bi-Temporal Hybrid AI Memory Engine (Mini-RAG) + Inspector UI

173. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

174. **Custom Fields:** Task ID: TASK-406 | Layer: Full-Stack | Priority: Urgent | Depends On: TASK-002, TASK-201, TASK-402A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 04, Doc 07

175. **Allowed PR Scope:** services/laya-service/, backend/crates/*/memory/, client/packages/api_client/, client/apps/lifeos_app/lib/features/settings/memory_inspector/

176. **Source References:** [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 5 — 3-Tier Bi-Temporal Hybrid AI Memory), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Sections 2, 6.5 AI Memory Inspector)

177. **Full Implementation Context:**

  1. Deploy local **1024-dim** Qwen3-Embedding-0.6B / BGE-M3 ONNX embedding worker ($0 API cost, Egyptian Arabic + English, zero cloud leakage).

  2. Build the native Rust 3-Tier Bi-Temporal Smart Memory Engine on PostgreSQL 16:

*Tier 1:* Core Persona Working Memory Block (memory_core_blocks, pinned <=800 tokens).

*Tier 2:* Bi-Temporal memory_facts & memory_edges (valid_from, valid_until, superseded_by) + multimodal provenance (source_modality, source_device_id, participants[], raw_media_purged_at). Default queries filter valid_until IS NULL.

*Tier 3:* Episodic Archive (memory_episodes) & knowledge_chunks.

  3. Implement Hybrid Retrieval combining pgvector HNSW + PostgreSQL tsvector GIN via **Reciprocal Rank Fusion (RRF)** weighted by importance & recency decay, plus the deterministic **5,500-token Context Assembler** (800 Core + 1200 Module Snapshot + 2000 Hybrid Facts + 1500 Recent Turns).

  4. Implement nightly off-peak apalis **Sleep-Time Consolidation** (ADD, UPDATE/SUPERSEDE, REINFORCE, NOOP) + 14-day transcript compression.

  5. Build Flutter **AI Memory Inspector** screen (Doc 07 Sec 6.5: search, filter Current Truth vs Historical, provenance pills, 1-tap Pin/Edit/Delete) + Golden Tests.

178. **Acceptance Criteria (Given / When / Then):**

  1. *Given* real Postgres+pgvector Testcontainers with 1,000 bilingual Arabic/English facts, *when* hybrid RRF retrieval executes, *then* p99 latency is <50ms, superseded facts (valid_until IS NOT NULL) are excluded from current-state queries yet returned on historical queries, and assembled context strictly respects <=5,500 tokens.

  2. *Given* Golden Tests on AI Memory Inspector, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### TASK-404 — OpenCode Go System 2 Gateway (LiteLLM ZDR) & Future Self Coach UI

179. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

180. **Custom Fields:** Task ID: TASK-404 | Layer: Full-Stack | Priority: Urgent | Depends On: TASK-403, TASK-406 | Golden Tests Required: true | Spec Docs: Doc 01, Doc 04, Doc 06, Doc 07

181. **Allowed PR Scope:** backend/crates/*/ai_orchestrator/, infra/litellm/, client/packages/api_client/, client/apps/lifeos_app/lib/features/future_self/

182. **Source References:** [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 3 — OpenCode Go ZDR & Quota Manager), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 6.4 Interactive AI Coach Cards)

183. **Full Implementation Context:**

  1. Deploy self-hosted **LiteLLM Proxy** routing exclusively to **0-Day Zero Data Retention (ZDR)** models on OpenCode Go (Fast Tier: deepseek-v4.1-flash/glm-5.3-flash; Heavy Strategy Tier: kimi-k3/qwen3.8-max/glm-5.3) with OPENCODE_API_KEY strictly server-side.

  2. Build Rust **PII Redaction Middleware** stripping bank account numbers, phone numbers, and raw street addresses before any outbound System 2 prompt, plus **Quota Budget Allocator** (20%/5h, 50%/wk, 100%/mo — 60% interactive/rituals, 30% off-peak Weekly Reviews, 10% urgent escalations).

  3. Implement a **Pluggable Tool Registry Trait** so Phase 5 superpowers (Calendar Supervisor, Asset Valuator, Universal MCP tools) plug directly into System 2 without refactoring.

  4. Build Morning Briefing generator, off-peak Weekly Life Review generator, and Flutter **Future Self Tab** (Vision/Anti-Vision North Star, Goal Tree, Interactive Coach Chat rendering structured inline cards: Acquisition ROI Card, Weekly Scorecard, and extensible slot for Phase 5 Supervisor Proposal & MCP Approval cards) + Golden Tests.

184. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a prompt payload containing a mock Egyptian phone number and bank card digits, *when* passing through PII Redaction Middleware, *then* automated tests assert zero raw PII reaches the outbound LiteLLM HTTP mock.

  2. *Given* quota exceeds 85% of the 5-hour rolling window, *then* non-urgent background jobs defer automatically to off-peak while preserving interactive ritual capacity.

### TASK-405 — macOS 3-Column Strategy War Room & Weekly Laya CPU Fine-Tuning

185. **ClickUp List:** Phase 4 — Core AI Brain (Memory, Priority, System 2, War Room)

186. **Custom Fields:** Task ID: TASK-405 | Layer: Full-Stack | Priority: High | Depends On: TASK-106, TASK-201, TASK-404 | Golden Tests Required: true | Spec Docs: Doc 01, Doc 04, Doc 06

187. **Allowed PR Scope:** services/laya-service/, backend/crates/*/laya/, client/apps/lifeos_app/lib/features/war_room/

188. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 6B, 8), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 2.1 Continuous Personal Fine-Tuning)

189. **Full Implementation Context:**

  1. Build the full Flutter **macOS 3-Column Strategy War Room** (min width 1024px, Cmd+K Command Palette, hover states):

*Left Rail (220px):* Today, Weekly War Room, Memory Timeline, ClickUp Workspaces, Finance Ledger, Health & Habits, Knowledge Library, Connectors & Settings (including Grace Mode, Memory Inspector, Export/Delete Account).

*Center Canvas:* Side-by-side **Actual Passive Mac Telemetry** vs. **Planned Highlight & Prayer Anchors** visual day/week timeline.

*Right Inspector (320px):* System 2 Context Assistant showing Priority breakdowns, linked books/notes, and Weekly Strategy Review Studio.

  2. Implement the automated weekly apalis job triggering local **Laya CPU Fine-Tuning & Conformal Calibration** (agent.fit / agent.calibrate, ~34s on CPU, $0 GPU) once >=150 confirmed rows exist in laya_feedback_samples, atomically swapping calibrated checkpoints with rollback safety.

190. **Acceptance Criteria (Given / When / Then):**

  1. *Given* >=150 confirmed feedback samples, *when* the weekly calibration job runs, *then* laya-service updates checkpoint safely, marks samples used_in_training = true, and passes smoke classification before promoting.

  2. *Given* macOS War Room Golden Tests at 1440x900, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

## PHASE 5 — Superpowers: Calendar Supervisor, Assets, MCP Hub & Sensory/Glasses (8 Tasks)

### TASK-501 — AI Calendar Supervisor Slot Scorer & Approval-First Engine (Backend Rust)

191. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

192. **Custom Fields:** Task ID: TASK-501 | Layer: Backend Rust | Priority: High | Depends On: TASK-205B, TASK-302, TASK-403 | Golden Tests Required: false | Spec Docs: Doc 02, Doc 04, Doc 07

193. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/calendar_supervisor/, client/packages/api_client/

194. **Source References:** [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.4 — Optimal Slot Scorer, Cold-Start & 3-Level Trust Ladder), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 7 Matrix)

195. **Full Implementation Context:**

  1. Build pure Rust domain/ **Optimal Slot Scorer** scanning open 15-min intervals over 7 days with hard exclusions (external calendar busy intervals, 5 daily prayer windows + 10–15m buffer, Sleep/Wind-Down), matching cognitive profiles (deep_creative, operational_work, light_admin, physical_errand, social_relational) against onboarding chronotype presets (Days 1–14) or learned Mac Hourly Focus Curve (Day 15+), Energy Readiness, and PriorityScore.

  2. Implement the **3-Level Trust Ladder**: Level 1 Propose & Ask (writes calendar_proposals, default for all new actions, never silently writes external calendar), Level 2 opt-in [LifeOS] protective auto-blocks (calendar_auto_rules), Level 3 Dynamic Ripple-Reschedule plans on external collision or Readiness <50%.

  3. Wire approval endpoint (POST /api/v1/calendar/proposals/:id/approve) writing idempotently to Google Calendar / Apple EventKit with lifeos_event_id and register the Supervisor tool in TASK-404 System 2.

196. **Acceptance Criteria (Given / When / Then):**

  1. *Given* 100% unit test coverage on pure Rust Slot Scorer, *then* zero proposed slots ever overlap Prayer windows, Sleep hours, or busy Calendar events.

  2. *Given* approving a proposal, *then* an idempotent [LifeOS] event writes to Google/Apple Calendar in <3s and proposal transitions to approved.

### TASK-502 — AI Calendar Supervisor Proposal & Rebalance UI (Flutter)

197. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

198. **Custom Fields:** Task ID: TASK-502 | Layer: Flutter UI | Priority: High | Depends On: TASK-501, TASK-404 | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02

199. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/{today,future_self,war_room}/

200. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 5, 6B, 8), [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 2.4)

201. **Full Implementation Context:**

  1. Wire **Supervisor Schedule Proposal Cards** and **1-Tap Day Rebalance Plans** cleanly inside (a) the iOS Today Home collapsible Triage Sheet (preserving the strict 4-card Home cap), (b) inline inside the Future Self AI Coach chat, and (c) the macOS War Room Right Inspector queue, each offering [Approve & Add to Calendar], [Shift Time], and [Dismiss] with clear rationale copy.

  2. Add Level 2 Auto-Block Rules toggle panel in Horizon/Calendar Settings.

202. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Golden Tests on Proposal Card, Rebalance Sheet, and macOS Inspector Queue, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly and Today Home stays <=4 cards.

### TASK-503A — Tangible Asset Registry, TCO, Social/Classifieds Valuation & Allocation Guardrails (Backend Rust)

203. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

204. **Custom Fields:** Task ID: TASK-503A | Layer: Backend Rust | Priority: High | Depends On: TASK-203A, TASK-402A, TASK-501 | Golden Tests Required: false | Spec Docs: Doc 03, Doc 04, Doc 07

205. **Allowed PR Scope:** backend/crates/{domain,application,infrastructure,interface}/assets/, client/packages/api_client/

206. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Modules 4.5, 4.6, External Integrations Sec 3), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 2.2 Schema #4), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 4.2 Fixtures)

207. **Full Implementation Context:**

  1. Implement Multi-Class Asset Registry (vehicle, real_estate, hardware, investments, digital_ip) with exact rust_decimal valuations and Laya automatic TCO linkage (Egyptian fuel stations Wataniya/ChillOut/Mobil/Total, mechanics, apartment HOA) + **Money-Pit Alert** (trailing 12m repairs >20% of live value) + Preventive Maintenance triggers feeding directly into TASK-501 Calendar Supervisor proposals.

  2. Implement pluggable MarketValuationProvider combining **Bright Data Web MCP (SKILL.md, 5k free reqs/mo)** + **Apify MCP (facebook-marketplace-scraper, dubizzle-listings-scraper for dubizzle.com.eg, $5/mo free tier)** with strict **30-day valuation caching** (manual refresh capped at 1/week/asset) to stay $0/month.

  3. Implement **Egyptian Market Sanitizer** (Laya Schema #4 + Rust regex stripping مقدم/قسط/rental/dummy 1 EGP ads + 10% trimmed median -> Low/Median/High band) and **Trade-In Swap Gap** (Target - Current + 6% buffer).

  4. Implement pure Rust domain/ **Anti-Overextension Portfolio Guardrails** (6-month Emergency Cash Floor, max 25–30% Net Worth single depreciating asset cap, max 15% income TCO burden cap) outputting exact Safe-to-Buy Net Worth targets.

208. **Acceptance Criteria (Given / When / Then):**

  1. *Given* all canonical fixtures in **Doc 07 Section 4.2** (Speranza A113 مقدم 65,000 rejected, dummy 1 EGP rejected, 5 valid listings yield exact median 265,000, and 600k Net Worth vs 450k target car yields BLOCKED_OVEREXTENDED with 1,500,000 EGP Safe-to-Buy Net Worth), *then* 100% of unit & integration tests pass.

### TASK-503B — Assets, Net Worth Allocation Ring & Upgrade Guardrails UI (Flutter)

209. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

210. **Custom Fields:** Task ID: TASK-503B | Layer: Flutter UI | Priority: Medium | Depends On: TASK-503A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 03

211. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/finance/assets/

212. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Section 5 Finance Assets Sub-Tab, Section 8), [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (Modules 4.5, 4.6)

213. **Full Implementation Context:**

  1. Build the **Assets & Net Worth Allocation Sub-Tab** inside Finance: Net Worth Allocation Ring (RepaintBoundary separating Liquid Cash, Business Runway, Appreciating Assets, Depreciating Assets), individual Asset Cards (exact model, Live Low–Median–High band with clickable Dubizzle/FB Marketplace source pills, monthly TCO, next maintenance date), and Asset Acquisition Goal Cards displaying the **Safety Guardrail Meter** (6m cash floor, Net Worth % cap, Trade-In Swap Gap, Safe-to-Buy date).

214. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Golden Tests on Assets Sub-Tab and Guardrail Meter (BLOCKED_OVEREXTENDED and READY states), *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### TASK-504A — Universal MCP Client Hub (rmcp v3.8+) & Goal-Bound MCP Sensors

215. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

216. **Custom Fields:** Task ID: TASK-504A | Layer: Backend Rust + Mac Bridge | Priority: High | Depends On: TASK-003, TASK-101, TASK-106, TASK-404, TASK-406 | Golden Tests Required: false | Spec Docs: Doc 02, Doc 03, Doc 04, Doc 07

217. **Allowed PR Scope:** backend/crates/*/mcp_hub/, client/packages/native_bridge/, client/apps/lifeos_app/macos/McpBridge/, client/packages/api_client/

218. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (External Integrations Section 4), [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 1.2 Live MCP-Backed Goals), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 3.3 Dynamic MCP Router)

219. **Full Implementation Context:**

  1. Build the Universal MCP Host on official Rust **rmcp v3.8+** (MCP 2026-07-28):

*Remote Streamable HTTP:* OAuth 2.1 / AES-256 credential vault, SSRF/cross-host header redirect guard, circuit breakers (15s timeout), and opt-in per-server subscriptions/listen (SEP-2575) with bounded reconnects.

*Local macOS stdio Bridge:* TokioChildProcess inside macOS companion tunneled over authenticated WebSocket (mcp.stdio_request/mcp.stdio_response) via Pigeon MacSensoryAndMcpService so iPhone accesses local Mac MCPs (e.g., Chess.com Stockfish analyzer) with cached snapshot fallback when Mac sleeps.

  2. Index discovered tools into mcp_tools_cache (VECTOR(1024)) and plug the **Dynamic Goal-Scoped Tool Router** into TASK-404 System 2 (injecting ONLY tools bound to active Goal/Pillar + top-K semantic matches; blocking write tools without Level 1 user Approval Card).

  3. Build scheduled apalis **Goal Metric Polling** (mcp_goal_bindings -> JSONPath extraction into goals.metric_current + mcp_metric_snapshots + optional Habit auto-verification) and emit mcp.metric_updated.

220. **Acceptance Criteria (Given / When / Then):**

  1. *Given* a mock Chess.com MCP server bound to a "Reach 1000 Rapid Rating" goal ($.rapid.rating), *when* scheduled poll runs, *then* goals.metric_current updates accurately and mcp_metric_snapshots records the trajectory point.

  2. *Given* an MCP tool with readOnlyHint: false, *when* System 2 requests invocation, *then* execution halts and emits a Level 1 Approval Card until user confirms.

### TASK-504B — MCP Server Registry, 3-Step Goal Binding & Live Goal Progress UI (Flutter)

221. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

222. **Custom Fields:** Task ID: TASK-504B | Layer: Flutter UI | Priority: Medium | Depends On: TASK-504A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 03

223. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/mcp_hub/, client/apps/lifeos_app/lib/features/future_self/

224. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 5, 6B, 8), [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (External Integrations Section 4)

225. **Full Implementation Context:**

  1. Build the **MCP Hub** inside Connectors & Settings (add Remote HTTP or Mac local stdio server, inspect discovered tools with Read-Only vs Approval-Gated badges, toggle opt-in subscriptions/listen, online/Mac-asleep status pills).

  2. Build the **3-Step Goal Binding Wizard** (1. Pick Goal -> 2. Pick Metric Tool + JSONPath preview -> 3. Select Coaching Analysis Tools & optional Habit verification).

  3. Build the **Live MCP Goal Progress Card** (progress ring, historical sparkline, System 2 bottleneck diagnostic, 1-tap Run Deep Analysis) and inline **MCP Write Approval Card** inside Future Self Coach chat.

226. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Golden Tests on MCP Hub, Goal Binding Wizard, and Live Goal Progress Card, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### TASK-505A — Ambient Sensory Bus, Local Bilingual STT & Sanctuary Privacy Engine

227. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

228. **Custom Fields:** Task ID: TASK-505A | Layer: Backend Rust + Mac Bridge | Priority: High | Depends On: TASK-102, TASK-201, TASK-401, TASK-404, TASK-406, TASK-501 | Golden Tests Required: false | Spec Docs: Doc 02, Doc 03, Doc 04, Doc 07

229. **Allowed PR Scope:** backend/crates/*/sensory/, services/sensory-worker/, client/apps/lifeos_app/macos/SensoryBridge/, client/packages/api_client/

230. **Source References:** [Doc 03](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) (External Integrations Section 5), [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 6.3 Professional Promises & Briefs), [Doc 04](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) (Section 2.2 Schema #5), [Doc 07](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) (Section 4.4 Bilingual Meeting Fixtures — note: applies directly to TASK-505A)

231. **Full Implementation Context:**

  1. Deploy self-hosted **LiveKit (WebRTC)** room/token service for future Smart Glasses & real-time meetings + authenticated WebSocket/Chunked Opus REST endpoint (POST /v1/sensory/ingest) for low-power edge room mics (RPi/ESP32-S3) and wearable pendants.

  2. Implement native macOS Swift ScreenCaptureKit system+mic meeting capture bridged via Pigeon MacSensoryAndMcpService.

  3. Build the local bilingual audio worker (sherpa-onnx Silero VAD + speaker diarization + local whisper-large-v3-turbo Egyptian Arabic/English STT) -> **Laya Schema #5 Utterance Gatekeeper** (dropping smalltalk/noise locally in RAM before waking System 2) -> System 2 async **Meeting, Commitment & People Distillation** populating meeting_transcripts, commitments (owed_by_me -> Level 1 ClickUp + TASK-501 Calendar Proposal; waiting_for), Module 6 professional_network context, and Bi-Temporal memory_facts.

  4. Build **5-Second Pre-Meeting & Smart Glasses Live Recall API** (GET /api/v1/people/:id/brief).

  5. Enforce **Non-Negotiable Sanctuary Privacy Engine**: ephemeral raw audio hard-purged immediately post-distillation (raw_media_purged_at asserted), instant Pause Listening and Forget Last 5 Min purge endpoint, automatic capture block during **5 Daily Prayer Windows**, **Sleep Hours**, and Private Rooms, and strictly local encrypted opt-in voiceprints (speaker_profiles).

232. **Acceptance Criteria (Given / When / Then):**

  1. *Given* all 3 Egyptian Arabic + English utterance fixtures in **Doc 07 Section 4.4**, *when* ingested, *then* Khaled's promise emits a commitment_by_me proposal, Dina's promise creates a waiting_for item, and weather/tea smalltalk drops in RAM with **0 System 2 tokens spent**.

  2. *Given* an active Prayer Window or a Forget Last 5 Min command, *then* capture rejects/halts immediately and uncommitted buffers + audio files are verified wiped from disk/RAM.

### TASK-505B — Sensory Nodes Registry, Privacy Kill-Switch Pill & Smart Glasses 3-Line HUD Brief (Flutter)

233. **ClickUp List:** Phase 5 — Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses)

234. **Custom Fields:** Task ID: TASK-505B | Layer: Flutter UI | Priority: Medium | Depends On: TASK-505A | Golden Tests Required: true | Spec Docs: Doc 01, Doc 02, Doc 03

235. **Allowed PR Scope:** client/apps/lifeos_app/lib/features/{sensory,horizon,spiritual_relations}/

236. **Source References:** [Doc 01](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) (Sections 5, 6B, 8), [Doc 02](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) (Module 6.3)

237. **Full Implementation Context:**

  1. Build the **Sensory Nodes Sub-Tab** inside Connectors (Living Room Mic, Mac ScreenCaptureKit toggle, Smart Glasses pairing, live status pills Listening | Sanctuary Muted — Prayer | Paused | Offline, per-device Mute Schedules, zero-raw-audio retention badge).

  2. Build the visible **Ambient Privacy Kill-Switch Pill** (shown only when a live mic/glasses node streams; 1-tap Pause Listening + Forget Last 5 Min).

  3. Build the **Post-Meeting Promises Triage Card** (Owed by Me / Waiting For with 1-tap Approve -> ClickUp & Calendar) and the ultra-scannable **3-Line Pre-Meeting / Smart Glasses HUD Brief** (Person + Role, Last Conversation, Open Promises) designed for iPhone Lock Screen, macOS Popover, and future optical waveguide HUDs.

238. **Acceptance Criteria (Given / When / Then):**

  1. *Given* Golden Tests on Sensory Nodes, Privacy Kill-Switch Pill, Post-Meeting Triage Card, and 3-Line HUD Brief, *then* Dark EN, Light EN, and Dark RTL AR pass cleanly.

### 4. Copy-Paste Instructions for Your ClickUp & Spec-Kit Agent

Paste this exact prompt to your ClickUp automation agent (with your ClickUp MCP connected) once your LifeOS Space/Folder is created:

*"Read* *Doc 08 — ClickUp Board Setup & Full Agent-Ready Task Specifications (All 39 Tasks)* *in Google Drive (**LifeOS — Product Source of Truth* *folder).*

*1. Verify or create the 6 Phase Lists (**Phase 0* *through* *Phase 5**), the 7 workflow statuses (**Backlog**,* *Spec Ready**,* *In Progress (Agent)**,* *PR Open**,* *AI Review Changes**,* *Ready for Founder UAT**,* *Done**), and the 6 Custom Fields (**Task ID**,* *Layer**,* *Spec Docs**,* *Depends On**,* *Golden Tests Required**,* *PR URL**) inside my* *LifeOS* *ClickUp Folder.*

*2. Create all* *39 tasks* *(**TASK-001* *through* *TASK-505B**) in their exact Phase Lists with status* *Backlog* *(set* *TASK-001* *to* *Spec Ready**).*

*3. Copy each task's* *Allowed PR Scope**,* *Clickable Source References**,* *Full Implementation Context**, and* *Given/When/Then Acceptance Criteria* *verbatim into the ClickUp task description, plus append the* *Global Non-Negotiable Rules (Section 3)**.*

*4. Populate all Custom Fields and wire native ClickUp* *Waiting On* *task dependencies matching each task's* *Depends On* *field.*

*5. When complete, output a verification table listing all 39 Task IDs with their live ClickUp Task URLs."*
