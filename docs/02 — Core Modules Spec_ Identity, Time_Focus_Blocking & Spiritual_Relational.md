# Core Modules Functional Specification: Identity, Time, & Spiritual Anchors

**Status:** Source of Truth (v3.0 — Frozen)

Comprehensive engineering and behavioral specification for Module 1 (Identity & Life Architecture), Module 2 (Time Perception, Telemetry & Cross-Device Blocking), and Module 6 (Spiritual & Relational Core).

## System Architecture Context

The modules defined herein establish the primary control mechanisms for user attention, executive self-regulation, and holistic life balance. Rather than operating as isolated point solutions, each module connects directly to the Unified Context Graph (UCG) via event streaming, enforcing bi-directional priority resolution.

### Module Table Ownership & Event Contract

1. **Module 1 (Identity & Life Architecture):** Owns identity_profiles, life_pillars, and goals. Emits: identity.season_changed, goal.metric_updated.

2. **Module 2 (Time Perception, Telemetry & Blocking):** Owns daily_highlights, memory_anchors, laser_sessions, activity_sessions, calendar_proposals, and calendar_auto_rules. Emits: highlight.locked, highlight.completed, laser.state_changed, telemetry.drift_detected, calendar.proposal_created.

3. **Module 6 (Spiritual & Relational Core):** Owns prayer_logs, relationships, relationship_interactions, and commitments. Emits: prayer.approaching, relationship.floor_dipped, commitment.created.

       [Module 1: Identity & Life Architecture]

           | (Active Season Weights & Identity Statements)

           v

   +--------------------------------------------------+

   |             Unified Context Graph (UCG)          |

|---|

      |                                            ^

      | (Pillar Minimums & Intervals)             | (Telemetry & Attention Events)

      v                                            |

[Module 6: Spiritual/Relational] <-----------> [Module 2: Time & Blocking]

  - Prayer Engine Intervals                       - Focus Windows (Highlight)

  - Silat al-Rahim Touchpoints                   - macOS / iOS Laser Enforcement

## Module 1: Identity, Vision & Life-Architecture Core

### 1.1 Purpose & Psychological Foundation

