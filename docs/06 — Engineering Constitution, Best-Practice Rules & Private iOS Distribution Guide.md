# 06 — LifeOS Engineering Constitution, Best-Practice Rules & Private iOS Distribution Guide

## Document Control

1. **Status:** Source of Truth — Mandatory Engineering Law (v3.0 — Frozen)

2. **Audience:** Autonomous Coding Agents, Automated GitHub Action PR Review Skill, and CI/CD Pipeline.

3. **Core Mandate:** The founder will NOT manually read application source code. Therefore, **the compiler, static analyzers, automated test suites, Golden UI snapshots, and strict architectural rules act as the Senior Staff Engineer**. Zero shortcuts, zero placeholders, production-ready from Day 1.

# 1. Strategic Architecture Reasoning: Why Rust + Flutter (Impeller) + Thin Native Bridges

### 1.1 Why Rust for the Backend (Axum + Tokio + SQLx)

When you do not manually inspect code, language strictness is your strongest insurance policy:

1. **Compiler-as-Senior-Reviewer:** Rust eliminates null-pointer crashes, data races, unhandled exceptions, and silent type mismatches at compile time. Combined with #![forbid(unsafe_code)], #![deny(clippy::unwrap_used, clippy::expect_used)], and **SQLx compile-time SQL verification** (every SQL query is validated against the real PostgreSQL schema during compilation), entire classes of runtime production failures physically cannot compile.

2. **Unmatched Performance & Tiny VPS Cost:** Sub-millisecond p99 response latency and ~20–45 MB idle RAM footprint (10x leaner than Node.js/JVM backends), leaving ample VPS RAM for PostgreSQL 16 + TimescaleDB + pgvector + local Laya System 1 inference.

3. **Native AI & ONNX Synergy:** Rust runs ONNX models directly at C++ speed via the ort crate or communicates over local Unix sockets/HTTP with laya[serve] with near-zero serialization overhead.

4. **Zero-Drift API Contracts:** utoipa generates an exact OpenAPI 3.1 schema directly from Rust request/response structs. CI automatically generates the strongly-typed Dart API client for Flutter—if an agent modifies a backend field without updating the mobile/desktop client, the build fails immediately.

### 1.2 Why Flutter (Dart 3 + Impeller) for iOS, macOS, and Future Android

