# 01 — LifeOS UX/UI Design System, Color Schema & Cross-Platform Screens

## Document Metadata

| Attribute | Specification |
| --- | --- |
| **Status** | Source of Truth (v3.1 — Frozen) |
| **Scope** | Visual design language, color psychology & hex tokens, typography, reference benchmarks, and screen-by-screen architecture for iPhone (iOS) and Mac (macOS). |
| **Primary Product Goal** | Make every single day visually tangible, calm, and memorable—eliminating the feeling of weeks slipping away while avoiding dashboard fatigue across 6 life modules. |

## 1. Core UX Philosophy & 6 Non-Negotiable Design Laws

1. **Now & Today First (Progressive Disclosure):** Never dump 6 modules onto the Home screen. The Home view shows only 4 focused cards: (a) Today's Highlight, (b) the Temporal Horizon Bar (awake hours + prayer anchors), (c) Next Best Action (including upcoming prayer or deep work block), and (d) an Actionable Triage Badge (finance approvals, habit check-ins). Deep analytics live one level down.

2. **Platform Asymmetry (Mac ≠ Stretched iPhone):**

  1. **iPhone:** Fast capture (less than 3 seconds), daily rituals (Morning Highlight, Evening Memory Strip), Lock Screen / Dynamic Island visibility, and Screen Time guardrails.

  2. **macOS:** Ambient menu bar countdown, silent window/URL telemetry, full-screen distraction shield, and high-bandwidth Weekly War Room & Strategy Reviews.

3. **Visceral Time Perception:** Time feels real when you can see it moving and attach memories to it. Every day is sliced by natural checkpoints (Fajr, Dhuhr, Asr, Maghrib, Isha, Sleep) and closed with a 1-sentence or 1-photo Memory Card so the Weekly Review shows 7 distinct chapters instead of a blur.

4. **Zero-Friction Triage Over Manual Forms:** Borrow swipe-to-approve cards for incoming finances, ClickUp tasks, and AI suggestions. The user confirms or corrects in 1 tap; Laya learns silently from every tap.

5. **Momentum Over Fragile Streaks:** Never reset a 45-day streak to 0 because of one sick day. Display an Exponential Momentum Ring (0–100%) and support explicit Grace/Sick Days to prevent abandonment.

6. **Calm, Non-Preachy Spiritual Presence:** Prayer times, Quran micro-sessions, and family check-ins are integrated as peaceful temporal anchors—never nagging red badges or guilt-inducing alerts.

## 2. Reference UX/UI Benchmarks & Visual Patterns

Every implementation agent must study these real-world reference products to match their polish, density, and interaction feel:

