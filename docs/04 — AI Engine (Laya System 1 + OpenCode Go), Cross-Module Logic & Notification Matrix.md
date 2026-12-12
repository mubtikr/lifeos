# 04 — AI Engine (Laya System 1 + OpenCode Go), Cross-Module Logic & Notification Matrix

## Document Metadata

1. **Status:** Source of Truth (v3.1 — Frozen)

2. **Scope:** Dual-process AI architecture (System 1 reflexive decisions + System 2 deep reasoning), Unified Context Graph schema, Priority Engine math, Cross-Module interaction rules, and Notification Severity Protocol.

## 1. Dual-Process AI Architecture (Fast Reflex vs. Deep Strategist)

Calling a frontier LLM for every incoming SMS, window switch, or heart-rate sample is slow, expensive, and leaks private telemetry. LifeOS separates intelligence into two distinct tiers inspired by Daniel Kahneman's *Thinking, Fast and Slow*:

| Layer | Engine | Latency & Cost | Where It Runs | Primary Responsibility |
| --- | --- | --- | --- | --- |
| **System 1 (Reflex)** | [Laya by Convai Innovations](https://huggingface.co/convaiinnovations/laya) via local laya[serve] HTTP/Unix-socket microservice or in-process Rust ONNX Runtime (ort) | ~33–140 ms, $0 marginal cost | Local Mac / Self-Hosted VPS (Private, Zero Cloud Leakage) | Real-time categorization, urgency scoring, drift detection, SMS finance tagging, escalation gating (auto vs review). |
| **System 2 (Strategist)** | [OpenCode Go Inference](https://qcode.cc/en/opencode-go-guide) routed via LiteLLM Proxy from Rust backend | 1–8 sec, quota-managed ($10 Go / $40 Go Plus) | Backend AI Gateway (0-Day ZDR models for personal data) | Morning planning synthesis, Weekly Life Review, cross-domain pattern discovery, goal-to-book prioritization, coaching dialogue. |

## 2. System 1 Specification: Local Laya Implementation

### 2.1 Why Laya Fits LifeOS Perfectly

1. **Non-Autoregressive & Deterministic:** Laya never generates hallucinated prose; it takes a structured state + typed questions and outputs calibrated probabilities in a single forward pass.

2. **Multilingual & Multimodal Ready:** Use laya-multilingual (mmBERT-base, 322M parameters, max_len up to 1024–8192 tokens, head_max_len=256) to handle mixed Arabic/English bank SMS, InstaPay alerts, and bilingual Mac window titles natively. Deploy via containerized laya[serve] (Python HTTP/Unix-socket service with LAYA_API_KEY, which also executes the 34-second weekly CPU fine-tuning job agent.fit / agent.calibrate) or optional in-process Rust ort ONNX Runtime for hot-path inference.

3. **Conformal Routing (Critical Engineering Rule):** Always gate automation on Laya's route output (auto vs. review) and prediction_set—never on a hardcoded raw confidence number. When route == "auto", execute silently; when route == "review" (abstained or ambiguous set), pop a 1-tap triage card to the user.

4. **Continuous Personal Fine-Tuning:** Laya learns from ~300 user-confirmed examples in ~34 seconds on 8 CPU threads (zero GPU required). Every time the user taps Confirm/Edit on a finance card, activity tag, or notification feedback button, LifeOS stores a labeled training row and runs a weekly local calibration job (agent.fit / agent.calibrate), continuously tailoring System 1 to the user's personal merchants, slang, and work apps.

5. **Cold-Start & Zero-Cost Calibration Rule (Days 1–14):** Before 150 user-confirmed feedback samples accumulate, Laya runs zero-shot laya-multilingual paired with deterministic Rust regex rules and routes uncertain transactions/drift conservatively to route = "review" (1-tap confirmation). Once >=150 samples exist, weekly local CPU calibration (agent.fit / agent.calibrate, ~34s on CPU, $0 GPU cost) unlocks automatic route = "auto" silence.

### 2.2 Exact Laya Decision Schemas (Production Templates)

All option lists must stay concise (under 20 options per question; within head_max_len token budget).

**1. Finance Transaction Triage (****choice** **+** **noul** **batched in 1 call):**

1. *State JSON:* { raw_sms_or_wallet_event, merchant, amount_egp, hour_of_day, energy_readiness, daily_drift_minutes, active_season }

2. *Question 1 (**choice* *— bucket):* Options: ["essential_need", "business_investment", "self_growth", "charity_family", "lifestyle_want", "internal_transfer", "debt_reimbursable"]

3. *Question 2 (**noul* *— impulse_flag):* "Is this transaction likely an unplanned emotional or late-night impulse spend?"

4. *Action:* If route == "auto" and impulse_flag == false, log automatically and show silent confirmation pill. If route == "review" or impulse_flag == true, trigger iPhone interactive widget asking the user to confirm/explain.

5. *Asset Linkage Note:* When bucket is essential_need or business_investment and the merchant/SMS matches an owned asset pattern (e.g., fuel station, mechanic, car license, apartment HOA), Laya runs a lightweight choice head (asset_id_match + asset_expense_type: fuel_petrol | routine_maintenance | unplanned_repair | insurance_licensing | hoa_utilities) so asset TCO updates automatically.

6. *Unified Category & Pharmacy Refill Linkage:* Predicts primary_category_id from the user's life_categories taxonomy (e.g., Asfar Bookstore -> Religion/History, Udemy -> Software Engineering, El Ezaby / Seif / 19011 -> Health & Supplements). When a pharmacy merchant matches an active health_regimens item nearing low stock, triggers a 1-tap "Restock Pill Inventory" confirmation pill.

**2. macOS Screen Telemetry Classifier (****choice** **+** **noul****):**

7. *State JSON:* { app_name, window_title, browser_domain, active_highlight_title, laser_mode_active, minutes_in_app }

8. *Question 1 (**choice* *— focus_class):* Options: ["highlight_aligned", "job_work", "private_venture", "learning_research", "communication", "drift_distraction"]

9. *Question 2 (**noul* *— should_interrupt):* "Should the app trigger a gentle Pattern Interrupt right now?"

**3. Health & Cross-Module Notification Urgency (****score** **+** **noul****):**

10. *State JSON:* { event_type, metric_delta, baseline, active_mode, prayer_proximity_min, recent_alerts_count_2h }

11. *Question 1 (**score* *— severity_tier):* Ordered rubric 0..3:

  1. 0: Silent Log (store in Context Graph only)

  2. 1: Digest (batch into Morning/Evening summary)

  3. 2: Gentle Nudge (calm banner when not in deep focus)

  4. 3: Urgent Interrupt (immediate alert bypassing quiet mode—health anomaly, critical deadline, severe budget/security breach)

12. *Question 2 (**noul* *— wake_system_2):* "Does this event require deep reasoning from System 2?"

13. *Medication & Supplement Critical Alert Note:* Missed prescription_critical regimens (e.g., Levothyroxine / T4 past window) or an active drug-mineral spacing conflict score severity_tier = 3 (or 2 for daily supplements like multivitamins/Omega-3/Magnesium) while strictly displaying the educational non-diagnostic disclaimer.

**4. Egyptian Market Listing Sanitizer (****noul****):**

14. *State JSON:* { listing_title, listing_description, raw_price_egp, platform, asset_category }

15. *Question 1 (**noul* *— is_installment_or_junk):* "Does this listing represent an installment/down-payment (مقدم/قسط), rental, or junk placeholder listing rather than full cash purchase price?"

16. *Action:* Filter out flagged listings before computing trimmed-median asset market valuations.

**5. Ambient Sensory & Meeting Utterance Gatekeeper (****choice** **+** **noul** **+** **score****):**

17. *State JSON:* { transcript_utterance_ar_en, speaker_role_or_id, source_modality, active_meeting_title, prayer_or_private_zone, visual_scene_tags }

18. *Question 1 (**choice* *— segment_type):* Options: ["meeting_decision", "commitment_by_me", "commitment_to_me", "idea_second_brain", "people_insight", "family_moment", "casual_smalltalk", "noise_ignore"]

19. *Question 2 (**noul* *— worth_remembering):* "Does this segment contain an actionable commitment, decision, idea, or meaningful personal/relationship fact worth committing to Smart Memory?"

20. *Question 3 (**score* *— live_whisper_urgency):* 0..3 (0 = discard/silent, 1 = async meeting summary, 2 = post-meeting triage card, 3 = immediate subtle live HUD/whisper cue on Smart Glasses or earpieces, e.g., recalling a forgotten promise mid-conversation).

21. *Action:* If segment_type is casual_smalltalk or noise_ignore and worth_remembering == false, immediately drop from ephemeral buffer (zero cloud tokens spent, zero memory pollution).

## 3. System 2 Specification: OpenCode Go Integration

### 3.1 Gateway & Quota Architecture

22. **Base Endpoint:** https://opencode.ai/inference/go/v1 (OpenAI-compatible) routed exclusively through a backend **LiteLLM Proxy** using OPENCODE_API_KEY stored in server secrets (never shipped inside iOS/macOS binaries).

23. **Privacy & Zero Data Retention (ZDR) Mandate:** Because LifeOS handles health conditions, financial balances, and personal spiritual reflections, all personal-data prompts MUST route exclusively to 0-Day ZDR models on OpenCode Go (never retained/training-enabled contributor endpoints). Strip raw identifiers (bank account numbers, phone numbers, exact addresses) before sending context payloads.

24. **Quota Guardrails:** OpenCode Go enforces rolling limits (20% per 5 hours, 50% per week, 100% per month, with peak vs. off-peak rate differences). The backend polls usage telemetry and enforces a strict budget allocator:

  1. 60% reserved for interactive user chats + Morning/Evening rituals.

  2. 30% reserved for Weekly Life Review & Strategy Synthesis (scheduled during off-peak hours to stretch quota 2x).

  3. 10% buffer for urgent System 1 escalations.

### 3.2 Model Tiering Map

25. **Fast Daily Synthesis Tier** (e.g., deepseek-v4.1-flash or glm-5.3-flash): Morning Highlight drafting, ClickUp task triage summaries, Evening Reflection encouragement, Read-to-Action book takeaways.

26. **Heavy Strategy & Correlation Tier** (e.g., kimi-k3 / qwen3.8-max / glm-5.3): Weekly Life Review (analyzing 7 days of sleep, focus, spending, faith, and progress), Quarterly Season recalibration, cross-domain root-cause analysis, and Priority Engine explanations.

27. **Note on OpenCode System 1 Endpoint:** Do NOT route high-volume System 1 classification to OpenCode Go's hosted decision endpoint (which lacks Go plan subsidy); keep System 1 strictly on local Laya to guarantee $0 variable cost and full privacy.

### 3.3 Live Web Research & Market Tooling

28. **Live Web Research Tooling (****SearchProvider** **Rust Trait):** Defaults to [Brave Search API](https://brave.com/search/api/) (independent index, structural Zero Data Retention, $5/mo free credit covering ~1,000 queries) with a zero-cost self-hosted [SearXNG](https://docs.searxng.org/) Docker fallback. Used strictly with PII-stripped queries for Module 5 Subscription Catalog indexing, Free Course discovery, and Best-Price comparison.

29. **Social Networks & Local Classifieds Valuation (****MarketValuationProvider** **Skill + MCP Layer):** For real-world asset pricing across platforms that block standard search engines (Facebook Marketplace, public Facebook groups, Instagram, and Dubizzle Egypt), System 2 invokes PII-stripped structured MCP/API tools: [Bright Data Web MCP](https://brightdata.com/ai/mcp-server) (official [SKILL.md](https://brightdata.com/SKILL.md), 5,000 free requests/month, public Facebook & Instagram scrapers + Web Unlocker) and [Apify MCP](https://apify.com/) (apify/facebook-marketplace-scraper, alien_force/dubizzle-listings-scraper for dubizzle.com.eg, $5/month free tier), with optional [Social Fetch MCP](https://www.socialfetch.dev/blog/best-social-media-scraping-apis-2026) / [ScrapeSocial](https://skillatlas.sh/skills/scrapesocial-facebook) support. Results pass through Laya's installment/outlier filter and Rust's trimmed-median calculator before updating asset_valuations.

30. **Dynamic Goal-Scoped MCP Tool Router (****rmcp** **v3.8+ User MCP Hub):** Connects System 2 directly to any user-registered remote Streamable HTTP or macOS-bridged local stdio MCP server (e.g., a custom Chess.com game analyzer MCP, GitHub/ClickUp MCP, or custom hobby/project tracker). To avoid context bloat and quota waste, the Rust orchestrator queries mcp_tools_cache (pgvector) and injects **only** tools bound to the active Goal/Pillar plus top-K semantically matching tools. Read-only analytical tools (readOnlyHint: true) execute automatically during Weekly Reviews and Coaching; write/mutating tools always require a 1-tap user Approval Card. Key analytical findings returned by MCP tools are distilled asynchronously into Bi-Temporal Smart Memory (memory_facts) so longitudinal progress is never lost.

## 4. The Constrained Utility Priority Engine (Deterministic + AI)

### 4.1 Solving "Relentless Goal Focus Without Neglecting Life"

An unconstrained LLM easily over-optimizes for one goal (telling you to skip sleep and ignore family to build your startup) or becomes overly generic. LifeOS uses a deterministic scoring formula fed into System 2 as hard constraints:

Priority Engine Formula:  
PriorityScore(action) = (W_season * GoalImpact(action)) + SUM_over_pillars(DeficitPenalty(pillar) * PillarSupport(action, pillar)) - FrictionCost(action, EnergyReadiness)

### 4.2 How Each Term Works

1. **W_season * GoalImpact(action) (Primary Mission Drive):**

  1. W_season = 1.0 for the Active Season (e.g., Business Launch).

  2. Tasks, ClickUp items, and owned books directly advancing the Active Season's Boss Fight score 0.7–1.0. Unrelated discretionary items score 0.1–0.3.

2. **DeficitPenalty(pillar) (Non-Negotiable Floor Guards):**

  1. Every core pillar (deen, health_energy, family_relations, career_income) has a weekly floor (e.g., 7h average sleep, 5 daily prayers, 2 family check-ins/week, zero overdue critical job deliverables).

  2. While a pillar is above floor: DeficitPenalty = 0.0 (so 80%+ of discretionary energy flows straight to your Business/Mission!).

  3. When a pillar dips below floor: DeficitPenalty scales exponentially (0.5 -> 1.5 -> 3.0 critical), overriding lower-urgency business tasks to protect your faith, health, or family ties before breakdown occurs.

3. **FrictionCost(action, EnergyReadiness) (Biological Realism):**

  1. High cognitive tasks (architecture design, hard writing) have high friction when EnergyReadiness < 55. The engine automatically reschedules heavy creation to high-energy windows and fills low-energy slots with light admin, a walk, or a family phone call.

### 4.3 Concrete Worked Example

4. **User Context:** Active Season = Build My Business. Today's Sleep = 7.5h (Readiness 86%, Green). Prayers = On track (Green). Family = Called parents yesterday, but haven't checked on uncle in 18 days (Floor Dip: Amber). Owned Books = *The Lean Startup* (Business), *The Art of War* (Strategy), *General History Vol. 1*.

5. **Engine Output for Tomorrow:**

  1. **Highlight (90m, Post-Fajr/Morning):** Build MVP checkout flow (from Private ClickUp) — highest Mission impact + peak energy.

  2. **Protected Work Block:** Core Day-Job sprint items (from Work ClickUp) — keeps Income floor green.

  3. **Evening Reading (20m):** *The Lean Startup* Ch. 3 (auto-ranked #1 over History because of Active Season).

  4. **Relational Floor Recovery (10m, Post-Maghrib):** Call uncle (elevated automatically by Relational DeficitPenalty into a low-friction evening slot).

## 5. 3-Tier Bi-Temporal Hybrid AI Memory (Mini-RAG) & Multimodal Provenance

6. **3 Tiers Architecture:**

  1. **Tier 1 — Core Persona Working Memory Block (Letta pattern):** Always pinned, max **800 tokens** (Identity, Anti-Vision, Active Season, Health Constraints, Active Subscriptions, Pillar Floor Alerts).

  2. **Tier 2 — Bi-Temporal Semantic Fact & Entity Graph (Mem0 + Graphiti pattern):** memory_facts & memory_edges storing Valid Time (valid_from, valid_until) + Transaction Time (recorded_at, superseded_by) + Multimodal Provenance (source_modality, source_device_id, participants[], raw_media_purged_at). Queries default to valid_until IS NULL unless explicitly historical.

  3. **Tier 3 — Episodic Archive & Resource RAG:** memory_episodes + knowledge_chunks (Evening Memory Strips, Weekly Reviews, book highlights, subscription catalogs).

7. **Local Multilingual Embeddings & Hybrid Retrieval:**

  1. **Embeddings:** Local **1024-dim** Qwen3-Embedding-0.6B (Apache 2.0) or BGE-M3 via ONNX (fastembed-rs / laya-service), $0 API cost, zero cloud leakage, native Egyptian Arabic + English support.

  2. **Hybrid Ranking Formula:** MemoryRank = RRF(pgvector_HNSW_Rank, Postgres_tsvector_GIN_Rank) * ImportanceWeight * RecencyDecay(last_accessed_at)

  3. **Deterministic Context Token Budgeter (Max 5,500 tokens):** Core Persona Block (<=800t) + Active Module Snapshot (<=1,200t) + Top-K Deduplicated Hybrid Facts (<=2,000t) + Recent Conversation Turns (<=1,500t).

8. **Async Sleep-Time Consolidation (****apalis** **nightly off-peak job):** Compares extracted facts against Top-5 similar memories to execute ADD, UPDATE/SUPERSEDE (sets valid_until = NOW() and links superseded_by), REINFORCE, or NOOP; compresses raw chats older than 14 days into episodes; refreshes Core Block on profile/season changes.

9. **Multimodal Second-Brain Provenance:** Every row in memory_facts and memory_episodes tracks source_modality (chat | room_mic | call_audio | smart_glasses | mcp_tool | telemetry | finance), source_device_id, participants[], and raw_media_purged_at (enforcing zero-raw-audio retention by default once distilled).

## 6. Unified Context Graph (Core Database Architecture)

Built on **PostgreSQL 16 + TimescaleDB (for telemetry/biometrics) + pgvector (for semantic memory/books/notes)**:

1. **Nodes:** identity_profiles, life_pillars, goals, habits, habit_logs, daily_highlights, memory_anchors, activity_sessions, biometric_samples, daily_readiness, health_conditions, accounts, transactions, budgets, knowledge_items, knowledge_experiments, prayer_logs, relationships, relationship_interactions, external_tasks (ClickUp), laya_feedback_samples, assets, asset_valuations, asset_maintenance_schedules, asset_goals, calendar_proposals, calendar_auto_rules, mcp_servers, mcp_tools_cache, mcp_goal_bindings, mcp_metric_snapshots, subscriptions, subscription_catalog_items, acquisition_recommendations, memory_core_blocks, memory_facts, memory_edges, memory_episodes, knowledge_chunks, sensory_devices, ambient_sessions, meeting_transcripts, commitments, speaker_profiles, life_categories, entity_categories, health_regimens, regimen_logs, health_lab_results.

2. **Event Bus & Execution Pipeline (Rust + Redis/Valkey Streams + apalis):** Powered by our Rust Backend (Axum + SQLx compile-time checked queries) alongside Redis/Valkey Streams and apalis background job queues. Every module emits typed domain events (transaction.captured, telemetry.drift_detected, biometric.anomaly, prayer.approaching, highlight.completed, task.synced). System 1 subscribes in real time; System 2 consumes curated daily/weekly snapshots. The deterministic Constrained Utility Priority Formula lives inside a pure, zero-IO Rust domain/ crate with 100% unit test coverage.

3. **Multi-Tenant Isolation Mandate:** Every table includes user_id UUID NOT NULL indexed as the leading filter key; all SQLx queries enforce WHERE user_id = $auth_user_id so the architecture scales from solo private use to multi-user App Store launch with zero schema rework.

4. **Offline-First Sync & Conflict Resolution Protocol (iPhone <-> Mac <-> VPS):**

  1. **Append-Only Logs** (transactions, telemetry batches, biometrics, habit logs, memory anchors, prayer logs): Offline writes store a deterministic client_event_id / Idempotency-Key in Drift SQLite and replay safely on reconnect with zero duplicates.

  2. **Mutable Entities** (identity profile, highlights, goals, budgets, assets, relationships): Use updated_at server-assigned timestamps + version integer with Last-Write-Wins (LWW) reconciliation and automatic client refresh on 409 Conflict.

## 7. Cross-Module Interaction Matrix (How Modules Talk to Each Other)

| Trigger Event (Source Module) | Listening Module(s) | System 1 / 2 Decision Logic | Resulting User Experience |
| --- | --- | --- | --- |
| Sleep under 5.5h or HRV drop >15% (Health) | Time/Focus + Habits + Finance | Laya score = 2; System 2 recalculates FrictionCost | Morning Ritual scales Highlight from 90m to 45m, shifts heavy coding, activates Late-Night Impulse Spending Guard. |
| 15 min on YouTube/Social while Highlight incomplete (Time/Mac) | Focus Shield + Identity | Laya choice = drift_distraction, should_interrupt = true | Translucent Mac/iPhone Pattern Interrupt quoting user's Anti-Vision + 1-click "Return to Highlight". |
| Laser Mode Started on Mac (Time/Mac) | iPhone Blocker + Notifications | Deterministic Sync via WebSocket/APNs | iPhone automatically shields distracting apps; Tier 1–2 notifications queue silently until Laser ends. |
| Adhan in 12 minutes (Spiritual) | Time/Focus (Mac + iPhone) | Deterministic Schedule Rule | Gentle countdown pill appears; active Laser timer offers 1-click "Wrap Up & Pause for Prayer". |
| InstaPay / Card Charge Detected (Finance) | Health + Identity + Spiritual | Laya choice (bucket) + noul (impulse_flag) | 1-tap Copilot triage widget; if tagged Charity, updates Spiritual Barakah log; if Business, updates Venture burn/runway. |
| ClickUp Private Task Overdue + Job Overload (Integrations) | Time/Focus + Priority Engine | System 2 Morning Planner | Flags conflict honestly in Morning Ritual and recommends deferring low-impact work to protect 1 core Boss Fight step. |
| Habit Missed 2 Days in a Row (Health/Habits) | Identity + Time | Laya escalates to System 2 | Triggers gentle friction check ("Too big? Wrong time anchor?") and offers shrinking back to 2-min Seed version. |
| Book Chapter Finished (Knowledge) | Habits + ClickUp | System 2 Extraction | Suggests 1 concrete 7-day experiment or task linked to the Active Season. |
| Optimal Unscheduled Action / External Meeting Collision / Low Readiness (Time/Health/ClickUp) | AI Calendar Supervisor (Module 2.4) + Google/Apple Calendar + Notifications | Rust deterministic Slot Scorer checks prayer buffers, chronotype curve, and PriorityScore | Sends 1-tap Schedule Proposal Card or Day Rebalance Plan; writes to Google/Apple Calendar immediately upon user approval. |
| Asset Fuel/Repair Charge Captured or Maintenance Interval Reached (Finance/Assets) | Assets TCO + AI Calendar Supervisor + Notifications | Laya links expense to asset_id; Rust checks Money-Pit threshold & maintenance odometer/date trigger | Updates real vehicle/property TCO; Supervisor proposes a low-energy calendar slot for car service/renewal; warns if repair costs justify upgrading. |
| Asset Acquisition / Upgrade Goal Created or Monthly Valuation Refresh (Finance/Assets) | MarketValuationProvider (Apify/Bright Data MCP) + Rust Allocation Guardrails + Active Season | Scrapes Dubizzle Egypt, Hatla2ee & FB Marketplace -> strips مقدم/قسط outliers -> computes Trade-In Gap & Net Worth Allocation Caps (6m cash floor, <=30% car cap) | Updates owned asset live value in Net Worth; blocks reckless over-spending and builds a safe milestone savings roadmap. |
| Scheduled MCP Goal Metric Sync / Plateau or Milestone Detected (User MCP Server — e.g., Chess.com Analyzer MCP) | Identity Goals (Module 1) + Habits (Module 3) + AI Calendar Supervisor + Smart Memory | apalis polls bound read-only MCP metric tool -> updates GoalNode.metric_current & auto-verifies linked Habit -> on plateau/Weekly Review, System 2 invokes MCP deep analysis tools & persists findings to memory_facts | Goal progress updates live with zero manual entry; Weekly Review correlates performance with Sleep/Focus and Supervisor proposes targeted practice slots. |
| Living Room Mic / Meeting / Call Commitment or Idea Detected (Ambient Sensory Bus) | Smart Memory + Module 6 People Graph + AI Calendar Supervisor + ClickUp | Edge Silero VAD + Local whisper-large-v3-turbo/sherpa-onnx STT -> Laya Gatekeeper drops smalltalk -> System 2 extracts decisions & commitments_by_me/to_me | Distills into searchable Second Brain memory; sends 1-tap Approval Card to add promised actions to ClickUp & Calendar; purges raw audio immediately. |
| Meeting Starting in 5m or Colleague Encountered via Smart Glasses (Calendar / LiveKit WebRTC) | Module 6 People Graph + Bi-Temporal Smart Memory + Commitments Ledger | Matches attendee via Calendar + opt-in local voice/scene context -> hybrid RRF query pulls last meeting + open promises + communication notes | Delivers a calm 5-second Pre-Meeting Card (iPhone/Mac) or ultra-minimal Smart Glasses HUD/whisper brief without interrupting flow. |
| Fasted Critical Medication Logged or Taken Late (Health / Module 3.4) | Temporal Horizon (Module 2) + Daily Regimen Engine + Dynamic Island | Pure Rust pharmacokinetic rules start 30–60m fasted/coffee countdown and dynamically shift conflicting mineral supplements (Iron/Calcium/Magnesium) >= 4 hours forward | Calm countdown pill shows exact safe coffee/meal time; conflicting multivitamin reminder auto-shifts without nagging. |
| Regimen Refill <= 7 Days / Lab Test Due / Pharmacy Purchase (Health + Finance) | Finance (Module 4) + AI Calendar Supervisor (Module 2.4) + Notifications | Laya links Egyptian pharmacy charge to Health & Supplements category and offers 1-tap stock restock; Supervisor schedules morning fasting lab slot | Zero-friction stock replenishment, accurate health spending tracking, and proactive fasting lab scheduling. |
| Unified Category Hub Opened or Resource Added (Knowledge + Finance + Goals) | Knowledge (Module 5) + Finance (Module 4) + Goals/MCP + Telemetry (Module 2) | Laya predicts primary_category_id; backend aggregates owned books, courses, active subscription unlocks, focus hours, MCP goal progress, and category EGP/USD investment | Opens unified Category Life Hub (e.g., Religion, Business, Chess) showing Resources, Execution, Financial ROI, and AI Next Best Step. |

## 8. Complete Notification & Interruption Protocol

Notifications are the fastest way to ruin a sanctuary app. LifeOS enforces a strict **4-Tier Interruption Budget**:

| Tier | Name | Delivery Mechanism | Examples | Respects Laser Mode / Quiet Hours? |
| --- | --- | --- | --- | --- |
| **Tier 0** | **Silent Log** | Written to DB only; zero badge/sound | Auto-categorized routine transaction (route=auto), passive Mac app switch, routine step sync. | Always silent |
| **Tier 1** | **Scheduled Digest** | Batched into Morning Ritual or Evening Shutdown | Weekly book recommendation, non-urgent ClickUp updates, monthly subscription summary, minor budget insights. | Always batched |
| **Tier 2** | **Gentle Nudge** | Silent banner / subtle haptic / Live Activity update | Pre-prayer 12-min heads-up, Copilot 1-tap finance triage (route=review), overdue relative check-in, Pattern Interrupt during drift. | Queued during Laser Mode (except Drift Pattern Interrupt & Prayer heads-up); muted during Sleep Hours |
| **Tier 3** | **Urgent Interrupt** | Time-Sensitive iOS Notification + Mac Modal Alert | Abnormal resting HR/severe multi-day health anomaly, critical medication missed, unapproved large financial charge / possible fraud, P0 work outage from ClickUp. | Bypasses Focus & Quiet Hours (strictly capped) |

### Anti-Nagging Guardrails

1. **Global Nudge Cap:** Maximum 3 non-transactional, non-prayer Tier 2 nudges per day. If a user dismisses a nudge type twice in a row, cooldown doubles automatically (4h -> 24h -> 72h).

2. **No Guilt Copywriting:** Every notification is written like a calm, high-trust chief of staff—factual, brief, and action-oriented (e.g., *"Sleep dipped to 5h 10m. Shortened today's Highlight to 45m?"* rather than *"You failed your sleep goal!"*).