Among cross-platform frameworks evaluated (Flutter, React Native New Arch, Kotlin Multiplatform, Tauri), **Flutter with the** [**Impeller Rendering Engine**](https://docs.flutter.dev/perf/impeller) is the undisputed winner for LifeOS:

1. **True Native 120Hz ProMotion Performance:** Flutter compiles Ahead-Of-Time (AOT) directly to ARM64 machine code with zero JavaScript bridge. As of 2026, Impeller is the exclusive rendering engine on iOS (Metal), default on modern Android (Vulkan), and default on macOS (Metal)—precompiling all shaders at build time to eliminate runtime shader jank and hold locked 120fps (<8.33ms frame budget) on custom biometric rings, countdown timelines, and animations.

2. **One High-Craft UI Codebase for iOS, macOS, AND Future Android:** Build iOS + macOS first; ship Android later with ~85–90% shared UI, state management, offline database, and API client code.

3. **Strict Native Boundary via** **Pigeon****:** Certain OS capabilities strictly require native code (Apple Screen Time APIs, WidgetKit, Live Activities, HealthKit, AppIntents, macOS NSWorkspace daemon; and later Android UsageStatsManager, Health Connect, NotificationListenerService). Rather than fragile untyped strings, all Dart <-> Swift/Kotlin communication MUST use **Flutter Pigeon** type-safe code-generated bindings.

# 2. Rust Backend Engineering Constitution (Mandatory Rules)

### 2.1 Crate & Architecture Standards

4. **Web & Runtime:** axum + tokio + tower-http (tracing, CORS, compression, request-id, timeouts, rate limiting).

5. **Database:** sqlx (PostgreSQL 16 + TimescaleDB + pgvector) with **offline compile-time verified queries (****sqlx::query!****)** and versioned reversible migrations.

6. **Background Jobs & Real-Time:** apalis (Redis/Valkey-backed job queues with retries & dead-letter queue) + native Axum WebSockets for sub-2s Mac <-> iPhone Laser sync.

7. **Contracts & Serialization:** serde + utoipa (OpenAPI 3.1 auto-export) + validator (strict input validation at API edge).

8. **Observability:** tracing + tracing-subscriber (structured JSON logs) + opentelemetry + Sentry error reporting.

### 2.2 Clean Hexagonal Module Architecture (Strict Layer Boundaries)

Every domain module (identity, time_focus, health_habits, finance, knowledge, spiritual_relations, ai_orchestrator, connectors, notifications) MUST follow strict inward dependency flow:

1. domain/ — Pure Rust structs, value objects, deterministic rules (e.g., Priority Formula, Momentum Math, Transfer Deduplication). **Zero database, HTTP, or framework imports allowed.**

2. application/ — Use-case services, trait definitions (ports), transaction orchestration, event emission.

3. infrastructure/ — SQLx repositories, Redis/Valkey adapters, LiteLLM/OpenCode Go client, Laya client, APNs/ClickUp connectors.

4. interface/ — Axum HTTP routers, WebSocket handlers, DTO mapping, OpenAPI utoipa annotations.

### 2.3 Compiler-Enforced Safety & Anti-Bug Laws

Every crate root (lib.rs / main.rs) MUST declare:

1. #![forbid(unsafe_code)]

2. #![deny(clippy::all, clippy::pedantic, clippy::unwrap_used, clippy::expect_used, clippy::panic, clippy::todo, clippy::unimplemented)]

3. **Zero Panics in Production:** Never use .unwrap(), .expect(), panic!(), or unchecked array indexing outside #[cfg(test)]. All errors must flow through typed thiserror domain errors mapped cleanly to RFC 7807 Problem Details HTTP JSON responses.

4. **Exact Financial Precision:** NEVER use f32 or f64 for money, exchange rates, Zakat, or runway calculations. Use rust_decimal::Decimal or integer minor units (i64 piastres/cents) everywhere.

5. **Idempotency Mandate:** Every mutation endpoint that captures external events (Apple Pay Shortcut, SMS webhook, ClickUp sync, HealthKit batch, Biometric webhook) MUST require an Idempotency-Key (or deterministic deduplication hash) so retries never create duplicate transactions or notifications.

6. **Graceful Shutdown & Timeouts:** All external HTTP calls (OpenCode Go, ClickUp, APNs) MUST enforce explicit connect/read timeouts, circuit breakers, and exponential backoff; server handles SIGTERM cleanly by draining in-flight requests and WebSocket connections.

### 2.4 Authentication & Multi-Tenant Security Standard — Cheapest & Simplest

7. **Primary Account Auth:** First-party **Email + Password** hashed with **Argon2id** (argon2 crate, OWASP recommended params) + short-lived **Ed25519 JWT access tokens (15 min)** + **rotating opaque refresh tokens (30 days)** stored securely in iOS/macOS Keychain (and future Android Keystore) via flutter_secure_storage, paired with optional local **Face ID / Touch ID** biometric app unlock (local_auth) and **QR / 6-digit Mac Device Pairing**.

8. **Why This Beats Apple Auth & Auth0/Clerk:**

  1. **$0 Auth Cost Forever:** Zero per-MAU vendor bills (no Auth0, Clerk, or Supabase Auth lock-in).

  2. **100% Exempt from Apple App Store Guideline 4.8:** Per Apple's App Review Guidelines (verified Oct/Nov 2026), apps using exclusively their own first-party email-and-password account system are **exempt** from requiring Sign in with Apple. (Adding Google Sign-In for primary login later would trigger Guideline 4.8 and require adding Sign in with Apple at that time; using Google OAuth strictly as a *secondary connector* for Google Calendar sync does NOT trigger Guideline 4.8.)

  3. **Cross-Platform Simplicity:** Identical flow across iOS, macOS, and future Android with minimal agent code surface.

9. **Password Recovery & Security:** 6-digit single-use reset codes sent via Resend/Brevo free tier (15-min TTL, rate-limited to 5 attempts/hour via Tower + Redis/Valkey).

10. **Multi-Tenant Law:** Every domain table and SQLx query MUST filter by user_id from Day 1.

# 3. Flutter Cross-Platform Engineering Constitution (iOS, macOS & Future Android)

### 3.1 Recommended Production Flutter Stack

11. **Language:** Dart 3+ with strict null safety, pattern matching, sealed classes, and very_good_analysis (zero warnings tolerated).

12. **State Management & DI:** Riverpod (with riverpod_generator) — compile-time safe, testable without BuildContext, clean async loading/error states.

13. **Routing:** go_router with typed routes and deep-link support (for WidgetKit taps, Live Activity buttons, and AppIntents).

14. **Offline-First Local Persistence:** Drift (type-safe SQLite with SQLCipher encryption for sensitive local caches) — guarantees instant app launch and full offline resilience on iPhone & Mac.

15. **Networking & Contracts:** Auto-generated Dart client from Rust OpenAPI 3.1 spec + Dio with JWT refresh interceptor + flutter_secure_storage (iOS Keychain / macOS Keychain / Android Keystore).

16. **Native Platform Bridges:** Pigeon code-generated Swift/Kotlin interfaces inside packages/native_bridge — zero raw untyped MethodChannel string maps allowed.

### 3.2 Feature-First Clean Architecture

17. Organize code by feature (features/today, features/onboarding, features/focus_shield, features/finance, features/health_habits, features/spiritual_relations, features/knowledge, features/war_room), each split into data/, domain/, and presentation/.

18. **Strict Separation of Platform Code:** UI widgets must NEVER import dart:io directly for business decisions. Platform capabilities sit behind clean abstract interfaces (FocusShieldService, BiometricHealthService, FinanceCaptureService, TelemetryService) with concrete Swift (iOS/macOS) and future Kotlin (Android) implementations.

### 3.3 Flutter Performance & Code Hygiene Laws

19. **120fps Frame Budget (<8.33ms):** Aggressive const widget constructors; wrap animated rings, progress bars, and timers in RepaintBoundary; never perform JSON parsing, encryption, or image processing on the UI isolate (offload to Isolate.run).

20. **Zero** **dynamic** **/ Zero Hardcoded Colors or Strings:** strict-casts: true, strict-inference: true, strict-raw-types: true in analysis_options.yaml. Every color, font size, radius, and spacing value MUST come from generated LifeOSTokens (tokens.json). Every user-visible string MUST use ARB localization files (app_en.arb, app_ar.arb) to guarantee future bilingual & RTL cleanliness.

21. **Platform-Adaptive Polish (So It Feels Truly Native):**

  1. Respect iOS native physics (BouncingScrollPhysics), swipe-back edge navigation, haptic feedback (HapticFeedback.lightImpact on habit check-ins, selectionClick on triage confirm), and Cupertino-grade sheets/pickers on iOS.

  2. Automatically adapt to Material 3 navigation patterns and edge-to-edge system bars on Android.

  3. On macOS, support native menu bar shortcuts (Cmd+K, Cmd+Shift+Space), hover states, trackpad scrolling, and responsive 3-column desktop layouts.

### 3.4 Mandatory Thin Native Modules (Where OS Mandates Native Code)

| Capability | iOS Implementation (Swift — Phase 1–3) | macOS Implementation (Swift — Phase 1) | Future Android Implementation (Kotlin — Post-V1) |
| --- | --- | --- | --- |
| **App & Site Blocking** | FamilyControls, DeviceActivity, ManagedSettings + SwiftUI Shield Extension | Network Extension / Local Hosts Daemon + Browser Extension | UsageStatsManager + AccessibilityService overlay shield |
| **Background Telemetry** | DeviceActivityReport + App usage thresholds | Lightweight Native Swift LaunchAgent (NSWorkspace + Accessibility API) | UsageStatsManager foreground event poller |
| **Lock Screen / Ambient UI** | SwiftUI WidgetKit + ActivityKit Dynamic Island Live Activity | Native MenuBarExtra / System Tray countdown pill | Glance App Widgets + Ongoing Foreground Notification |
| **Health & Wearables** | Native HealthKit background observer + CoreBluetooth | Reads synced context from Rust backend | Google Health Connect SDK + BLE adapter |
| **Automated Finance Capture** | Swift AppIntents (Apple Pay Tap-to-Pay + SMS Shortcuts trigger) | Global Hotkey Quick Capture | NotificationListenerService + SMS broadcast receiver (direct zero-Shortcut bank/InstaPay/VF-Cash capture!) |

# 4. Automated CI Quality Gates & "Zero-Code-Reading" PR Review Laws

Because the founder does not read code, **no Pull Request may merge to** **main** **unless ALL 7 automated gates are green**:

1. **Gate 1 — Compiler & Static Analysis (Zero Warnings):**

  1. Rust: cargo fmt --check, cargo clippy --all-targets --all-features -- -D warnings, cargo sqlx prepare --check.

  2. Flutter: dart format --set-exit-if-changed, flutter analyze --fatal-infos, pigeon contract sync check.

  3. Swift (iOS/macOS extensions): xcodebuild strict concurrency & zero warning check.

2. **Gate 2 — Automated Test Coverage:**

  1. Minimum **80% line coverage** on Rust domain/ & application/ crates (100% required on Priority Engine, Finance Ledger math, Transfer Deduplication, and Egyptian SMS Parser fixtures).

  2. Real PostgreSQL + TimescaleDB + Redis integration tests via Testcontainers (no mocked-only database tests).

  3. Flutter unit + widget tests covering every state transition (Loading, Empty, Populated, Offline, Error).

3. **Gate 3 — Golden Visual Regression Tests (UI Proof Without Reading Code):**

  1. Every key Flutter screen (Today Home, Morning Ritual, Finance Triage Sheet, Focus Shield, Evening Memory Strip, macOS War Room) MUST include automated **Golden Screenshot Tests** rendered in **3 variants: Dark Mode (EN), Light Mode (EN), and Dark Mode RTL (AR)**.

  2. CI uploads visual diffs directly into the PR comment so the founder (or PR review agent) can verify visual polish in 10 seconds without reading a single line of Dart.

4. **Gate 4 — Contract Drift Protection:**

  1. CI regenerates OpenAPI 3.1 from Rust + Dart client + Pigeon bindings and fails if git diff is non-empty.

5. **Gate 5 — Security & Supply-Chain Audit:**

  1. cargo audit + cargo deny (zero known CVEs, license check), gitleaks secret scanner (zero API keys/tokens in repo), and automated PII redaction test confirming no bank account/phone/raw SMS reaches OpenCode Go.

6. **Gate 6 — Anti-Slop Agent Rules (Enforced by GitHub Action PR Review Skill):**

  1. Reject any PR containing TODO, FIXME, stubbed/fake responses, commented-out tests, hardcoded hex colors, missing error states, or scope creep outside the assigned TASK-XXX.

  2. Enforce atomic PR sizing (target under 800 changed lines of hand-written code excluding generated files).

7. **Gate 7 — Production Deploy Smoke Check:**

  1. Docker multi-stage Rust image builds cleanly (distroless/alpine runtime <40MB), passes /health/live and /health/ready checks, and verifies reversible DB migrations.

# 5. Private iOS Installation (No App Store Yet) + Day-1 App Store Readiness Guide

You do NOT need to publish LifeOS to the public App Store to install and run it daily on your own iPhone—**and** you can engineer it from Day 1 so publishing later requires zero rewrites.

### 5.1 Critical Apple Technical Detail: The FamilyControls Entitlement

Because LifeOS uses Apple's native Screen Time API (FamilyControls, DeviceActivity, ManagedSettings) to block apps on iPhone, Apple splits this capability into two tiers ([Apple Family Controls Documentation](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement)):

1. **Development Entitlement (****com.apple.developer.family-controls.development****):** Available **immediately** with an Apple Developer Program membership ($99/year). Zero Apple approval wait. Works for local Xcode / direct device installs on your own iPhone.

2. **Distribution Entitlement (****Family Controls (Distribution)****):** Required before uploading builds to **TestFlight**, **Ad Hoc**, or the **App Store**. Apple reviews this manually (typically 4 business days to 2–3 weeks). **Crucial gotcha:** You MUST submit the request for the **main app bundle ID AND separately for every Screen Time app extension bundle ID** (DeviceActivityMonitor, ShieldConfiguration, ShieldAction).

### 5.2 The 3-Stage Private-First Distribution Pipeline

| Stage | How You Install on Your iPhone | Validity & Effort | Publicly Visible? | When to Use |
| --- | --- | --- | --- | --- |
| **Stage 1: Direct Dev Build (Day 1 — Immediate)** | Build via Xcode or xcrun devicectl device install app over USB or local Wi-Fi from your MacBook. | Valid **1 full year** (with paid Apple Developer account; 7 days if free). Zero Apple review wait. | **No** (100% private on your phone) | Immediately during Phase 1 MVP development while waiting for FamilyControls Distribution approval. |
| **Stage 2: Private Internal TestFlight (Recommended Daily Driver)** | GitHub Actions + fastlane builds & uploads IPA to App Store Connect -> you tap **Update** inside Apple's **TestFlight** app OTA on your iPhone. | **90 days per build**, instant OTA updates, **zero App Review required** for Internal Testers (up to 100 team members). | **No** (Completely hidden from App Store search & public) | As soon as Apple approves FamilyControls (Distribution)—your seamless, automated private release channel. |
| **Stage 3: 1-Click Public App Store Launch (Whenever Ready)** | Promote an existing verified TestFlight build directly to App Store Review. | Permanent global distribution. | **Yes** (Only when you explicitly decide) | Whenever you decide to launch LifeOS publicly or to paying users. |

*(Fallback Private OTA Option:* *Ad Hoc Provisioning Profile* *lets you sign an IPA for up to 100 registered device UDIDs valid for 1 year and install via a private HTTPS* *itms-services://* *link or Apple Configurator without touching TestFlight at all—also requires approved* *FamilyControls (Distribution)* *once Screen Time is active.)*

### 5.3 App Store Readiness Checklist (Baked In From Day 1 — Zero Rework Later)

Even while running privately, agents MUST enforce every Apple App Store Review requirement from Day 1:

1. **Privacy Manifest (****PrivacyInfo.xcprivacy****):** Declare all Required Reason APIs (UserDefaults, file timestamps, disk space) and exact HealthKit/Screen Time data disclosures.

2. **In-App Account Deletion (Apple Guideline 5.1.1(v)) + Zero-4.8-Trigger Auth:** Keep primary auth strictly first-party Email + Password (exempt from Guideline 4.8) and ship a complete working Delete Account & All Data + Export All Data flow in Settings from Phase 0.

3. **Clear Permission Pre-Prompts & Usage Strings (****Info.plist****):** Human-friendly explanations for NSHealthShareUsageDescription, NSHealthUpdateUsageDescription, NSLocationWhenInUseUsageDescription (for prayer times), and NSPhotoLibraryUsageDescription (for Memory Strip photos).

4. **HealthKit & Medical Disclaimer Compliance:** Explicit non-diagnostic wellness disclaimer on the Health module; never send HealthKit data to ad networks or non-ZDR AI endpoints.

5. **macOS Notarization & Hardened Runtime:** Sign macOS builds with Developer ID + Apple Notarization via notarytool so macOS Gatekeeper runs the app cleanly without security warnings (and supports direct .dmg distribution outside the Mac App Store if desired, which is also required for unrestricted Accessibility telemetry).

6. **Zero Private APIs:** Strictly use official Apple SDKs (FamilyControls, HealthKit, AppIntents, WidgetKit, ActivityKit) so Apple Review passes on the first try whenever you choose to publish.

# 6. Cost-Optimized Production Infrastructure Blueprint (~$17–$20/Month Total)

LifeOS is intentionally engineered to deliver flagship AI, biometric, financial, and multimodal performance at solo-founder personal cost:

| Component | Recommended Cheapest-Best Choice (2026) | Est. Monthly Cost | Why It Wins |
| --- | --- | --- | --- |
| **Core VPS (Rust + Postgres 16 + TimescaleDB + pgvector + Redis/Valkey + Laya + LiteLLM + LiveKit)** | **Hetzner Cloud CX33** (4 vCPU, 8 GB RAM, 80 GB NVMe, 20 TB traffic) — or existing Contabo/DO VPS | **~€6.49/mo (~$7)** | Rust's ~35 MB RAM footprint leaves >6 GB RAM free for Postgres, local Laya, local Qwen3 embeddings, and LiveKit on one box. |
| **Deployment PaaS** | **Coolify v4** (Self-hosted, Apache 2.0) | **$0** | Automated GitHub deploys, SSL/TLS, container health checks, and scheduled backups with zero PaaS markup. |
| **System 2 Frontier AI** | **OpenCode Go** ($10/mo plan, 0-Day ZDR models, off-peak Weekly Reviews) | **$10/mo** | Shared rolling pool stretched 2x via local Laya filtering + off-peak scheduling + 5,500-token Smart Memory budget. |
| **System 1 AI + Embeddings + Voice STT** | Local **Laya** + Local **Qwen3-Embedding-0.6B** + Local **whisper-large-v3-turbo / sherpa-onnx** | **$0** | Zero per-token API charges, ~33–140ms latency, 100% private telemetry. |
| **Object Storage & Encrypted Backups** | **Cloudflare R2** (10 GB free storage, $0 egress) | **$0** | Stores Memory Strip photos and daily encrypted pg_dump backups for free. |
| **Push Notifications** | Direct **APNs HTTP/2** from Rust (a2 crate; FCM later for Android) | **$0** | Eliminates Firebase/OneSignal SaaS fees and keeps notification latency sub-second. |
| **Web Search & Social/Classifieds Valuation** | **Brave Search API** ($5/mo free credit) + **SearXNG** ($0) + **Bright Data Web MCP** (5,000 free reqs/mo) + **Apify MCP** ($5/mo free credit) | **$0** | 30-day asset valuation cache keeps personal queries cleanly inside free tiers. |
| **Transactional Email (Password Reset)** | **Resend / Brevo Free Tier** (up to 3,000 emails/mo) | **$0** | Zero cost for solo/beta password recovery and security alerts. |
| **Apple Developer Program** | Paid Membership (already owned / $99/yr) | **~$8.25/mo amortized** | Unlocks 1-year Dev installs, Private Internal TestFlight OTA, FamilyControls, HealthKit, and macOS Notarization. |

**Total Ongoing Server + AI Running Cost:** **~$17/month** (excluding annual Apple Developer membership).