| Reference App | Official Link | Domain | Exact UI/UX Pattern to Adopt | Anti-Pattern to Avoid |
| --- | --- | --- | --- | --- |
| **Gyroscope** | [Gyroscope Health OS](https://gyrosco.pe/) | Holistic Biometrics & Life Score | Dark obsidian canvas, single unified Health/Energy Score ring, countdown urgency ("4.18 days left this week"), Places & Sleep timeline cards. | Overwhelming users with 15+ nested biomarker charts on the first screen. |
| **Sunsama** | [Sunsama Daily Planner](https://www.sunsama.com/) | Daily Rituals & Timeboxing | Dedicated guided flows: Morning Planning, Focus Mode, and Daily Shutdown with realistic time budgets and multi-tool intake sidebar. | Requiring heavy manual dragging every morning without AI pre-drafting. |
| **Opal** | [Opal Screen Time](https://apps.apple.com/us/app/opal-screen-time-control/id1497465230) | Screen Time & Focus Shield | Visceral time framing ("Hours reclaimed today", "Years saved"), frosted glass Focus Shield overlay, Deep Focus unbreakable lock mode, Lock Screen widgets. | Operating in isolation without knowing sleep readiness or daily Highlight status. |
| **Copilot Money** | [Copilot Money](https://www.copilot.money/) | Personal Finance & Triage | Single "To Review" swipe/tap transaction queue, color-coded category progress rings, clean net-worth sparklines, friendly customizable AI tone. | Reliance on US-only bank aggregators; needs local SMS/Apple Pay Shortcut triage for Egypt/MENA. |
| **Rize** | [Rize Automatic Time Tracker](https://rize.io/) | macOS Background Telemetry | Zero-timer macOS menu bar indicator, automatic app/project categorization, context-switching alerts, daily focus score timeline. | Pure work/agency billing focus disconnected from health, faith, and life vision. |
| **Make Time** | [Make Time Framework](https://maketime.blog/make-time-book/) | Daily Highlight & Reflection | 1-Highlight daily lock, visible countdown timer (Time Timer concept), 2-minute nightly reflection rating energy and focus. | Static paper/notes workflow without automated feedback loops. |

## 3. Color Schema & Visual Psychology ("Obsidian Sanctuary + Dawn Gold")

High-focus software used from Fajr (early morning) to late-night coding must reduce eye strain, feel deeply intentional (like a luxury watch or cockpit), and visually separate "Mission Focus" from "Spiritual Calm", "Health Vitality", and "Financial Clarity".

### A. Core Surfaces (Dark-First Default + Optional Warm Paper Light Mode)

| Token | Dark Mode Hex | Light Mode Hex | Usage & Psychological Role |
| --- | --- | --- | --- |
| bg.canvas | #0B0D12 | #F7F6F2 | Deep Midnight Obsidian (dark) / Warm Alabaster Paper (light). Zero harsh pure #000000 or #FFFFFF glare. |
| bg.surface | #131722 | #FFFFFF | Primary cards, triage sheets, Mac sidebar. Subtle depth separation. |
| bg.elevated | #1B2130 | #EFECE4 | Active modals, Focus Shield cards, floating Mac highlight pill. |
| border.subtle | #262E42 | #E2DDD2 | 1px hairline dividers separating time blocks and cards. |
| text.primary | #F4F6FA | #12151C | High-contrast primary headings and numbers (WCAG AAA). |
| text.secondary | #94A0B8 | #566075 | Timestamps, secondary subtitles, prayer countdowns. |
| text.muted | #5A657D | #8E97A8 | Completed items, metadata, inactive tabs. |

### B. Semantic Pillar Colors (Consistent Across Charts, Rings, Badges & Widgets)

| Life Pillar | Primary Hex | Soft Tint (15% bg) | Psychological Meaning & Usage |
| --- | --- | --- | --- |
| **Daily Highlight / Primary Mission** | #F5B041 (Dawn Amber Gold) | rgba(245, 176, 65, 0.14) | Warmth, urgency, preciousness of today's 1 defining block. Never used for trivial tasks. |
| **Spiritual / Deen Anchor** | #2DD4BF (Sanctuary Teal) | rgba(45, 212, 191, 0.14) | Serenity, clarity, timelessness. Used for prayer interval markers, Quran, charity, reflection. |
| **Health & Energy Readiness** | #34D399 (Vitality Emerald) | rgba(52, 211, 153, 0.14) | Biological recovery, sleep quality, workouts, HRV readiness ring. |
| **Finance & Wealth** | #60A5FA (Ledger Cobalt) | rgba(96, 165, 250, 0.14) | Analytical trust, clarity. Used for net worth, wallets, business runway. |
| **Family & Relations (Silat al-Rahim)** | #F472B6 (Warm Rose) | rgba(244, 114, 182, 0.14) | Human warmth and connection. Used for family check-in cadences. |
| **Knowledge & Deep Focus** | #A78BFA (Insight Violet) | rgba(167, 139, 250, 0.14) | Reflection, books, skills, AI System 2 weekly strategy cards. |

### C. System Status & Notification Severity Colors

1. **Urgent Interrupt (Tier 3):** #F87171 (Coral Crimson) — reserved strictly for health anomalies, critical blockers, or hard budget breaches.

2. **Gentle Warning / Floor Guard Dip (Tier 2):** #FB923C (Warm Tangerine) — used when sleep debt, drift, or family cadence dips below floor.

3. **Confirmed / Momentum Positive:** #34D399 (Emerald).

## 4. Typography, Spacing & Motion Standards

4. **Primary Sans (UI & Reading):** SF Pro Display / SF Pro Text on Apple platforms (automatic native legibility and Arabic support via SF Arabic), fallback Inter + IBM Plex Sans Arabic for web dashboards.

5. **Numeric / Time Telemetry:** Tabular numerals (font-variant-numeric: tabular-nums) mandatory on all countdowns, day progress bars, balances, and biometric rings so digits never jitter.

6. **Bilingual RTL/LTR Support:** Native support for Arabic SMS snippets, Quran/dhikr notes, and Arabic merchant names inside an English or Arabic UI layout without text clipping.

7. **Grid & Radius:** 8pt spacing grid; 16px card corner radius (iPhone), 12px card radius (macOS); 24px glassmorphic sheet radius.

8. **Motion:** Calm, purposeful spring curves (response: 0.35, dampingFraction: 0.85). No bouncy gamified confetti that cheapens the sanctuary feel; use subtle luminous ring completion pulses.

## 5. iPhone (iOS) Screen-by-Screen Architecture

### Navigation Shell (4 Tabs + Global Quick-Capture FAB)

9. **Today (Home):** The calm daily cockpit.

10. **Horizon (Time & Plan):** Weekly Highlight calendar, ClickUp multi-workspace queue, Focus sessions, Screen Time ledger.

11. **Pulse (Life Modules Hub):** Clean 2x2+ grid entry into **Finance**, **Health & Habits**, **Deen & Relations**, and **Knowledge Library**.

12. **Future Self (Strategy & AI):** Vision/Anti-Vision North Star, 3-Year to Daily Goal Tree, AI Weekly Strategist chat, Memory Timeline.

13. **Floating Quick-Action (+) / iPhone Action Button:** 1-tap menu for Log Expense, Add Memory Moment, Start Laser Session, or Voice Note.

### Detailed iOS Screens & System Surfaces

14. **Lock Screen Widgets & Dynamic Island / Live Activity:**

  1. *Lock Screen Circular:* Day Remaining % ring + Next Prayer countdown.

  2. *Lock Screen Rectangular:* Today's Highlight title + status checkbox.

  3. *Live Activity (Active Laser Mode):* Dawn Gold countdown bar + "Protecting Focus (42m left)" + quick Pause/Complete button.

15. **Onboarding — 3-Stage Excavation Flow (Full-Screen Card Wizard):**

  1. Clean, distraction-free dark typography (1 question per screen, voice-to-text mic button enabled).

  2. Stage 1: Anti-Vision & 3-Year Vision + Identity Statements.

  3. Stage 2: Resource/Book Scan (type or photo of bookshelf), Health Baseline & Conditions, Prayer & Family Non-Negotiables.

  4. Stage 3: Active Season selector (e.g., "Build My Business") + Boss Fight (1-Month Milestone) + Capacity Cap confirmation (max 1–2 starter micro-habits).

16. **Morning Highlight Ritual (Modal Flow, 90 seconds):**

  1. Header: "Good morning. Energy Readiness: 84% (7h 12m sleep)."

  2. Shows AI-suggested Highlight (derived from Priority Engine + ClickUp personal/work tasks) + 2 alternatives.

  3. User selects Highlight, picks 60–90m time slot between prayer windows, and locks Today's 2 tiny habits.

17. **Today Home Screen (Top to Bottom):**

  1. *Temporal Horizon Strip:* Horizontal bar showing Fajr → Dhuhr → Asr → Maghrib → Isha → Sleep with a glowing "You are here" dot and "6h 20m awake left".

  2. *Hero Card — Today's Highlight:* Dawn Gold border, big title, single primary button ("Enter Laser Mode"), progress bar.

  3. *Pending Triage Banner (Collapsible):* e.g., "2 Finance items to confirm · 1 AI Suggestion" (opens swipeable bottom sheet; also surfaces **AI Supervisor Schedule Proposals**, e.g., "Supervisor: Move Car Oil Change to Thu 4:15 PM (post-Asr) · [Approve & Add] [Shift] [Skip]"—strictly keeping the 4-card Home cap intact by grouping proposals inside the single collapsible Triage sheet).

  4. *Today's Micro-Habits & Spiritual Anchors:* Compact 1-tap check-in pills with Momentum % (no brittle streaks).

  5. *Next Up Timeline:* Next 2 calendar/ClickUp blocks + upcoming family check-in nudge if due.

18. **Copilot-Style Finance Triage Bottom Sheet (Triggered by Shortcut/Notification or Banner):**

  1. Shows parsed transaction card: Merchant / Counterparty, Amount (EGP/USD), Source Wallet (InstaPay / Banque Misr / Vodafone Cash / Card), Laya predicted tag (Business Investment · 91% or Needs Review).

  2. Need vs. Want vs. Growth vs. Charity pill selector + optional 1-line note + big Confirm button.

19. **Focus Shield Overlay (Native iOS ManagedSettings Shield):**

  1. Triggered when opening a blocked app during Laser Mode or after hitting daily drift threshold.

  2. Frosted obsidian screen showing: Today's Highlight, remaining focus time, and the Pattern Interrupt question (*"Does opening Instagram move you toward your 3-Year Vision?"*).

  3. Two buttons: Return to Highlight (primary Dawn Gold) and Emergency 5-Min Unlock (muted, requires 1-sentence reason logged to evening review).

20. **Evening Shutdown & Memory Anchor Flow (2 minutes, triggered post-Isha or custom time):**

  1. Did today's Highlight happen? (Yes / Partial / No + 1-tap blocker tag: Low Energy, Unplanned Work, Distraction).

  2. Energy & Focus 1–5 slider.

  3. **Memory Anchor:** "What is the 1 thing you want to remember today for?" (1 sentence + optional photo from today's camera roll).

  4. Quick preview of Tomorrow's auto-drafted Highlight so the user goes to sleep with mental closure.

21. **Module Deep Views (Accessible from Pulse Tab):**

  1. *Finance View:* Multi-wallet cards, Need/Want/Growth ring chart, Monthly Cashflow vs. Business Runway bar, Recurring Bills, Transaction Search. Includes dedicated **Assets & Net Worth Allocation Sub-Tab**: displays a clean **Net Worth Allocation Ring** (Liquid Cash vs. Business Runway vs. Appreciating Assets vs. Depreciating Assets), individual **Asset Cards** (e.g., Vehicle card showing exact model, live Mark-to-Market band Low–Median–High with source pills from Dubizzle/FB Marketplace, monthly petrol/repair TCO, and next maintenance date), and **Asset Acquisition Goal Cards** with a clear **Safety Guardrail Meter** (showing 6-month Emergency Cash Floor + Max % Net Worth Cap + Trade-In Swap Gap + projected Safe-to-Buy date).

  2. *Health & Habits View:* Energy Readiness score, Sleep/HRV trend, Active Micro-Habits with 66-day automaticity progress bar, Health Conditions profile, Connected Wearable status.

  3. *Deen & Relations View:* Prayer timeline & weekly consistency heat-strip, Quran/Dhikr gentle log, Charity/Sadaqah tracker, Relatives Cadence list (Green = contacted recently, Amber = due soon, Rose = overdue).

  4. *Knowledge Library View:* Owned Books & Courses shelf sorted by **Goal Relevance Score** for the active season, active reading progress, "Extracted Experiments" linked to habits/tasks.

## 6. macOS Companion & War Room Architecture

### A. macOS Menu Bar Companion (Always-On Ambient Layer)

22. **Menu Bar Pill:** Displays [Gold Dot] 42m · Ship Shelvo Auth during Laser mode, or [Teal Dot] Asr in 28m during normal flow.

23. **Click Popover (380x520px):**

  1. Current Highlight status + 1-click Start/Pause Laser Mode (syncs instantly to iPhone Shield).

  2. Live Focus Breakdown today (Deep Work vs. Work Maintenance vs. Drift).

  3. 1-click Quick Capture (Expense, Task, Idea, Book Quote) with global hotkey Cmd + Shift + Space.

  4. Active Distraction Blocker toggle.

### B. Full macOS Desktop App ("The Strategy War Room")

24. **3-Column Linear/Sunsama-Inspired Layout:**

  1. *Left Rail (220px):* Today, Weekly War Room, Memory Timeline, ClickUp Workspaces (Work vs. Private), Finance Ledger, Health & Habits, Knowledge Library, Connectors & AI Rules.

  2. *Center Canvas:* Timeboxed Day/Week visual grid showing **Actual Passive Telemetry** (from Mac daemon, Rize-style) side-by-side with **Planned Highlight & Prayer Anchors**, making time leaks unmistakable.

  3. *Right Inspector (320px):* Context-sensitive AI System 2 Assistant (OpenCode Go) showing task priority breakdown, linked books/notes, Weekly Strategy Review insights, and the **AI Supervisor Schedule Queue** (1-click Approve/Shift proposed calendar events directly onto the Center Canvas timeline).

25. **macOS Drift Interceptor Overlay:**

  1. If Mac telemetry detects 10+ minutes on a drift domain (e.g., YouTube/X/Reddit) while today's Highlight is incomplete, a calm translucent floating banner appears at top-right showing Today's Highlight and a 1-click Close Tab & Resume Highlight button. During Strict Laser Mode, blocked domains resolve to a local Sanctuary Shield page.

## 7. Accessibility, Localization & Design Handoff Tokens

26. All UI components must be built from a single shared Design Token JSON (tokens.json) that generates LifeOSTokens for Flutter (iOS, macOS, Android) and native SwiftUI extensions (WidgetKit, Dynamic Island Live Activities, iOS Focus Shield).

27. Support Dynamic Type, VoiceOver labels, keyboard-first navigation on macOS (Cmd+K Command Palette), and seamless Arabic/English mixed-script rendering in all transaction, note, and book fields.

## 8. Strict UI/UX Engineering Rules for Autonomous Agents (Zero-Code-Review Quality Bar)

Because the founder will not inspect UI code manually, every UI Pull Request MUST strictly satisfy these 10 enforceable rules (verified by CI Golden Tests + Automated PR Review):

7. **Single-Source Token Law (Zero Magic Numbers):** Never hardcode hex colors, font sizes, border radii, or spacing integers inside widgets. Every visual attribute MUST reference generated LifeOSTokens (tokens.json).

8. **120Hz Impeller Performance Budget (<8.33ms/frame):**

  1. Use const constructors everywhere possible.

  2. Isolate ticking timers, Focus countdown rings, and Temporal Horizon animations inside RepaintBoundary so the rest of the screen never repaints.

  3. Never run heavy computation, JSON decoding, or image resizing on the main UI isolate.

9. **Mandatory 5-State Screen Completeness:** Every screen and card MUST explicitly implement all 5 visual states—no blank screens or raw exceptions allowed:

  1. Loading (calm obsidian shimmer skeleton matching exact layout geometry—never generic spinning wheels centered on blank pages)

  2. Empty (purposeful guidance + 1 clear primary CTA)

  3. Populated (primary designed state)

  4. Offline / Cached (subtle muted indicator showing local Drift cache is active)

  5. Error (calm, human-readable message + 1-tap Retry; never raw stack traces or HTTP codes)

10. **Native Tactile Feel (Haptics, Physics & Platform Adaptation):**

  1. iOS: Native BouncingScrollPhysics, edge-swipe back navigation, contextual HapticFeedback (light impact on habit check-in, medium impact on Highlight lock, selection click on finance triage confirm).

  2. macOS: Native keyboard navigation (Cmd+K Command Palette, Cmd+Shift+Space Quick Capture, Esc to dismiss modals), hover states on every clickable element, responsive 3-column desktop scaling (min window width 1024px).

  3. Future Android: Material 3 adaptive navigation transitions, edge-to-edge transparent system bars, and native predictive back gesture support.

11. **Bilingual & RTL Arabic/English Integrity:**

  1. Use directional layout APIs exclusively (EdgeInsetsDirectional, AlignmentDirectional, TextAlign.start)—NEVER hardcoded left/right padding or alignment.

  2. Mixed Arabic/English strings (such as Egyptian bank SMS, InstaPay counterparties, and Quran/dhikr notes) MUST wrap gracefully without overflow (RenderFlex overflow is an automatic CI failure).

12. **Touch Targets & Ergonomic Reachability (Apple HIG + Material 3):**

  1. Minimum interactive touch target: 48x48dp (44x44pt minimum on iOS).

  2. Primary daily actions ("Enter Laser Mode", "Confirm Transaction", "Log Memory") MUST live in the bottom thumb-reach zone on iPhone.

13. **Information Density Cap (Anti-Bloat Law):**

  1. Home ("Today") screen MUST NEVER exceed 4 top-level cards above the fold.

  2. Maximum 1 primary Dawn Gold (#F5B041) CTA button visible per viewport so attention hierarchy stays unmistakable.

  3. Maximum 2 font families (SF Pro / Inter + Arabic counterpart) and tabular numerals (FontFeature.tabularFigures()) on every counter, balance, and clock.

14. **Calm Sanctuary Motion Rules:**

  1. Standard UI transitions: 220–320ms smooth decelerating curves; modal sheets: calm spring (dampingFraction ~0.85).

  2. Respect OS disableAnimations / Reduce Motion accessibility setting automatically.

  3. Zero cheap gamified confetti explosions, flashing red badges, or aggressive pulsing banners.

15. **WCAG AA/AAA Contrast & Dynamic Type:**

  1. Primary text contrast >= 7:1 (AAA); secondary text & controls >= 4.5:1 (AA) in both Obsidian Dark and Warm Paper Light modes.

  2. Every screen must survive 1.3x system Dynamic Type text scaling without clipping or overlapping text.

16. **Mandatory Automated Golden Screenshot Verification:**

  1. Every new or modified screen MUST ship with Flutter Golden Tests rendering 3 variants: **Obsidian Dark (EN)**, **Warm Paper Light (EN)**, and **Obsidian Dark RTL (AR)**—attached as visual artifacts in the PR so visual polish is verified before merge.

## 9. Complete Supporting UX Flows (v3.1 — Zero Missing Screens)

All supporting flows follow Sections 3, 4, and 8 strictly (Obsidian Sanctuary + Dawn Gold tokens, 4-card Home cap, 5 states, RTL Arabic/English safety, and 3-variant Golden Tests). Full component specs are mirrored in [Doc 07 Section 6](https://docs.google.com/document/d/1ZWCCQZqmLU1ZXPsX-LqyHMlxL7gYa8C4ALudZYfWwt8/edit):

28. **9.1 Auth, Pairing & Progressive Permissions:** First-party Email+Password Login/Register (Argon2id + rotating JWT, Apple Guideline 4.8 exempt), optional Face ID/Touch ID lock, QR/6-digit Mac Pairing sheet, and contextual OS permission pre-prompts with Denied-State Recovery banners.

29. **9.2 Guided Egypt Finance Shortcuts Wizard:** Step-by-step iOS Personal Automations setup for Apple Pay & Egyptian Bank/InstaPay/Vodafone Cash SMS + .shortcut downloads + interactive "Test SMS Parser" sandbox.

30. **9.3 Knowledge Library, Active Subscriptions & Unified Category Life Hubs:**

  1. Segmented toggle (By Goal Priority | By Category) + 3 sub-tabs (Owned, Active Subscriptions with 5-day Renewal Audit, Value Search with 4-Tier Acquisition ROI Card).

  2. **Category Life Hub Screen** (accessible from Knowledge, Finance category chips, or up to 3 pinned hubs in Pulse): Parent Pillar tinted header + 4 sections (*Resources & Learning*, *Execution & Skills/MCP*, *Category Financial Investment & ROI*, *AI Next Best Step*). Never adds cards to Today Home.

31. **9.4 Daily Medication, Supplement & Lab Protocol UX (Module 3.4):**

  1. Grouped time-window regimen pills (Morning Fasted, With Lunch, Before Sleep + 1-tap Take All in Slot) embedded inside existing Today Home **Card 4** (preserving the 4-card cap).

  2. Calm Vitality Emerald **Fasted Coffee/Meal Buffer Countdown Pill** in Temporal Horizon & Live Activity upon logging fasted medication (e.g., Levothyroxine).

  3. **Regimen & Labs** Sub-Tab inside Health & Habits Deep View: visual 24h Safe Spacing Timeline (flagging mineral/drug conflicts with 1-tap Auto-Space Safely), Refill Stock counter linked to pharmacy transactions, Lab Biomarker trends + 1-tap Export Doctor Summary, and mandatory non-diagnostic educational disclaimer.

32. **9.5 Future Self Coach Inline Cards & Settings Parity (iOS + macOS):** Structured inline action cards inside System 2 chat (Supervisor Schedule Proposal, Acquisition ROI, MCP Write Approval, Weekly Scorecard), plus Settings housing the 1-tap **Grace/Sick Mode** toggle, searchable **AI Memory Inspector**, 1-click **Export All Data**, and mandatory **Delete Account & All Data** (Apple Guideline 5.1.1(v)).
