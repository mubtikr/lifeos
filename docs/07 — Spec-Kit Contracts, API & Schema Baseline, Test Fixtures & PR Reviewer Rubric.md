# 07 — Spec-Kit Contracts, API & Schema Baseline, Test Fixtures & PR Reviewer Rubric

### Document Control

1. **Status:** Source of Truth (v3.1 — Frozen)

2. **Purpose:** Authoritative machine-grade engineering contracts consumed by Spec-Kit (constitution.md, plan.md, TASKS.md), autonomous coding agents, and the automated GitHub Action PR Reviewer.

3. **Rule of Precedence:** Whenever a coding agent needs an exact table name, column type, endpoint path, Pigeon interface name, or test fixture, **this document is authoritative**.

## 1. Monorepo Target Directory Contract (Allowed PR Scope Map)

Every ClickUp task explicitly specifies which directories a PR is permitted to touch:

1. backend/crates/domain/ — Pure zero-IO Rust structs, math, Priority Engine, Momentum, Slot Scorer, Allocation Guardrails, Egyptian SMS Regex Parser.

2. backend/crates/application/ — Use-case services, repository/connector traits, domain event emission.

3. backend/crates/infrastructure/ — SQLx Postgres/TimescaleDB/pgvector repos, Redis/Valkey apalis workers, Laya client, LiteLLM/OpenCode Go client, Brave/SearXNG, Bright Data/Apify MCP, rmcp Universal MCP Host, LiveKit/Whisper sensory workers, APNs a2 client.

4. backend/crates/interface/ — Axum HTTP routers, WebSocket hub, DTOs, utoipa OpenAPI 3.1 generator, RFC 7807 error mapper.

5. backend/migrations/ — Versioned reversible SQLx migrations + .sqlx/ offline metadata.

6. services/laya-service/ — Containerized Python laya[serve] + weekly CPU fine-tuning runner + local Qwen3-Embedding-0.6B ONNX runner.

7. packages/design-tokens/ — Canonical tokens.json + generators for Flutter LifeOSTokens and SwiftUI extensions.

8. client/packages/lifeos_ui/ — Shared Flutter Design System widgets, 5-state skeletons, RTL components, and Golden Test harness.

9. client/packages/native_bridge/ — Pigeon schemas generating strongly-typed Dart <-> Swift/Kotlin bindings.

10. client/packages/api_client/ — Auto-generated Dart client from Rust OpenAPI 3.1 (never hand-edited).

