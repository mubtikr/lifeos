# 05 — LifeOS Master PRD & Prioritized Agent Execution Backlog (Source of Truth)

## Document Control

1. **Product Name:** LifeOS (Working Title)

2. **Version:** 3.1 — Frozen Source of Truth (Zero-Gap Spec-Kit & Autonomous Agent Ready — 46 Tables, 41 Atomic Tasks)

3. **Owner:** Hesham

4. **Execution Model:** Spec-Kit -> ClickUp Phase Lists -> Autonomous Coding Agent (1 Atomic Task = 1 Focused PR <800 Lines) -> 7 CI Gates + Automated GitHub Action PR Reviewer -> Founder Final UAT.

5. **Target Monthly Operating Cost:** ~$17/month (Hetzner CX33 + Coolify v4 + OpenCode Go $10 + Cloudflare R2 Free + Local Laya/Embeddings/Whisper + Free Search/Valuation tiers).

## 1. Master Source-of-Truth Document Index (7 Linked Specs)

Every coding agent and PR reviewer MUST treat these 7 documents as the complete, contradiction-free specification:

1. [**01 — UX/UI Design System, Color Schema & Cross-Platform Screens**](https://docs.google.com/document/d/1mMiOf6iSDgRlKLre_PWlXz2HZDQ85P3tRao6PvF6-vo/edit) — Obsidian Sanctuary + Dawn Gold tokens, 10 enforceable UI/UX laws, all iPhone & macOS screens (Auth/Pairing/Permissions, Onboarding, Today Home, Finance Shortcuts Wizard & Triage, Assets & Guardrails, Knowledge/Subscriptions 4-Tier ROI, Future Self AI Coach Cards, Settings/Grace Mode/Memory Inspector, MCP Hub, Sensory Privacy Pill & Smart Glasses HUD).

2. [**02 — Core Modules Spec: Identity, Time/Focus/Blocking & Spiritual/Relational**](https://docs.google.com/document/d/1EOaaWvjJo_HAqhBbRVJCJMPF5JscCndZ0peBhXG7Vms/edit) — Module 1 (Identity, Anti-Vision, Active Season, 1024-dim vectors, MCP-backed goals), Module 2 (Daily Highlight, Memory Strip, macOS Telemetry, iOS Screen Time Shield, AI Calendar Supervisor + Cold-Start rules), Module 6 (5 Daily Prayers, Relatives Cadence Floor Guards, Professional Promises & Pre-Meeting Briefs).

3. [**03 — Core Modules Spec: Automated Finance, Health/Habits, Knowledge & Integrations**](https://docs.google.com/document/d/1ggs2awPvXD3Tq2Q5O96hxDii77bgvcSjuDXsVObGVF0/edit) — Module 3 (HealthKit + DIY Webhook, Cold-Start/Zero-Wearable Readiness, Tiny Habits + Capacity Cap = 2, Smart Medication, Supplement & Lab Protocol Engine (Module 3.4)), Module 4 (Apple Pay & Egypt SMS/InstaPay/Vodafone Cash, Multi-Wallet Exact Decimal Ledger, Assets Registry, TCO, Live Social/Classifieds Valuation + 30-day cache + Anti-Overextension Caps), Module 5 (Unified Cross-Domain Categories & Category Life Hubs, Owned Resources, Active Subscriptions & 4-Tier Value-First Acquisition Brain), Multi-Workspace ClickUp, Universal MCP Hub (Plane A), and Ambient Sensory Bus (Plane B).

4. [**04 — AI Engine (Laya System 1 + OpenCode Go), Cross-Module Logic & Notification Matrix**](https://docs.google.com/document/d/1LQonUQLRQZkCCS-PJRSvCDj-ROr6rq4HfGdDhoP5oU4/edit) — Local Laya System 1 (5 decision schemas, conformal route, Days 1–14 cold-start, weekly CPU fine-tuning), OpenCode Go System 2 (LiteLLM 0-Day ZDR, quota manager, Brave/SearXNG, Social/Classifieds MCPs, Goal-Scoped MCP Router), Priority Engine Formula, 3-Tier Bi-Temporal Hybrid AI Memory (5,500-token budget, 1024-dim local embeddings, RRF, Sleep-Time Consolidation), Multi-Tenant & Offline Sync Protocol, Cross-Module Matrix, and 4-Tier Notifications.

5. [**06 — Engineering Constitution, Best-Practice Rules & Private iOS Distribution Guide**](https://docs.google.com/document/d/19TAkPazP2R-vDf3ChlK2rDhryKDtkkNUGHhLretMkU4/edit) — Rust #![forbid(unsafe_code)]/Clippy/SQLx laws, First-Party Email+Password Auth (Argon2id + Rotating JWT, Apple Guideline 4.8 exempt), Flutter Impeller 120fps + Pigeon bridges, 7 Automated CI Gates, 3-Stage Private iOS Install (Direct Dev -> Internal TestFlight -> App Store Ready), and ~$17/month Cost Blueprint.

6. [**07 — Spec-Kit Contracts, API & Schema Baseline, Test Fixtures & PR Reviewer Rubric**](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit) — Authoritative monorepo paths, 46-table PostgreSQL schema baseline, REST/WebSocket/Pigeon/Event Bus contracts, canonical Egyptian SMS/Classifieds/Priority/Meeting/Medication/Category test fixtures, and the 6-point PR Reviewer Validation Rubric.

7. [**08 — ClickUp Board Setup & Full Agent-Ready Task Specifications (All 41 Tasks)**](https://docs.google.com/document/d/1yZI2ATmxr7ofCn7V6Q0T94UmjIW-NU209bvHNbbnOhE/edit) — Complete ClickUp board schema + 41 self-contained tasks ready for ClickUp agent ingestion.

## 2. Executive Summary & Core Product Architecture

**LifeOS** solves the core failure of modern productivity tools—feeling weeks blur from Saturday to Thursday without meaningful progress toward your Future Self—by unifying **Identity, Time/Focus, Health/Habits, Automated Finance/Assets, Knowledge/Subscriptions, and Spirituality/Relationships** into one self-hosted **Rust + PostgreSQL 16 Context Graph** fronted by a 120fps **Flutter (Impeller)** app for **iPhone, macOS, and future Android** with thin native Swift/Kotlin OS bridges (Pigeon).

## 3. Production Tech Stack (Frozen v3.0 — Cheapest & Highest-Performing)

| Layer | Technology Choice | Rationale |
| --- | --- | --- |
| **Monorepo & Contracts** | Cargo Workspace (backend/) + Melos/Flutter Workspace (client/) + utoipa OpenAPI 3.1 + Pigeon Native Bridges + tokens.json | Compile-time contract verification across Rust, Dart, and Swift/Kotlin; zero drift. |
| **Backend API & Auth** | **Rust** (Axum + Tokio + Tower + apalis Redis/Valkey + Axum WebSockets) + First-Party **Email/Password (****Argon2id** **+ Ed25519 JWT + Rotating Refresh + Local Face ID)** | Sub-ms latency, ~35 MB RAM, $0 auth vendor cost, 100% Apple Guideline 4.8 exempt, full multi-tenant user_id isolation. |
| **Database (Context Graph)** | **PostgreSQL 16 + TimescaleDB + pgvector + SQLx** (offline compile-time verified queries + NUMERIC(18,4) money + VECTOR(1024) embeddings) | Single unified datastore for relational, time-series biometrics/telemetry, FTS, and vector memory. |
| **AI Smart Memory (Mini-RAG)** | Native Rust 3-Tier Bi-Temporal Hybrid Memory (pgvector HNSW + tsvector GIN + RRF + valid_from/valid_until) + Local 1024-dim Qwen3-Embedding-0.6B / BGE-M3 ONNX | $0 embedding cost, zero cloud leakage, native Egyptian Arabic + English retrieval (<50ms p99), strict 5,500-token Context Assembler. |
| **System 1 AI (Reflex)** | Local [Laya](https://huggingface.co/convaiinnovations/laya) (laya[serve] + weekly 34s CPU fine-tuning) | 33–140ms local Arabic/English decisions, conformal route (auto/review), $0 variable cost. |
| **System 2 AI (Strategist)** | Self-hosted LiteLLM Proxy -> [OpenCode Go](https://qcode.cc/en/opencode-go-guide) ($10/mo, strictly 0-Day ZDR models, PII-stripped) | Deep planning, Weekly Reviews, coaching, and quota-managed off-peak synthesis. |
| **Web Search & Social Market Valuation** | [Brave Search API](https://brave.com/search/api/) (ZDR free tier) + [SearXNG](https://docs.searxng.org/) ($0) + [Bright Data Web MCP](https://brightdata.com/ai/mcp-server) (SKILL.md, 5k free reqs/mo) + [Apify MCP](https://apify.com/) ($5/mo free tier for FB Marketplace & Dubizzle Egypt) | Unlocks free courses, regional pricing, and Egyptian car/property market valuations at $0/month via 30-day caching. |
| **Cross-Platform Client UI** | **Flutter (Dart 3 + Impeller)** + Riverpod + go_router + Drift (SQLCipher offline cache) + 3-Variant Golden Tests | Locked 120fps ProMotion across iOS, macOS, and future Android from one ~85–90% shared codebase. |
| **Thin Native OS Bridges (****Pigeon****)** | Swift iOS (FamilyControls, WidgetKit, ActivityKit, HealthKit, AppIntents, EventKit) + Swift macOS (LaunchAgent, NSWorkspace, ScreenCaptureKit, MenuBarExtra) | Thin OS hooks behind clean interfaces ready for future Android Kotlin (UsageStatsManager, Health Connect, NotificationListenerService). |
| **Extensibility Planes A & B** | **Plane A:** Official Rust [**rmcp v3.8+**](https://github.com/modelcontextprotocol/rust-sdk) (MCP 2026-07-28 Streamable HTTP + subscriptions/listen + macOS stdio bridge). **Plane B:** Self-hosted [LiveKit](https://livekit.io/) WebRTC + WebSocket/Opus + [sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/) Silero VAD + local whisper-large-v3-turbo | Plane A binds custom project MCPs (e.g., Chess.com) to Goals; Plane B ingests living room mics, meetings, and future Smart Glasses with zero-raw-audio retention. |
| **Hosting, Storage, Push & Distribution** | Hetzner CX33 (~$7/mo) + Coolify v4 ($0) + Cloudflare R2 ($0) + Direct APNs a2 ($0) + Resend/Brevo Free ($0) + fastlane Private Internal TestFlight & xcrun devicectl | ~$17/mo total operating cost; private Day-1 iPhone install with zero App Store rework later. |

## 4. Phased Delivery Roadmap (6 Clean Phases — Zero Dependency Bottlenecks)

| Phase / ClickUp List | Theme | Value Unlocked | Exit Criteria |
| --- | --- | --- | --- |
| **Phase 0** | Foundation, Auth, Schema & CI Gates | Monorepo, 46-table schema, Email+Password Auth, Design Tokens, 7 CI Gates, Private iOS Dev/TestFlight pipeline | All 7 CI gates green; iPhone + Mac connect over HTTPS & WebSocket. |
| **Phase 1 (MVP)** | Feel Every Day (Identity, Time, Blocking & Deen) | 3-Stage Onboarding, Daily Highlight, Prayer Horizon, Evening Memory Strip, Widgets/Live Activities, iOS Screen Time Shield & Mac Telemetry Sync | Founder daily-drives on iPhone & Mac; weeks have 7 Memory Cards; Mac Laser blocks iPhone <2s. |
| **Phase 2** | Laya System 1, Egypt Finance & ClickUp | Local Laya, 4-Tier Notifications, Egypt SMS/Apple Pay Shortcuts Finance Ledger & Triage UI, Multi-Workspace ClickUp + Calendar Sync | 90%+ card/InstaPay/VF-Cash auto-captured; Laya conformal routing live; Work & Private ClickUp synced. |
| **Phase 3** | Health, Energy Readiness & Gradual Habits | HealthKit + DIY Wearable Webhook, Cold-Start Readiness, Tiny Habits, Smart Medication/Supplement Timing & Lab Protocol Engine, Grace Mode | Sleep/HRV scale Morning Highlight automatically; habits progress without streak collapse. |
| **Phase 4** | Core AI Brain (Memory, Priority, System 2, War Room) | Spiritual & Relatives Cadence, Knowledge/Subscriptions 4-Tier Acquisition Brain, Bi-Temporal Hybrid Memory, Priority Formula, OpenCode Go System 2, macOS War Room | Core Future-Self AI Brain ships without waiting for Phase 5 hardware/scrapers; Weekly Reviews run off-peak. |
| **Phase 5** | Superpowers (Calendar Supervisor, Assets, MCP Hub, Sensory/Glasses) | Approval-First AI Calendar Supervisor, Tangible Assets + Dubizzle/FB Valuation + Anti-Overextension Caps, Universal MCP Hub (Chess.com etc.), Ambient Mic/Meeting/Smart Glasses SDK | Full Chief-of-Staff autonomy & hardware-agnostic Second Brain live. |

## 5. Atomic Autonomous Agent Execution Backlog (41 Focused PR Tasks, Each <800 Lines)

### Global Definition of Done (Enforced on Every PR via Doc 06 & Doc 07)

Every Task ID = **1 PR (<800 hand-written lines)** passing: (1) Rust #![forbid(unsafe_code)] + clippy -D warnings, (2) sqlx prepare --check, (3) flutter analyze --fatal-infos, (4) >=80% domain coverage + real Postgres Testcontainers, (5) 3-variant Golden Tests (Dark EN, Light EN, Dark RTL AR) for all UI tasks, (6) zero OpenAPI/Pigeon drift, (7) cargo audit/gitleaks + Doc 07 PR Reviewer Rubric PASS.

### PHASE 0 — Foundation, Auth, Schema & CI Gates (5 Tasks)

1. **`TASK-001` [Infra/CI] Monorepo Bootstrap & 7-Gate CI Pipeline:** Initialize Cargo workspace (backend/crates/*), Flutter/Melos workspace (client/ targeting iOS, macOS, Android scaffold), services/laya-service, Docker Compose (Postgres 16 + TimescaleDB + pgvector + Valkey), and GitHub Actions enforcing all 7 Doc 06 CI gates. *Deps: None. Docs: 06, 07.*

2. **`TASK-002` [Backend Rust] Unified Context Graph Schema v3.1 (46 Tables):** Author SQLx migrations for all 46 tables in Doc 07 Section 2 (including life_categories, entity_categories, health_regimens, regimen_logs, health_lab_results, user_id multi-tenant keys, TimescaleDB hypertables, VECTOR(1024) HNSW + tsvector GIN indexes, exact NUMERIC(18,4) finance columns) and commit .sqlx offline metadata. *Deps: TASK-001. Docs: 04, 07.*

3. **`TASK-003` [Backend Rust] Email+Password Auth (`Argon2id`/JWT), Account Deletion & WebSocket Hub:** Implement register/login/refresh/logout, 6-digit password reset (Resend/Brevo free adapter), mandatory Delete Account & Data Export endpoints, Device Pairing (QR/6-digit), APNs a2 token registration, sub-2s WebSocket room per user_id, and utoipa OpenAPI 3.1 -> Dart client codegen. *Deps: TASK-002. Docs: 06, 07.*

4. **`TASK-004` [Flutter UI] Design Tokens (`tokens.json`), `lifeos_ui` Kit & Auth/Permissions Screens:** Generate LifeOSTokens for Flutter & SwiftUI extensions; build shared cards, rings, 5-state obsidian shimmers, RTL components, plus Login/Register, Mac Pairing, Progressive Permission Pre-Prompts, and Settings (Grace Mode, Export, Delete Account) screens with 3-variant Golden Tests. *Deps: TASK-001, TASK-003. Docs: 01, 06.*

5. **`TASK-005` [Infra/CI] Private iOS Signing, `fastlane` Internal TestFlight & App Store Readiness:** Configure PrivacyInfo.xcprivacy, Info.plist usage descriptions, direct Dev install script (xcrun devicectl), fastlane private Internal TestFlight lane, macOS Developer ID notarization, and FamilyControls (Distribution) request manifest. *Deps: TASK-001, TASK-004. Docs: 06.*

### PHASE 1 — MVP: Feel Every Day (8 Tasks)

6. **`TASK-101` [Full-Stack] 3-Stage Onboarding Excavation (API + Flutter Wizard):** Implement Onboarding CRUD + 3-stage full-screen Flutter wizard (Anti-Vision, 3-Year Vision, Identity Statements, Active Season, Boss Fight, Chronotype preset, Non-Negotiables) with offline Drift drafting + Golden Tests. *Deps: TASK-003, TASK-004. Docs: 01, 02.*

7. **`TASK-102` [Full-Stack] Astronomical Prayer Engine & Temporal Horizon Strip:** Implement pure Rust + Dart prayer time calculator (Egyptian General Authority default + travel/Jumu'ah/Ramadan) + Flutter TemporalHorizonStrip slicing Fajr -> Sleep with Golden Tests. *Deps: TASK-004. Docs: 01, 02.*

8. **`TASK-103A` [Backend Rust] Daily Highlight, Rituals & Memory Strip API:** Implement Highlight locking, Morning/Evening reflection endpoints, Cloudflare R2 presigned Memory Anchor photo uploads, and offline-safe idempotent sync. *Deps: TASK-101, TASK-102. Docs: 02, 07.*

9. **`TASK-103B` [Flutter UI] Today Home, Morning Ritual, Evening Memory Strip & Filmstrip:** Build the 4-card-capped Today Home screen, 90s Morning Highlight modal, 60s Evening Shutdown modal, and Weekly Memory Filmstrip with 5 states + 3-variant Golden Tests. *Deps: TASK-103A. Docs: 01, 02.*

10. **`TASK-104` [Native Swift/Pigeon] iOS Lock Screen Widgets & Dynamic Island Live Activities:** Build thin Swift WidgetKit widgets (Day Horizon + Highlight) and ActivityKit Laser countdown Live Activity bridged via Pigeon WidgetLiveActivityService + shared App Group. *Deps: TASK-103B. Docs: 01, 02, 06.*

11. **`TASK-105` [Native Swift/Pigeon] iOS Screen Time Focus Shield & Emergency Pass:** Build thin Swift FamilyControls/DeviceActivity/ManagedSettings shield bridged via Pigeon FocusShieldService (Android-ready interface), frosted Focus Shield quoting Highlight/Anti-Vision, Deep Lock, and Emergency 5-Min Pass audit log. *Deps: TASK-103B. Docs: 01, 02, 06.*

12. **`TASK-106` [Native Swift/Flutter] macOS Menu Bar Companion & Passive Telemetry Daemon:** Build Flutter macOS Menu Bar Popover + thin Swift LaunchAgent (NSWorkspace/Accessibility 5-sec poller, zero screenshots/keystrokes, 120s idle detection, SQLite offline batch sync) bridged via Pigeon MacTelemetryService. *Deps: TASK-003, TASK-004, TASK-103A. Docs: 01, 02, 06.*

13. **`TASK-107` [Full-Stack] Cross-Device Laser Sync (<2s) & macOS Drift Interceptor:** Wire Rust WebSocket + APNs Laser sync (Mac <-> iPhone shield <2s), macOS floating Drift Interceptor banner, local domain blocker, and Prayer Auto-Pause hook. *Deps: TASK-105, TASK-106. Docs: 02, 04.*

### PHASE 2 — Laya System 1, Automated Egypt Finance & ClickUp (7 Tasks)

14. **`TASK-201` [AI/Laya] Local Laya System 1 Service & Rust Client:** Containerize laya-multilingual (laya[serve]) + typed Rust client implementing Schemas #1–#5, conformal route (auto/review), Days 1–14 cold-start rule, and laya_feedback_samples logging. *Deps: TASK-001, TASK-002. Docs: 04, 07.*

15. **`TASK-202` [Backend Rust] 4-Tier Notification Orchestrator:** Implement apalis notification engine enforcing Tier 0–3 severity, Laser Mode queueing, Quiet Hours, Pre-Prayer 12-min heads-up, APNs a2 dispatch, and Anti-Nagging caps (max 3 Tier 2 nudges/day + exponential cooldowns). *Deps: TASK-102, TASK-201. Docs: 04, 07.*

16. **`TASK-203A` [Backend Rust] Multi-Wallet Exact Decimal Ledger & Egyptian SMS Parser:** Build rust_decimal multi-currency ledger (EGP/USD/SAR), 5-bucket taxonomy, transactions tagged with primary_category_id linking Finance into Category Life Hubs, transfer deduplication, IOUs, recurring bills, Laya detection of Egyptian pharmacies for 1-tap medication refill restock, and deterministic Regex + Laya fallback parser passing all 10 Doc 07 Egyptian SMS fixtures at 100%. *Deps: TASK-201. Docs: 03, 07.*

17. **`TASK-204A` [Native Swift/Pigeon] iOS Apple Pay & SMS Shortcuts `AppIntents`:** Expose Swift AppIntents via Pigeon FinanceCaptureService for Wallet Tap-to-Pay and Bank/InstaPay/VF-Cash SMS Personal Automations with idempotency keys and .shortcut export templates. *Deps: TASK-202, TASK-203A. Docs: 03, 06, 07.*

18. **`TASK-204B` [Flutter UI] Copilot Finance Triage Sheet, Dashboard & Shortcuts Setup Wizard:** Build swipeable Finance Triage bottom sheet, multi-wallet Finance Dashboard, and the guided iOS Shortcuts Setup Wizard with "Test SMS Parser" sandbox + Golden Tests. *Deps: TASK-204A. Docs: 01, 03.*

19. **`TASK-205A` [Backend Rust] Extensible `ConnectorAdapter` SDK & Multi-Workspace ClickUp Sync:** Build Rust async ConnectorAdapter trait, AES-256 token vault, apalis webhook/delta workers, and bi-directional ClickUp connector supporting isolated Work (career_income) vs. Private (business_mission) workspaces. *Deps: TASK-002, TASK-103A. Docs: 03, 07.*

20. **`TASK-205B` [Full-Stack] Two-Way Calendar Sync (Google Calendar API + Apple EventKit Pigeon):** Implement Google Calendar OAuth connector + Swift EventKit Pigeon CalendarWriteService with lifeos_event_id ownership tagging and Flutter Horizon calendar view + Golden Tests. *Deps: TASK-205A. Docs: 01, 02, 03, 07.*

### PHASE 3 — Health, Energy Readiness & Gradual Habits (6 Tasks)

21. **`TASK-301` [Full-Stack] Apple HealthKit Observer & Custom Wearable Webhook SDK:** Implement Swift HealthKit background observer bridged via Pigeon BiometricHealthService (Android Health Connect ready), Medical Conditions profile CRUD, and authenticated POST /v1/integrations/biometrics/ingest + BLE adapter docs. *Deps: TASK-003. Docs: 03, 06, 07.*

22. **`TASK-302` [Backend Rust] Daily Energy Readiness Engine (With Cold-Start/Zero-Wearable) & Urgent Alerts:** Build 7-day Gaussian Readiness calculator with Days 1–6 calibration & manual-only fallback, Laya Tier 3 Urgent Health Alerts, and Morning Highlight ambition scaling. *Deps: TASK-202, TASK-301. Docs: 03, 04.*

23. **`TASK-303A` [Backend Rust] Gradual Habit Engine (Capacity Cap, Tiny Scaling & Momentum):** Implement pure Rust Capacity Cap (max 2 Building + Incubator Queue), Seed -> Sprout -> Rooted 80% progression, 21-day Exponential Momentum Score, Grace Mode support, and 2-day miss friction diagnostics. *Deps: TASK-103A, TASK-302. Docs: 03, 07.*

24. **`TASK-303B` [Flutter UI] Health Readiness, Medical Conditions & Gradual Habits UI:** Build Health & Habits Deep View (Readiness ring, Sleep/HRV trends, Capacity Cap indicator, Momentum rings, Incubator queue, Conditions profile) with 5 states + Golden Tests. *Deps: TASK-303A. Docs: 01, 03.*

25. **`TASK-304A` [Backend Rust] Smart Medication, Supplement & Lab Protocol Engine:** Implement health_regimens, regimen_logs, and health_lab_results CRUD, pure Rust domain/ Pharmacokinetic Timing & Interaction Guard (30–60m fasted/coffee buffer countdown for Levothyroxine/T4, >=4h mineral/Iron/Calcium/Magnesium separation guard against multivitamins like Limitless Man, dynamic late-dose ripple shifting, Ramadan fasting adaptation), auto-decrement pill inventory & regimen.refill_due alerts linked to Module 4 pharmacy transactions, and Lab biomarker tracking feeding AI Calendar Supervisor, passing all Doc 07 Section 4.5 fixtures. *Deps: TASK-102, TASK-202, TASK-203A, TASK-301. Docs: 03, 04, 07.*

26. **`TASK-304B` [Flutter UI] Daily Regimen Stack, Spacing Timeline & Labs UI:** Wire grouped daily regimen slots (Morning Fasted, With Lunch, Before Sleep + 1-tap Take All in Slot) inside Today Home Card 4 (preserving 4-card cap), add Fasted Coffee/Meal Buffer countdown pill in Temporal Horizon / Live Activity, and build Health & Habits Regimen & Labs Sub-Tab (24-hour safe spacing bar, conflict alerts with 1-tap Auto-Space Safely, stock/refill counter, Lab trend cards + Doctor Summary export, mandatory non-diagnostic disclaimer) + 3-variant Golden Tests. *Deps: TASK-304A, TASK-303B. Docs: 01, 03, 07.*

### PHASE 4 — Core AI Brain: Memory, Priority, System 2 & War Room (7 Tasks — Unblocked!)

27. **`TASK-401` [Full-Stack] Spiritual Analytics, Zakat Hawl & Relatives Cadence Module:** Implement Rust bedtime-vs-Fajr correlation analytics, Zakat lunar Hawl calculator, Relatives Circle Cadence (Silat al-Rahim) Floor Guard tracker, and Flutter Deen & Relations UI + Golden Tests. *Deps: TASK-102, TASK-203A, TASK-303A. Docs: 01, 02.*

28. **`TASK-402A` [Backend Rust] Knowledge, Active Subscriptions & 4-Tier Acquisition Engine:** Implement Owned Books/Courses CRUD, Module 4 recurring subscription sync, life_categories & entity_categories Unified Cross-Domain Taxonomy CRUD, Laya auto-categorization, GET /api/v1/categories/:id/hub aggregator (combining Books, Courses, Unlocked Subscriptions, Goals/MCP, Habits, Focus hours, and Finance EGP/USD investment ROI, passing Doc 07 Sec 4.5), PII-stripped SearchProvider (Brave Search ZDR + SearXNG fallback), Subscription Catalog indexer, 4-Tier Value-First Acquisition Waterfall, 5-day unused subscription audit, and Read-to-Action ClickUp/Habit converter. *Deps: TASK-101, TASK-205A, TASK-303A. Docs: 03, 04, 07.*

29. **`TASK-402B` [Flutter UI] Knowledge Library, Subscriptions & Acquisition ROI UI:** Build Owned / Active Subscriptions / Value Search tabs with By Goal Priority | By Category toggle, the Category Life Hub Screen (4 clean sections + max 3 pinned hubs in Pulse), category filter chips inside Finance Dashboard/Triage, 4-Tier Acquisition ROI Card, and 5-day Renewal Audit Card + Golden Tests. *Deps: TASK-402A. Docs: 01, 03.*

30. **`TASK-403` [Backend Rust] Constrained Utility Priority Formula (Pure `domain/` Crate):** Implement deterministic PriorityScore uniting Active Season GoalImpact, exponential Pillar Floor DeficitPenalty, and Energy FrictionCost, passing all Doc 07 Section 4.3 fixtures with 100% unit test coverage. *Deps: TASK-302, TASK-401, TASK-402A. Docs: 04, 07.*

31. **`TASK-406` [Full-Stack] 3-Tier Bi-Temporal Hybrid AI Memory Engine (Mini-RAG) + Inspector UI:** Build local 1024-dim Qwen3-Embedding-0.6B/BGE-M3 ONNX embedding worker, Tier 1 Core Persona Block (<=800t), Tier 2 Bi-Temporal memory_facts/memory_edges with multimodal provenance, RRF (pgvector + tsvector) hybrid retrieval + 5,500-token Context Assembler, nightly apalis Sleep-Time Consolidation, and Flutter AI Memory Inspector UI + Golden Tests. *Deps: TASK-002, TASK-201, TASK-402A. Docs: 01, 04, 07.*

32. **`TASK-404` [Full-Stack] OpenCode Go System 2 Gateway (LiteLLM ZDR) & Future Self Coach UI:** Deploy LiteLLM Proxy -> OpenCode Go 0-Day ZDR models, Rust PII redaction middleware, rolling quota manager (20%/5h, 50%/wk), off-peak Weekly Life Review scheduler, pluggable tool registry (ready for Phase 5 tools without blocking!), and Flutter Future Self Coach Chat UI with inline Action Cards + Golden Tests. *Deps: TASK-403, TASK-406. Docs: 01, 04.*

33. **`TASK-405` [Full-Stack] macOS 3-Column Strategy War Room & Weekly Laya CPU Fine-Tuning:** Build Flutter macOS 3-column War Room (Planned vs. Actual Telemetry timeline, Weekly Review Studio, Knowledge Shelf, Right Inspector) + Golden Tests + automated weekly 34s local Laya CPU fine-tuning job (agent.fit/calibrate). *Deps: TASK-106, TASK-201, TASK-404. Docs: 01, 04.*

### PHASE 5 — Superpowers: Calendar Supervisor, Assets, Universal MCP Hub & Sensory/Glasses (7 Tasks)

34. **`TASK-501` [Backend Rust] AI Calendar Supervisor Slot Scorer & Approval-First Engine:** Build pure Rust Optimal Slot Scorer (100% coverage across Prayer/Sleep/Calendar busy exclusions, Cold-Start & telemetry Focus Curves, Readiness), 3-Level Trust Ladder (Propose, Opt-in [LifeOS] Auto-Block, Dynamic Ripple-Reschedule), and safe Calendar write executor. *Deps: TASK-205B, TASK-302, TASK-403. Docs: 02, 04, 07.*

35. **`TASK-502` [Flutter UI] AI Calendar Supervisor Proposal & Rebalance UI:** Wire Supervisor Schedule Proposal Cards into iOS collapsible Triage Sheet, Future Self Chat, and macOS War Room Right Inspector with 1-tap [Approve & Add] [Shift] [Skip] + Golden Tests. *Deps: TASK-501, TASK-404. Docs: 01, 02.*

36. **`TASK-503A` [Backend Rust] Tangible Asset Registry, TCO, Social/Classifieds Valuation & Allocation Guardrails:** Build Asset Registry (vehicle, real_estate, hardware, investments), Laya TCO auto-linkage, Preventive Maintenance -> TASK-501 Calendar Proposals, MarketValuationProvider (Bright Data Web MCP SKILL.md + Apify MCP for Facebook Marketplace, Instagram & Dubizzle Egypt, 30-day cache), Egyptian مقدم/قسط sanitizer, Trade-In Swap Gap, and 100%-tested pure Rust Anti-Overextension Guardrails (6m cash floor, <=30% depreciating cap, 15% TCO cap) passing Doc 07 Section 4.2 fixtures. *Deps: TASK-203A, TASK-402A, TASK-501. Docs: 03, 04, 07.*

37. **`TASK-503B` [Flutter UI] Assets, Net Worth Allocation Ring & Upgrade Guardrails UI:** Build Assets & Net Worth Sub-Tab inside Finance (Allocation Ring, Vehicle/Property Live Valuation + TCO cards, Acquisition Goal Safety Guardrail Meter) + Golden Tests. *Deps: TASK-503A. Docs: 01, 03.*

38. **`TASK-504A` [Backend Rust + Mac Bridge] Universal MCP Client Hub (`rmcp v3.8+`) & Goal Sensors:** Build Rust rmcp Remote Streamable HTTP host (OAuth 2.1/AES-256 vault, SSRF guard, opt-in MCP 2026-07-28 subscriptions/listen), macOS TokioChildProcess local stdio MCP WebSocket bridge, mcp_tools_cache pgvector Dynamic Goal-Scoped Tool Router plugged into TASK-404 System 2, scheduled apalis Goal Metric polling & Habit auto-verification, and approval-gated write tool enforcement. *Deps: TASK-003, TASK-101, TASK-106, TASK-404, TASK-406. Docs: 02, 03, 04, 07.*

39. **`TASK-504B` [Flutter UI] MCP Server Registry, 3-Step Goal Binding & Live Goal Progress Card:** Build MCP Hub, 3-step Goal Binding wizard, and Live MCP Goal Progress Card (progress ring, sparkline, System 2 bottleneck diagnostic, Run Deep Analysis) + Golden Tests. *Deps: TASK-504A. Docs: 01, 03.*

40. **`TASK-505A` [Backend Rust + Mac Bridge] Ambient Sensory Bus, Local Bilingual STT & Sanctuary Privacy Engine:** Build self-hosted LiveKit WebRTC room service + POST /v1/sensory/ingest WebSocket/Opus edge endpoint, macOS Swift ScreenCaptureKit call/meeting capture via Pigeon, edge sherpa-onnx Silero VAD + diarization + local whisper-large-v3-turbo Egyptian Arabic/English worker, Laya Schema #5 Utterance Gatekeeper (passing Doc 07 Section 4.4 fixtures), System 2 Commitment & Colleague distillation (commitments, Module 6 professional_network, memory_facts), and Sanctuary Privacy Engine (zero-raw-audio auto-purge, Forget Last 5 Min, Prayer/Sleep automatic mute zones). *Deps: TASK-102, TASK-201, TASK-401, TASK-404, TASK-406, TASK-501. Docs: 02, 03, 04, 07.*

41. **`TASK-505B` [Flutter UI] Sensory Nodes Registry, Privacy Kill-Switch Pill & Smart Glasses 3-Line HUD Brief:** Build Sensory Nodes Sub-Tab, visible active-mic Privacy Kill-Switch Pill (Pause Listening / Forget Last 5 Min), Post-Meeting Commitments Triage Card, and minimalist 3-line Pre-Meeting / Smart Glasses HUD Brief + Golden Tests. *Deps: TASK-505A. Docs: 01, 02, 03.*

## 6. Security, Privacy & Production Readiness Checklist

42. **Local-First Private Processing:** Raw Mac titles, raw SMS, embeddings, voice STT, and Laya classification stay 100% on your self-hosted hardware; System 2 & Web Search receive only PII-stripped payloads over 0-Day ZDR endpoints.

43. **Zero Lock-In Sovereignty:** 1-click full export (JSON/CSV/Markdown) and full account/data wipe from Day 1.

44. **Automated Quality Assurance:** Every PR must pass all 7 Doc 06 CI gates + Doc 07 PR Reviewer Validation Rubric before merge.