Most productivity systems collapse because they operate exclusively at the procedural level (tasks, kanbans, to-do lists) without resolving underlying existential trade-offs or identity dissonance. Based on principles from [Make Time](https://maketime.blog/make-time-book/), James Clear’s identity-based habit loops, and multi-tier life excavation frameworks, Module 1 serves as the constitutional kernel of the operating system.

Every downstream recommendation, task rank order, content filtering policy, and telemetry intervention directly reads its authorization parameters from this module.

### 1.2 Core Capabilities & User Flows

#### 3-Stage Life Excavation Onboarding

1. **Stage 1 — Stakes & Identity:**

  1. **Anti-Vision Construction:** Captures a granular, visceral narrative of the "Unlived Tuesday" 5 years into the future if current bad habits, systemic avoidance, and passive drifts remain unchecked. Stored as raw semantic text and embedded as vector coordinates for similarity matching against detected distractions.

  2. **3-Year Vision Target:** Documents the target "Ordinary Tuesday" across 7 core pillars: *Deen*, *Business & Mission*, *Career & Income*, *Health & Energy*, *Finance*, *Family & Silat al-Rahim*, and *Knowledge & Growth*.

  3. **Identity Invariants:** Core identity assertions phrased as non-negotiable declarations (e.g., *"I am an engineer who ships verified code before consuming social feeds"*).

2. **Stage 2 — Reality & Inventory Audit:**

  1. **Asset & Constraint Registry:** Captures an unvarnished audit of external commitments: fixed day-job employment schedules, non-negotiable family caregiving hours, physical/medical parameters, fixed financial burn rate, and an inventory of unread books and unfinished educational courses.

3. **Stage 3 — Playable Hierarchy & Active Season Assignment:**

  1. Maps long-horizon aspirations into a discrete 5-level execution tree:

    1. **Level 1: Win Condition:** The composite 3-Year Vision.

    2. **Level 2: Stakes:** The existential Anti-Vision.

    3. **Level 3: Active Season (Primary Mission):** Exactly one dominant theme spanning 3 to 12 months (e.g., "Seed Capitalization Sprint" or "Relational Repair & Health Recovery"). This season holds the supreme weighting coefficient in conflict resolution.

    4. **Level 4: Boss Fights:** 1 to 3 measurable 30-day outcomes directly supporting the Active Season.

    5. **Level 5: Daily Levers:** Today’s singular Focus Highlight plus 1 to 2 gradual micro-habits.

#### Quarterly Season Re-Calibration Flow

Every 90 days, an asynchronous or synchronous dialogue is initiated by the system's reasoning agent. The engine evaluates historical telemetry against stated goals, identifying if the current Active Season has concluded, plateaued, or suffered systemic misalignment. Discretionary attention weights across the 7 life pillars are then recalibrated.

#### Self-Potential & Bottleneck Map

A continuously synthesized leverage profile that intersects real-world telemetry (peak focus windows derived from macOS activity, sleep consistency scores from health monitors, and accumulated learning records). The engine computes the single active bottleneck impeding progression toward the 3-Year Vision using Goldratt-style constraints modeling.

#### Live MCP-Backed Goal Verification & Progress Analytics

4. Any GoalNode (3-Year Vision, 1-Year Mission, 1-Month Boss Fight, or Weekly Objective) can optionally bind to one or more **User-Registered MCP Servers** (Doc 03 External Integrations Section 4) so progress is verified by real external data rather than manual estimates.

5. *Concrete Pattern:* Binding a custom **Chess.com MCP Server** to a *"Reach 1000 Rapid Rating"* goal automatically polls current rating into metric_current, records historical progress snapshots, verifies daily practice habits, and lets System 2 invoke game-analysis MCP tools during Weekly Reviews to identify exact bottlenecks (e.g., recurring tactical blunders or fatigue-driven losses) and check whether the user is genuinely sticking to the goal.

6. Feeds directly into the **Vision Drift Alarm** and **Self-Potential & Bottleneck Map** so LifeOS distinguishes between *claimed effort* and *measured results*.

### 1.3 Data Entities & Schema Definitions

*Note: Every table strictly enforces* **user_id UUID NOT NULL** *multi-tenant isolation with Postgres Row-Level Security (RLS).*

| Entity | Attribute | Type | Description |
| --- | --- | --- | --- |
| UserIdentityProfile | id | UUID | Primary key for identity ledger |
|  | anti_vision_narrative | TEXT | Detailed failure trajectory narrative |
|  | anti_vision_vector | VECTOR(1024) | Semantic embedding for drift disruption (1024-dim Qwen3-Embedding-0.6B / BGE-M3) |
|  | vision_3yr | JSONB | Nested goals keyed by the 7 Life Pillars |
|  | identity_statements | TEXT[] | Array of self-reinforcing identity invariants |
|  | active_season_name | VARCHAR(64) | Name of current dominant season |
|  | season_weights | JSONB | Relative distribution of discretionary attention |
| LifePillar | id | ENUM | deen, business, career, health, finance, family, growth |
|  | weekly_floor_target | JSONB | Metrics required to prevent decay |
|  | current_floor_status | ENUM | safe, threatened, breached |
| GoalNode | id | UUID | Unique identifier for execution nodes |
|  | parent_id | UUID | Foreign key self-reference |
|  | hierarchy_level | ENUM | vision_3yr, mission_1yr, boss_fight_1mo, daily_lever |
|  | metric_target | NUMERIC | Quantified target boundary |
|  | metric_current | NUMERIC | Realized aggregate measurement |
| metric_source_type |  | ENUM | manual, internal_module, mcp_tool |
| mcp_binding_id |  |  | Foreign key to mcp_goal_bindings linking external MCP server tools |

### 1.4 Edge Cases & Guardrails

1. **Anti-Perfectionism Session Persistence:** The 3-stage onboarding flow enforces automatic local drafting. Users may suspend onboarding at any point, with the system providing gentle re-entry nudges across a 72-hour grace period to prevent cognitive abandonment.

2. **Vision Drift Alarm:** If telemetry reveals that 0% of deep focus time has been allocated to the Active Season’s primary Boss Fight over 3 consecutive weekly cadences, the system suppresses tactical task generation and forces an existential review: *"Telemetry shows zero hours spent on your declared primary mission. Either your environment requires active defense, or this goal is no longer your authentic priority."*

3. **Over-Constraint Protection:** If a user configures minimum weekly floor metrics across all 7 pillars that exceed their audited discretionary capacity (Total Discretionary Hours = Total Hours - [Sleep + Job + Commute + Baseline Physiology]), the onboarding wizard rejects the configuration and highlights the mechanical deficit.

[image]

## Module 2: Time Perception, Focus, Telemetry & Cross-Device Blocking

### 2.1 Purpose & Temporal Theory

Retrospective human time perception expands when moments are marked by deep presence, contextual novelty, and deliberate milestone completion. Conversely, it collapses into a subjective blur when consciousness is surrendered to unstructured digital autopilot. Module 2 transforms abstract time into a visible, physically bounded resource while enforcing impenetrable digital perimeters across all user hardware.

### 2.2 Core Capabilities & Architecture

#### The Daily Highlight Engine

Operating on the foundational principles of [Make Time](https://maketime.blog/make-time-book/), the engine requires the user to declare exactly one non-negotiable 60 to 90-minute Highlight each calendar day. Highlights are categorized under one of three motivational primitives:

1. **Urgency:** High-consequence operational debt requiring immediate mitigation.

2. **Satisfaction (Mission):** Active Season Boss Fight milestones yielding long-term leverage.

3. **Joy:** Deliberately planned leisure, relational presence, or personal restoration.

The locked Highlight is projected across ambient surfaces: macOS dynamic menu bar item, iOS Lock Screen Live Activity, and Dynamic Island.

#### Temporal Horizon & Natural Chapter Slicing

1. Visual progress meters show the decay of remaining awake hours today and remaining business days this week, utilizing principles seen in [Gyroscope](https://gyrosco.pe/).

2. Days are sliced into 5 psychological chapters demarcated by the solar-calculated prayer intervals, breaking the monotonous 16-hour waking day into discrete, low-fatigue compartments.

#### Evening Memory Strip

A low-friction, end-of-day capture flow requiring less than 60 seconds:

1. Single-sentence narrative capture answering: *"What made today distinct from every other day in history?"*

2. Optional high-resolution contextual photo upload.

3. Quantitative Likert ratings (1–5) measuring Focus Integrity and Energy Level.

4. Stored entries are aggregated into a continuous horizontal life filmstrip in monthly retrospectives.

#### macOS Passive Telemetry Daemon

5. **Architecture:** A lightweight native Swift daemon executing as an unprivileged launch agent. Interfaces directly with NSWorkspace notifications and macOS Accessibility APIs.

6. **Sampling Rate:** Polls frontmost application bundle ID, window title strings, and active browser URLs (via AppleScript/Accessibility objects for Safari, Chrome, Brave, Arc) every 5 seconds.

7. **Idle State Detection:** Tracks hardware input events (CGEventSourceSecondsSinceLastEventType). Any duration exceeding 120 seconds without physical keyboard or mouse input transitions the daemon to an idle state, pausing task time accumulators.

8. **Classification Pipeline:** 1-minute aggregated activity windows are evaluated locally against rule graphs and locally cached LLM heuristics to determine context:

[Window Event / URL Sample]

            |

            v

+-----------------------+      No

| Matches Whitelist /   | -----------> [Local Context Classifier]

| Known Pattern Rule?   |                     |

+-----------------------+                     v

            | Yes                     (Calculates Similarity to Active

            v                          Highlight, Boss Fight, or Drift)

+-----------------------+                     |

| Immediate Log Entry   | <-------------------+

+-----------------------+



9. **Privacy Preservation Protocol:** No screen bitmap captures or keystroke sequences are recorded. Raw window title strings are sanitized locally, stripped of sensitive query parameters, and summarized before passing to any higher-tier reasoning model.

10. **Future Android Parity:** Via the same Flutter UI and Pigeon native bridge interface (FocusShieldService), Android will later implement app blocking and telemetry using Kotlin UsageStatsManager + AccessibilityService overlay shields, keeping 100% of cross-device sync logic identical.

#### Cross-Device Blocking & Laser Mode

11. **iOS Native Shielding:** Implemented directly via Apple's Screen Time framework (FamilyControls, DeviceActivity, and ManagedSettings), matching the local security model popularized by [Opal](https://apps.apple.com/us/app/opal-screen-time-control/id1497465230). The shield blocks access to designated app bundles and WebDomains at the system kernel level.

12. **macOS Shielding:** Combined implementation of a local Network Extension (content filter), system-level /etc/hosts redirection daemon, and native Safari/Chromium companion extensions that block navigation and render a full-screen pattern interruption banner.

13. **Real-Time Cross-Device Synchronization:** State changes transition over secure WebSockets with Apple Push Notification fallback:

macOS Terminal/App                       Relay Server                      iOS Device

       |                                      |                                |

       |--- 1. Start Highlight (POST) ------->|                                |

       |                                      |--- 2. APNs Silent Push ------->|

       |                                      |--- 3. WS Event (Active) ------>|

       |                                      |                                |-- 4. Apply ManagedSettings Shield

       |<-- 5. Acknowledge Block Applied -----|<-- 6. Confirm Protected -------|



The bidirectional latency from initiating a Highlight on macOS to the full application shield snapping shut on iOS is constrained to less than 2,000 milliseconds.

#### Autopilot Pattern Interrupts

When the telemetry engine detects uninterrupted drift (such as greater than 15 consecutive minutes on entertainment platforms, or a window switching rate exceeding 25 events per 10 minutes outside of communication tools), an interrupt is triggered. The active display surfaces a modal overlay projecting the user’s self-authored Anti-Vision statements:*"If a neutral observer watched your actions over the last 90 minutes, what would they conclude your life's priorities are?"*

### 2.3 Hidden Edge Cases & Specialized Features

+---------------------------------------------------------------------------------------+

| SYSTEM EVENT: Laser Mode Bypass Requested                                             |

+---------------------------------------------------------------------------------------+

| Select Bypass Channel:                                                                |

|                                                                                       |

| [A] 180-Second Thermal Delay                                                          |

|     * Screen displays a blank timer.                                                  |

|     * Closes if phone is placed face-down.                                            |

|                                                                                       |

| [B] Intentionality Friction Audit                                                     |

|     * User must type out: "I am actively breaking focus on [Highlight Name]           |

|       in order to open [Application Name] because [Reason]."                          |

|                                                                                       |

| [C] Emergency 5-Minute Pass                                                           |

|     * Immediate unlock.                                                               |

|     * Mandatory categorization: [Family] [Urgent Work] [Financial] [Boredom/Bypass]   |

|     * Automatically logged to the Sunday Executive Audit.                             |

+---------------------------------------------------------------------------------------+



1. **Context-Aware Semantic Routing:** The system recognizes that platforms like YouTube, LinkedIn, or GitHub can host high-leverage research or low-tier digital drift. When launching a Laser session, users can enable Research Mode. The telemetry engine inspects specific metadata (e.g., video category, page header) to permit technical documentation while killing algorithm recommendation sidebars and short-form video paths.

2. **Grace / Physical Restoration Mode:** A dedicated global switch designed for illness, high-stress family emergencies, or travel. Suspends Highlight streaks and active blocking friction without degrading user historical metrics, maintaining structural psychological safety.

3. **Offline Fault Tolerance:** Both the macOS Swift daemon and iOS Device Activity monitors execute tracking and shielding routines locally via SQLite stores. If network connectivity drops, all telemetry caches locally and executes a batch-reconciliation protocol upon connection restoration.

### 2.4 AI Supervisor & Proactive Calendar Scheduling Engine

#### Purpose: From Passive Calendar Sync to Active Chief-of-Staff

Rather than waiting for the user to manually drag tasks into empty gaps, LifeOS acts as an intelligent **Personal Supervisor** that evaluates *what* needs to be done, determines *when and how* the user performs that type of work best, and proposes ready-to-approve calendar events on Apple Calendar and Google Calendar.

#### Deterministic Optimal Slot Scoring (Rust Domain Engine)

Whenever the Supervisor recommends scheduling an action (Daily Highlight, ClickUp Boss Fight task, owned book/course session, workout, relative check-in, or car/asset maintenance errand), it scans open 15-minute slots across the next 7 days using four rules:

7. **Hard Exclusions (Never Double-Book):** Existing Apple/Google Calendar busy blocks, the 5 daily prayer windows (plus configurable 10–15 min buffer), and the Sleep/Wind-Down window.

8. **Biological & Telemetry Fit:** Matches task cognitive profile (deep_creative, operational_work, light_admin, physical_errand, social_relational) against the user's learned **Hourly Focus Curve** (derived from Module 2 Mac telemetry) and current **Energy Readiness** (Module 3 HealthKit).

9. **Context-Switch & Errand Clustering:** Keeps Day-Job and Private Venture blocks cleanly separated to avoid switching tax; clusters physical errands (e.g., car service, bank visit) into low-energy afternoon or commute windows.

10. **Constrained Utility Alignment:** Pulls priority scores from Doc 04's Priority Engine so Pillar Floor recoveries (Deen, Health, Family) and Active Season Boss Fights claim optimal slots before discretionary work.

11. **Cold-Start Fallback Rule (Days 1–14):** Until 14 full days of passive Mac telemetry establish a statistically learned Hourly Focus Curve, the Optimal Slot Scorer relies on the user's onboarding chronotype preset (defaulting to: Post-Fajr/Morning deep_creative, midday operational_work, Post-Asr physical_errand, and Post-Maghrib social_relational). On Day 15, the engine seamlessly shifts from the static preset to personalized telemetry-weighted focus curves without disrupting active schedules.

#### 3-Level Trust & Permission Ladder (Approval-First by Default)

14. **Level 1 — Propose & Ask (Default for All New Actions):** The Supervisor NEVER silently pollutes the user's calendar with unexpected events. Instead, it sends a calm **Schedule Proposal Card** (in Morning Ritual, Today Home triage banner, or Tier 2 nudge) explaining *why* that slot was chosen:

  1. Example: *"Supervisor Proposal: Schedule 'Car Oil Change & Inspection' on Thursday 4:15–5:15 PM (post-Asr, free gap, low cognitive energy needed). [Approve & Add to Calendar] [Shift Time] [Dismiss]"*

15. **Level 2 — Safe Auto-Block Rules (User Opt-In):** User may enable automatic calendar blocking strictly for pre-approved protective categories (e.g., Today's locked Highlight, Prayer time buffers, Wind-Down protection), tagged [LifeOS] so coworkers cannot book meetings over deep focus.

16. **Level 3 — Dynamic Ripple-Rescheduling:** If an urgent external meeting collides with a scheduled block—or morning Energy Readiness drops below 50%—the Supervisor detects the conflict and offers a 1-tap **Day Rebalance Plan** shifting affected events cleanly to the next optimal slot.

#### Calendar Write & Safety Architecture

17. **Providers:** Two-way read/write via **Google Calendar API** (freebusy.query, events.insert, events.patch, events.delete) and native **Apple EventKit** (EKEventStore) bridged to Flutter via Pigeon CalendarWriteService.

18. **Ownership Guardrail:** Every event created by LifeOS stores an idempotent lifeos_event_id metadata tag. LifeOS can NEVER modify or delete external events it did not create unless the user explicitly approves a reschedule action.

[image]

## Module 6: Spiritual & Relational Core (Deen & Silat al-Rahim)

### 6.1 Purpose: The Moral & Relational Anchor

High-performance self-regulation systems without ethical anchors and relational grounding create isolated, burned-out operators. Module 6 elevates faith (*Deen*) and familial/kinship preservation (*Silat al-Rahim*) into non-negotiable operational floors. This ensures that peak professional execution does not occur at the expense of moral and relational decay.

### 6.2 Spiritual Sub-Module (Relation with God)

#### Location-Aware Astronomical Calculation Engine

The system runs continuous local astronomical calculations for solar positions to identify the 5 daily prayer times (*Fajr*, *Sunrise*, *Dhuhr*, *Asr*, *Maghrib*, *Isha*). The engine dynamically adjusts to regional calculation standards based on geolocation:

[Core Astronomical Engine]

         |

         +---> Egypt: Egyptian General Authority of Survey

         +---> North America: ISNA Standard

         +---> Europe / UK: Muslim World League (MWL)

         +---> Gulf: Umm al-Qura University, Makkah

#### Pre-Prayer Buffer & Laser Mode Interoperability

1. **Graceful Ramp-Down:** 15 minutes prior to each prayer window, the system surfaces a gentle ambient alert. If a deep focus timer is currently active, it smoothly calculates a wrap-up prompt so intellectual tasks are concluded rather than abruptly interrupted.

2. **Auto-Pause Focus Timer:** At the onset of the prayer window, active Focus and Laser sessions are paused for up to 20 minutes. Focus scores are not docked, allowing spiritual duties to take mechanical precedence over productivity tracking.

3. **Liturgical Schedule Transitions:** On Fridays (*Jumu'ah*), the system shifts midday scheduling blocks to accommodate congregational prayers. During the holy month of Ramadan, the entire circadian allocation model automatically adjusts sleep, meal, and focus intervals to match the night-active rhythm of fasting.

#### Gradual Spiritual Development Engine

4. **Non-Judgmental Accountability:** Tracks daily prayers across four discrete execution states: *On-time in Congregation*, *On-time Individual*, *Late within Window*, or *Missed*. Correlates trends with physiological telemetry (e.g., identifying that *Fajr* prayer window misses correlate with bedtimes after 01:00 AM).

5. **Micro-Habit Scaffolding:** Employs incremental progression rules to attach small spiritual habits to biological anchors (e.g., 1 page of Quran immediately following Fajr prayer; morning Adhkar following breakfast).

### 6.3 Relational Sub-Module (Family & Silat al-Rahim)

#### Relational Topology & Contact Rings

Family, friends, and colleagues are organized into topological concentric rings, each carrying an enforced contact cadence:

        /-------------------------------------------------\

       /      Extended Silat al-Rahim (Bi-Weekly)          \

      /   /---------------------------------------------\   \

     /   /         Close Kin (Weekly Cadence)            \   \

    /   /   /----------------------------------------\    \   \

   |   |   |       Inner Household (Daily)            |    |   |

   |   |   |   Parents, Spouse, Children, Siblings    |    |   |

   |   |   \----------------------------------------/     |   |

    \   \         Uncles, Aunts, Grandparents            /   /

     \   \----------------------------------------------/   /

      \            Mentors & Key Allies (Monthly)          /

       \--------------------------------------------------/

#### Relational Floor Enforcement

1. **Interaction Logging:** One-tap contextual capture registering: *In-Person Visit*, *Voice Call*, *Digital Message*, or *Tangible Support/Gift*.

2. **Smart Interstitial Dispatch:** When a kinship contact crosses into overdue status based on their assigned ring, the priority scheduling engine elevates the Relational Floor Guard. It automatically schedules a 10-minute check-in call within an upcoming low-energy interval (such as an afternoon commute or walking window), strictly avoiding focused deep-work blocks.

3. **Relational Context Notebook:** Maintains an encrypted, structured profile for each primary family member detailing personal medical context, key milestones, stated aspirations, and pending commitments.

#### Professional & Colleague Relational Intelligence (Meetings, Calls & Smart Glasses)

4. Extends the Relational Topology beyond family rings to include a dedicated **Work Colleagues, Clients, Co-Founders & Strategic Peers** tier (professional_network — tracked separately from non-negotiable Silat al-Rahim family Floor Guards so work noise never drowns out family).

5. **Bi-Directional Promise & Commitment Ledger (****commitments****):** Automatically populated from ambient room microphones, macOS/iOS calls, and meetings (Doc 03 Section 5):

  1. **Commitments Made BY Me:** Anything you verbally promised someone (*"I'll send the API spec Tuesday"*), surfaced as a 1-tap approval card to create a ClickUp task or AI Calendar Supervisor block so you never break your word.

  2. **Commitments Made TO Me (Waiting-For):** Things colleagues or clients promised you, triggering calm follow-up prompts when due.

6. **5-Second Pre-Meeting & Smart Glasses Live HUD Brief:** Triggered automatically 5 minutes before a calendar meeting OR on-demand via Smart Glasses / voice when interacting with an opt-in recognized colleague:

  1. Displays: (1) Person & Role, (2) Last conversation summary & date, (3) Open promises owed in both directions, (4) Communication style & key personal/project context (e.g., *"Prefers concise bullet updates; currently focused on Q3 launch"*).

  2. **Ethical Boundary:** Strictly designed as an empathetic executive memory and follow-through aid—never manipulative psychological scoring or unconsented surveillance. Local opt-in voice/visual speaker matching stays 100% encrypted on user-controlled hardware.

### 6.4 Cross-Module Floor Guard Rules

The system enforces structural priority rules that prevent optimization in one dimension from eroding another:

[System Priority Escalation Matrix]

+----------------------------------------------------+

|  PRIORITY 1: Physical & Spiritual Invariants       |

|  - Daily Prayer Windows                            |

|  - 7+ Hour Sleep Windows                           |

+----------------------------------------------------+

                          |

                          v

+----------------------------------------------------+

|  PRIORITY 2: Relational Minimum Floors             |

|  - Zero First-Degree Relatives Overdue > 7 Days    |

+----------------------------------------------------+

                          |

                          v

+----------------------------------------------------+

|  PRIORITY 3: Active Season Boss Fights (Highlight) |

|  - 60-90 Minute Deep Focus Window                  |

+----------------------------------------------------+

                          |

                          v

+----------------------------------------------------+

|  PRIORITY 4: Discretionary Tasks & Tactical Admin  |

+----------------------------------------------------+



4. **The Absolute Floor Override:** Regardless of whether the user is in an extreme operational sprint, if a spiritual or kinship floor is violated (e.g., 3 consecutive missed prayers or parent check-in overdue by >7 days), the morning planning engine prevents the scheduling of discretionary tasks until this structural deficit is acknowledged and resolved.

[image]

## Technical Specifications Summary

### Telemetry Pipeline

5. **UI Layer:** Unified Flutter (Dart 3 + Impeller Metal/Vulkan) app across iOS, macOS, and future Android, communicating with thin native Swift (iOS Screen Time extensions, WidgetKit, Live Activities, macOS LaunchAgent) via type-safe **Pigeon** bindings.

6. **Relay & Sync Backend:** Rust (Axum + Tokio WebSockets + APNs fallback) delivering sub-2-second cross-device Laser Mode shielding with <1% CPU footprint on the native macOS Swift telemetry LaunchAgent.

7. **macOS Agent & Apple Silicon Optimization:** Native Swift binary with minimal resource consumption (<25MB resident memory, <0.8% average CPU utilization); telemetry window classification schedules execute via the Neural Engine where supported, minimizing battery draw on portable Macs.

### Platform Compliance

8. **Apple Privacy Declarations:** Fully adheres to Apple’s App Tracking Transparency and Screen Time Framework sandboxing guidelines. FamilyControls permissions are requested purely for self-management, maintaining clean audit parity.

9. **Apple Entitlement Note:** Screen Time blocking uses com.apple.developer.family-controls.development for immediate Day-1 private device installation, and submits Family Controls (Distribution) for the main app and all Screen Time extensions separately to unlock private Internal TestFlight and future App Store launch (full guide in Doc 06).

10. **Self-Hosted Encrypted Sync (Zero CloudKit Lock-In):** Uses TLS 1.3 transport to the self-hosted Rust + PostgreSQL 16 VPS, AES-256-GCM encryption at rest for sensitive payloads/OAuth tokens, and local SQLCipher-encrypted Drift SQLite caching—giving $0 CloudKit fees and 100% future Android parity.