11. client/apps/lifeos_app/ — Unified Flutter (Impeller) app targeting iOS, macOS, and future Android (features/*).

12. client/apps/lifeos_app/ios/ — Thin Swift App Extensions (FamilyControls/DeviceActivity/ManagedSettings, WidgetKit, ActivityKit, HealthKit, AppIntents, EventKit).

13. client/apps/lifeos_app/macos/ — Thin Swift LaunchAgent (NSWorkspace/Accessibility poller, ScreenCaptureKit meeting audio, local stdio MCP bridge, MenuBarExtra).

## 2. Authoritative PostgreSQL 16 + TimescaleDB + pgvector Schema Baseline

All 46 core tables MUST include id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL (leading composite index on (user_id, ...)), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), and updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW() where mutable. Monetary fields MUST use NUMERIC(18,4). Embeddings MUST use VECTOR(1024).

| Domain Module | Authoritative Tables & Key Columns |
| --- | --- |
| **Auth & Devices** | users (email UNIQUE, password_hash_argon2id, display_name, timezone, locale, grace_mode_until), refresh_tokens (token_hash, device_id, expires_at, revoked_at), password_reset_codes (code_hash, expires_at, attempts), devices (platform: ios\|macos\|android, apns_token, pairing_code_hash, last_seen_at). |
| **Module 1 (Identity)** | identity_profiles (anti_vision_narrative, anti_vision_vector VECTOR(1024), vision_3yr JSONB, identity_statements TEXT[], active_season_name, season_weights JSONB, chronotype_preset), life_pillars (pillar_key, weekly_floor_target JSONB, current_floor_status), goals (parent_id, pillar_id, hierarchy_level, title, metric_target NUMERIC(18,4), metric_current NUMERIC(18,4), metric_source_type: manual\|internal_module\|mcp_tool, mcp_binding_id UUID NULL). |
| **Module 2 (Time, Focus & Calendar)** | daily_highlights (date, title, category: urgency\|satisfaction\|joy, scheduled_start, scheduled_end, status, blocker_tag), memory_anchors (date, sentence, photo_r2_key, energy_rating SMALLINT, focus_rating SMALLINT), laser_sessions (highlight_id, started_at, ended_at, mode: standard\|deep_lock\|research, bypass_logs JSONB), activity_sessions (TimescaleDB hypertable: started_at, duration_sec, device_id, app_bundle_id, sanitized_domain, focus_class, client_event_id UNIQUE), calendar_proposals (source_module, title, cognitive_profile, proposed_start, proposed_end, rationale, status: pending\|approved\|shifted\|dismissed, external_event_id, lifeos_event_id), calendar_auto_rules (rule_type, enabled, buffer_minutes). |
| **Module 3 (Health & Habits)** | biometric_samples (TimescaleDB hypertable: recorded_at, metric_type, value DOUBLE PRECISION, unit, source, client_event_id UNIQUE), daily_readiness (date, score SMALLINT, is_calibrating BOOLEAN, subjective_score SMALLINT, breakdown JSONB), health_conditions (condition_name, category, severity, safety_constraints JSONB, active BOOLEAN), habits (pillar_id, primary_category_id UUID NULL, title, anchor_event, seed_action, target_action, stage: incubator\|seed\|sprout\|rooted\|maintenance, momentum_score NUMERIC(5,2)), habit_logs (habit_id, date, status: done\|skipped\|grace, client_event_id UNIQUE), health_regimens (name, regimen_type: prescription_critical\|daily_supplement\|temporary_course\|as_needed_prn, active_ingredients TEXT[], dosage_amount NUMERIC(10,3), dosage_unit, timing_anchor, food_rule: empty_stomach\|with_meal\|with_fatty_meal\|any, fasted_buffer_min SMALLINT, brand_consistency_required BOOLEAN, pills_remaining SMALLINT, pack_size SMALLINT, refill_threshold_days SMALLINT, estimated_pack_cost_egp NUMERIC(18,4), primary_category_id UUID NULL, active BOOLEAN), regimen_logs (regimen_id, scheduled_for, taken_at, status: taken\|skipped\|late\|missed, shifted_by_conflict BOOLEAN, notes, client_event_id UNIQUE), health_lab_results (panel_name, biomarker_key, value NUMERIC(12,4), unit, ref_low NUMERIC(12,4), ref_high NUMERIC(12,4), tested_at, next_due_date, notes). |
| **Module 4 (Finance & Assets)** | accounts (name, account_type, currency CHAR(3), balance NUMERIC(18,4)), transactions (account_id, primary_category_id UUID NULL, direction: debit\|credit\|transfer, amount NUMERIC(18,4), currency CHAR(3), egp_equivalent NUMERIC(18,4), intent_bucket, merchant, counterparty, raw_source, triage_status: auto\|pending_review\|confirmed, impulse_flag BOOLEAN, asset_id UUID NULL, asset_expense_type, transfer_pair_id UUID NULL, idempotency_key UNIQUE), budgets (primary_category_id UUID NULL, intent_bucket, monthly_limit NUMERIC(18,4), currency), assets (asset_class, make, model, year, metadata JSONB, purchase_price NUMERIC(18,4), liquidity_tier, asset_behavior, market_value_low NUMERIC(18,4), market_value_median NUMERIC(18,4), market_value_high NUMERIC(18,4), last_valued_at), asset_valuations (asset_id, valued_at, low/median/high NUMERIC(18,4), sample_count, source_urls JSONB), asset_maintenance_schedules (asset_id, task_name, interval_km, interval_days, next_due_date), asset_goals (target_title, trade_in_asset_id UUID NULL, target_median_price NUMERIC(18,4), safe_to_buy_verdict, guardrail_report JSONB). Note: transactions and budgets also include primary_category_id UUID NULL referencing life_categories.id. |
| **Module 5 (Knowledge & Subs)** | life_categories (pillar_id, parent_category_id UUID NULL, name, slug, icon_key, color_override_hex NULL, is_pinned_hub BOOLEAN, UNIQUE(user_id, slug)), entity_categories (entity_type: knowledge_item\|subscription\|transaction\|habit\|goal\|external_task\|memory_fact, entity_id UUID, category_id UUID, is_primary BOOLEAN, UNIQUE(user_id, entity_type, entity_id, category_id)), knowledge_items (primary_category_id UUID NULL, item_type, title, topics TEXT[], progress_pct, goal_relevance_score, embedding VECTOR(1024)), knowledge_experiments (knowledge_item_id, experiment_type, linked_entity_id, status), knowledge_chunks (knowledge_item_id, content, tsv TSVECTOR, embedding VECTOR(1024)), subscriptions (primary_category_id UUID NULL, provider_name, cost NUMERIC(18,4), currency, billing_cycle, next_renewal_date, last_30d_usage_min, active BOOLEAN), subscription_catalog_items (subscription_id, course_title, url, topics TEXT[], embedding VECTOR(1024)), acquisition_recommendations (query_topic, tier_resolved, free_option JSONB, paid_option JSONB, budget_ok BOOLEAN). Note: knowledge_items, subscriptions, goals, and habits also include primary_category_id UUID NULL referencing life_categories.id. |
| **Module 6 (Spiritual & Relations)** | prayer_logs (date, prayer_name: fajr\|dhuhr\|asr\|maghrib\|isha, status: congregation\|ontime\|late\|missed, client_event_id UNIQUE), relationships (name, ring: household\|close_kin\|extended_kin\|mentors\|professional_network, cadence_days, last_contact_at, notes_encrypted, communication_style), relationship_interactions (relationship_id, interaction_type, occurred_at, summary), commitments (relationship_id, direction: owed_by_me\|waiting_for, description, due_date, status, source_session_id, linked_task_id). |
| **AI Memory, Laya & Integrations** | laya_feedback_samples (schema_name, state_json JSONB, predicted_label, confirmed_label, used_in_training BOOLEAN), memory_core_blocks (content_md, token_count), memory_facts (pillar_key, fact_text, tsv TSVECTOR, embedding VECTOR(1024), importance NUMERIC(4,3), valid_from, valid_until, superseded_by UUID NULL, source_modality, source_device_id, participants TEXT[], raw_media_purged_at), memory_edges (from_fact_id, to_fact_id, relation_type, valid_from, valid_until), memory_episodes (period_start, period_end, summary_text, source_modality, embedding VECTOR(1024)), external_tasks (connector_id, workspace_tag, external_id, pillar_key, title, due_at, status), mcp_servers (name, transport: streamable_http\|mac_stdio, endpoint_or_cmd, auth_encrypted, subscriptions_enabled BOOLEAN), mcp_tools_cache (server_id, tool_name, description, input_schema JSONB, read_only_hint BOOLEAN, embedding VECTOR(1024)), mcp_goal_bindings (goal_id, server_id, metric_tool, jsonpath_expr, analysis_tools TEXT[], poll_interval_min), mcp_metric_snapshots (binding_id, recorded_at, metric_value NUMERIC(18,4)), sensory_devices (device_name, modality, mute_schedules JSONB, status), ambient_sessions (device_id, started_at, ended_at, raw_purged_at), meeting_transcripts (session_id, summary_json JSONB, participants TEXT[]), speaker_profiles (relationship_id, local_voiceprint_encrypted, opt_in_consent_at). |

## 3. Authoritative API, WebSocket, Event Bus & Pigeon Interface Contracts

### 3.1 REST & WebSocket Conventions

1. **Prefix:** /api/v1/* (OpenAPI 3.1 served at /api/v1/openapi.json in dev/CI).

2. **Error Format:** Strict **RFC 7807 Problem Details** ({ type, title, status, detail, instance, code }).

3. **Headers:** Authorization: Bearer <jwt>, X-Device-Id: <uuid>, Idempotency-Key: <uuid> (mandatory on all capture/webhook POSTs).

4. **WebSocket:** GET /api/v1/ws (authenticated JWT room per user_id), delivering typed JSON envelopes: laser.sync, triage.new, proposal.new, mcp.stdio_request, mcp.stdio_response, sensory.status_changed.

### 3.2 Pigeon Native Bridge Contracts (client/packages/native_bridge/pigeons/)

5. LocalAuthService: isBiometricAvailable(), authenticateWithBiometrics(reason)

6. FocusShieldService: requestAuthorization(), applyShield(bundleIds, domains, mode), clearShield(), grantEmergencyPass(minutes, reason)

7. WidgetLiveActivityService: updateHighlightSnapshot(json), startLaserLiveActivity(title, endsAt), endLaserLiveActivity()

8. BiometricHealthService: requestPermissions(), fetchRecentSamples(sinceIso), enableBackgroundObserver()

9. FinanceCaptureService: registerAppIntents(), fetchPendingShortcutEvents(), exportShortcutTemplateUrl(type)

10. CalendarWriteService: requestCalendarAccess(), listBusyIntervals(startIso, endIso), upsertLifeOsEvent(eventDto), deleteLifeOsEvent(lifeosEventId)

11. MacTelemetryService: requestAccessibilityPermission(), startPoller(), stopPoller(), flushBufferedSessions()

12. MacSensoryAndMcpService: startMeetingAudioCapture(), stopMeetingAudioCapture(), invokeLocalStdioMcp(serverId, toolName, argsJson)

### 3.3 Domain Event Bus Names (Redis/Valkey Streams -> apalis Workers)

identity.season_changed, highlight.locked, highlight.completed, laser.state_changed, telemetry.drift_detected, prayer.approaching, transaction.captured, subscription.detected, biometric.anomaly, readiness.computed, habit.missed_consecutive, task.synced, calendar.proposal_created, asset.maintenance_due, mcp.metric_updated, meeting.distilled, commitment.created, regimen.taken, regimen.missed_critical, regimen.interaction_warning, regimen.refill_due, category.assigned.

## 4. Canonical Verification Test Fixtures (Mandatory in Automated Tests)

### 4.1 Egyptian Finance SMS Parser Fixtures (TASK-203A — 100% Accuracy Required)

13. **Banque Misr Debit (AR):** "تم خصم مبلغ 450.00 ج.م من بطاقتك المنتهية بـ 4821 لدى ZAYED COFFEE الرصيد المتاح 12,350.50 ج.م" -> debit | 450.00 | EGP | ZAYED COFFEE

14. **Banque Misr Credit (EN):** "Your account ending 9912 has been credited with EGP 25,000.00. Available balance EGP 41,200.00" -> credit | 25000.00 | EGP

15. **CIB Card Purchase (EN):** "Your CIB card ending 1104 was used for EGP 1,240.75 at WATANIYA PETROL on 12/12/2026" -> debit | 1240.75 | EGP | WATANIYA PETROL (also matches Vehicle TCO fuel_petrol)

16. **NBE Debit (AR):** "تم سحب مبلغ 800 جم من حسابكم لدى البنك الاهلي المصري" -> debit | 800.00 | EGP

17. **InstaPay Outgoing (EN):** "InstaPay: You transferred EGP 1,500.00 to ahmed.ali@instapay Ref 982341" -> debit | 1500.00 | EGP | ahmed.ali@instapay

18. **InstaPay Incoming (AR):** "انستاباي: تم ايداع مبلغ 3,200.00 جنيه من mohamed@instapay في حسابك" -> credit | 3200.00 | EGP | mohamed@instapay

19. **Vodafone Cash Outgoing (AR):** "تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح. رصيدك الحالي 1,120 جنيه" -> debit | 350.00 | EGP | 01012345678

20. **Vodafone Cash Deposit (AR):** "تم ايداع مبلغ 2,000 جنيه في محفظة فودافون كاش بنجاح" -> credit | 2000.00 | EGP

21. **USD SaaS Charge (EN):** "Card 4821 charged USD 10.00 at OPENCODE.AI" -> debit | 10.00 | USD | OPENCODE.AI (flags subscription.detected)

22. **Internal Self-Transfer Pair (Dedup Test):** Bank Debit 2,000.00 EGP to Vodafone Cash + Vodafone Cash Credit 2,000.00 EGP within 10 minutes -> MUST link via transfer_pair_id with intent_bucket = "internal_transfer" and **0 net spending impact**.

### 4.2 Egyptian Classifieds Market Valuation Sanitizer Fixtures (TASK-503A)

23. **Reject (Installment/Down Payment):** "سبرانزا A113 موديل 2012 مقدم 65,000 وقسط شهري" (raw_price = 65000) -> is_installment_or_junk = true (excluded).

24. **Reject (Dummy Price):** "Speranza A113 2012 فابريكا" (raw_price = 1 or 123456) -> excluded.

25. **Accept (Valid Cash Band):** 5 listings [245000, 260000, 265000, 275000, 290000] -> Low = 245000, Median = 265000, High = 290000.

26. **Anti-Overextension Guardrail Test:** User Net Worth = 600,000 EGP, Liquid Cash = 350,000 EGP, Monthly Essential Expenses = 20,000 EGP (6-month floor = 120,000 EGP), Target Car = 450,000 EGP, Current Car Resale = 260,000 EGP -> Car would be 75% of Net Worth (>30% cap) -> Verdict MUST be **BLOCKED_OVEREXTENDED** with exact Safe-to-Buy Net Worth (1,500,000 EGP).

### 4.3 Priority Engine & Floor Guard Fixtures (TASK-403)

27. **Case A (All Floors Green):** Business MVP task (GoalImpact=0.95) MUST outrank General History book (GoalImpact=0.20).

28. **Case B (Relational Floor Breached — Parent/Uncle Overdue >14d):** 10-min Family Call MUST outrank medium-priority Business Admin task.

29. **Case C (Low Readiness = 42%):** High-friction Architecture Rewrite MUST be downgraded/deferred below Light Admin & Recovery Walk.

### 4.4 Bilingual Meeting Utterance Gatekeeper Fixtures (TASK-507A)

30. "تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله" -> commitment_by_me, worth_remembering = true -> emits Level 1 ClickUp/Calendar Proposal.

31. "دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة" -> commitment_to_me, worth_remembering = true -> adds to Waiting-For.

32. "الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟" -> casual_smalltalk, worth_remembering = false -> dropped immediately from RAM (0 System 2 tokens spent).

### 4.5 Medication/Supplement Timing & Unified Category Hub Fixtures (TASK-304A, TASK-402A)

33. **Fasted Buffer Fixture:** User logs Levothyroxine 50mcg (active_ingredients: ["levothyroxine"], food_rule: empty_stomach, fasted_buffer_min: 45) at 07:00 -> Engine returns safe_coffee_meal_at = 07:45.

34. **4-Hour Mineral Conflict Fixture:** User adds Limitless Man (active_ingredients: ["calcium", "iron", "magnesium", "zinc", "vitamin_d"]) scheduled at 08:00 while Levothyroxine is at 07:00 -> Deterministic Rust guard MUST flag **ABSORPTION_CONFLICT** (>= 4h gap required) and propose shifting Limitless Man + Omega-3 (with_fatty_meal) to Lunch (>= 11:00) and Magnesium to Pre-Sleep.

35. **Dynamic Late-Dose Ripple Shift Fixture:** User logs Levothyroxine late at 10:30 -> Engine automatically shifts today's Limitless Man reminder from 13:00 to 14:30 (taken_at + 4h) and logs shifted_by_conflict = true.

36. **Refill & Pharmacy Sync Fixture:** pills_remaining = 8; user taps Taken -> decrements to 7 (<= refill_threshold_days) -> emits regimen.refill_due; subsequent SMS "Card 4821 used for EGP 265.00 at EL EZABY PHARMACY" tags primary_category_id = health_supplements and surfaces 1-tap restock (+30 pills).

37. **Unified Category Hub Fixture (Religion):** User attaches 2 books, 1 active subscription course, 1 Quran micro-habit, and 1 bookstore transaction (350 EGP) to category = religion -> GET /api/v1/categories/:id/hub returns all 4 aggregated sections accurately with exact 350.0000 EGP total investment.

## 5. Automated PR Reviewer Validation Rubric (For GitHub Action Review Skill)

Every PR opened by an autonomous coding agent is automatically graded PASS / REQUEST CHANGES against these 6 non-negotiable categories:

1. **1. Scope & Integrity (Doc 09 v3.4):** Touches ONLY paths allowed by the assigned TASK-XXX; zero unrelated refactors. **No line-count cap** — a PR may be as long as the work genuinely requires, and no code or test may be removed merely to shrink a diff; any test/code removal done to fit a size limit is a blocking zero-slop/functional-verification finding (the former "<800 hand-written lines" rule is deleted).

2. **2. Rust & Database Discipline:** #![forbid(unsafe_code)], zero .unwrap()/.expect()/panic!() outside tests, exact rust_decimal::Decimal / NUMERIC(18,4) on finance, user_id filter on every SQL query, offline .sqlx metadata updated, Testcontainers integration test present.

3. **3. Flutter UI/UX Compliance (Doc 01 §8 & Doc 09 v3.11 — blocking unless proven):**
   - **Design review oracle:** PR cites the existing **Impeccable** references applied (`operate.md`, `mode-operate.md`, `critique-rubric.md`, `adapt.native.md`, `ios.md`, `android.md`, `harden.md`, `clarify.md`, `layout.md`, `typeset.md`, `animate.md`) alongside `ui-ux-pro-max` routing; evidence covers states/interaction, hierarchy, typography roles, accent restraint, motion + reduced motion, native conventions, structural mobile/desktop window-class adaptation, WCAG AA contrast, touch targets (44pt iOS/48dp Android), focus-visible and 1.3× Dynamic Type.
   - **Tokens & states:** zero hardcoded hex colors/spacing/radii/font sizes (uses `LifeOSTokens` and generated tokens); all 5 states implemented (Loading shimmer + Reduce Motion fallback, Empty, Populated, Offline, Error); directional RTL widgets (`EdgeInsetsDirectional`, bidi helpers); RepaintBoundary on timers/rings; Home screen ≤ 4 top-level cards and ≤ 1 Dawn Gold primary CTA per viewport.
   - **Localization completeness gate (Doc 09 v3.11):** `ux-writing-arabic` review + fix table recorded; EN/AR key/placeholder parity across shared ARB, feature-local strings and native resources; zero untranslated English (identical-value allowlist only); ICU plural/select for count keys; locale number/date/currency formatting; bidi isolation; RTL icon direction; EN/AR RTL dark/light/1.3× golden or screenshot evidence.
   - **Visibility / truthfulness gate (Doc 09 v3.11):** route/surface visibility test passes and every `GoRoute` + off-router surface (sheet/dialog/palette/popover/banner) maps to a reachable entry or explicit platform-gated state in the catalog + `docs/10` matrix; no orphan route, dead control or fake affordance; new routes/screens include entry, platform gating, accessibility, states, back semantics and tests.
   - **Golden/screenshot evidence:** real-font goldens cover Obsidian Dark EN, Warm Paper Light EN, Obsidian Dark RTL AR (+ 1.3×); real-data device screenshots are embedded in the PR body only (never committed, never golden renders as device evidence).

4. **4. Security & Privacy Compliance:** Zero secrets (gitleaks), PII redaction verified before any outbound System 2 or Web Search call, zero raw audio persisted on sensory tasks, approval-gated writes on Calendar Supervisor & MCP write tools.

5. **5. Functional Verification:** Every Given / When / Then acceptance criterion in the ClickUp task has a matching automated test asserting real behavior (no mocked-away assertions or skipped tests).

6. **6. Zero-Slop Check:** Zero TODO, FIXME, unimplemented!(), placeholder lorem ipsum, or fake hardcoded data returned by production endpoints.

## 6. Complete Supporting UX Flows Specification (Companion to Doc 01 — Zero Missing Screens)

### 6.1 First-Run Flow: Email+Password Auth, Device Pairing & Progressive OS Permissions

38. **Obsidian Login & Sign-Up Screen:** First-party **Email + Password** (Argon2id + rotating Ed25519 JWT; $0 vendor cost, 100% Apple Guideline 4.8 exempt), 6-digit email Password Reset flow, and optional local **Face ID / Touch ID App Lock** toggle (local_auth).

39. **Mac-to-iPhone Device Pairing Sheet:** 1-tap QR code scan or 6-digit code entry to pair macOS Companion with the same user account and verify sub-2s WebSocket sync.

40. **Progressive Permission Pre-Prompts (Never Cold OS Popups):** Calm contextual explanation cards shown *only when activating a feature* for Notifications, Location (prayer times), FamilyControls / Screen Time, HealthKit, and macOS Accessibility + ScreenCaptureKit. Every card provides a graceful **Denied-State Recovery Banner** (1-tap deep link to OS Settings) plus a clear fallback mode (e.g., manual subjective readiness if HealthKit is skipped).

### 6.2 Guided iOS Finance Automation Setup Wizard (Egypt / MENA)

41. Step-by-step wizard inside Finance Settings guiding the user through iOS Personal Automations for **Apple Pay Tap-to-Pay** and **Egyptian Bank / InstaPay / Vodafone Cash SMS** (Banque Misr, CIB, NBE, QNB, InstaPay, VF-Cash).

42. Provides 1-tap downloadable .shortcut templates plus an interactive **"Test SMS Parser" Sandbox Box** where pasting any Arabic or English SMS previews parsed amount, wallet, and Laya classification live.

### 6.3 Knowledge Library, Active Subscriptions & 4-Tier Acquisition ROI UI

43. Expands the Knowledge Library screen into 3 clean sub-tabs:

44. **1. Owned:** Physical/digital books, courses, and skills ranked by Goal Relevance Score + 1-tap Read-to-Action Experiment button.

45. **2. Active Subscriptions:** Auto-synced from Module 4 Finance with indexed included-courses badge, 30-day usage meter, and **5-Day Unused Subscription Renewal Audit Card** (*Queue top course vs. Cancel & save X EGP/yr*).

46. **3. Value Search:** Renders the **4-Tier Acquisition ROI Card** (Tier 1 Owned -> Tier 2 Active Subscription -> Tier 3 Best Free Alternative -> Tier 4 Cheapest Quality Paid Option + Module 4 remaining budget indicator).

### 6.4 Future Self Tab — Interactive AI Coach & Structured Inline Cards

47. System 2 (OpenCode Go) chat canvas renders structured, interactive inline cards inside replies rather than walls of text:

48. Supervisor Schedule Proposal Card ([Approve & Add] [Shift] [Skip])

49. Acquisition ROI Card (comparing Free vs. Best-Value Paid + budget check)

50. Approval-Gated MCP Write Tool Card (explicit server, tool name, and JSON arguments before execution)

51. Weekly Life Review Scorecard (7 Memory Strip thumbnails + 6 Pillar momentum summary)

### 6.5 Settings, Grace Mode, AI Memory Inspector & Data Ownership (iOS + macOS Parity)

52. **Grace / Sick / Travel Mode Switch:** Prominent 1-tap toggle (with optional end date) that softens blocking friction and Highlight pressure while preserving Momentum Score and keeping gentle Prayer/Health anchors active.

53. **AI Memory Inspector:** Searchable list of stored memory_facts filterable by Current Truth vs Historical/Superseded and pillar, with source provenance pills (Chat, Room Mic, Meeting, Chess MCP, Finance) and 1-tap Pin, Edit, or Delete controls.

54. **Data Sovereignty & App Store Compliance:** 1-click **Export All Data (JSON/CSV/Markdown)** and mandatory **Delete Account & All Data** confirmation flow (Apple Guideline 5.1.1(v)), mirrored identically in macOS Left Rail Settings.

### 6.6 Unified Category Life Hubs UX (Zero-Bloat Cross-Module Organization)

55. **Strict Home Cap Preserved:** Categories NEVER add extra cards to the 4-card Today Home screen.

56. **Knowledge Library Toggle:** Clean segmented toggle at top of Knowledge Library: By Goal Priority (default Active Season view) | By Category (calm grouped cards such as Religion · 6 books · 2 courses · 1 active sub, Business · 11 books · 4 courses, Chess · 2 books · Live MCP).

57. **Category Life Hub Screen (Accessible from Knowledge, Finance category chip, or Pinned Hubs inside Pulse Tab):** Header tinted with Parent Pillar semantic color (e.g., Sanctuary Teal #2DD4BF for Religion, Dawn Gold #F5B041 for Business, Insight Violet #A78BFA for Chess) + 1-tap Pin/Unpin (max 3 pinned hubs in Pulse). 4 clean sections: (1) *Resources & Learning* (Books + Courses + Unlocked Subscription Courses + Highlights), (2) *Execution & Skills* (Goals + Live MCP Rings + Habits + Weekly Focus Hours), (3) *Category Investment & ROI* (Total EGP/USD spent from Module 4 Finance), (4) *AI Next Best Step*.

58. **Finance Integration:** Tapping any category chip inside Finance Dashboard or Finance Triage Sheet filters transactions/budgets cleanly alongside the 5 Intent Buckets.

### 6.7 Daily Medication, Supplement & Lab Protocol UX (Module 3.4)

59. **Today Home Integration (Zero 5th Card):** Daily regimen slots appear inside existing **Card 4 (Today's Micro-Habits, Regimen & Anchors)** grouped into calm time-window pills (Morning Fasted, With Lunch, Before Sleep) with 1-tap **Take All in Slot** (haptic confirmation + exact timestamp preventing accidental double-dosing).

60. **Fasted Coffee/Meal Buffer Pill:** Logging a fasted medication (e.g., Levothyroxine) displays a calm Vitality Emerald countdown pill in the Temporal Horizon Strip & Live Activity (*"Fasted window · Coffee/meal safe in 38m"*).

61. **Health & Habits Deep View -> Regimen & Labs Sub-Tab:** Features: (1) *My Daily Stack Timeline*: Visual 24-hour spacing bar clearly showing safe green buffers between Fasted meds, Main Meal fat-soluble vitamins/Omega-3, and Pre-Sleep Magnesium—highlighting any spacing conflict in Warm Tangerine (#FB923C) / Coral Crimson (#F87171) with 1-tap Auto-Space Safely. (2) *Stock & Refill Counter*: Shows remaining pills/days per item (7 days left · Restock) with 1-tap pharmacy refill sync. (3) *Lab Panels & Doctor Summary*: Biomarker trend cards (TSH, Free T4, Vit D, Ferritin, etc.) with reference band indicators, next fasting lab reminder, and 1-tap Export Doctor Summary. (4) **Mandatory Calm Footer Disclaimer:** *"Educational tracking & standard spacing checks only — always confirm medication or supplement changes with your doctor or pharmacist."*
