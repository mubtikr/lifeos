# 03 — Core Modules Spec: Automated Finance, Health/Habits, Knowledge & Integrations

## Document Metadata

1. **Status:** Source of Truth (v3.1 — Frozen)

2. **Modules Covered:** Module 3 (Health, Biometrics & Gradual Habit Engine), Module 4 (Automated Finance & Multi-Wallet Ledger), Module 5 (Knowledge & Resource Brain), and External Integrations SDK

3. **Module Ownership & Event Bus Boundaries:**

  1. **Module 3 owns:** biometric_samples, daily_readiness, health_conditions, habits, habit_logs, health_regimens, regimen_logs, health_lab_results. Emits: biometric.synced, biometric.anomaly, readiness.computed, habit.missed_consecutive, regimen.taken, regimen.missed_critical, regimen.interaction_warning, regimen.refill_due.

  2. **Module 4 owns:** accounts, transactions, budgets, assets, asset_valuations, asset_maintenance_schedules, asset_goals. Emits: transaction.captured, subscription.detected, asset.maintenance_due, asset.moneypit_alert.

  3. **Module 5 owns:** knowledge_items, knowledge_experiments, subscriptions, subscription_catalog_items, acquisition_recommendations, life_categories, entity_categories. Emits: knowledge.experiment_created, subscription.unused_warning, category.assigned.

  4. **External Integrations owns:** external_tasks, mcp_servers, mcp_tools_cache, mcp_goal_bindings, mcp_metric_snapshots, sensory_devices, ambient_sessions, meeting_transcripts, speaker_profiles. Emits: task.synced, mcp.metric_updated, sensory.utterance_filtered, meeting.distilled.

## MODULE 3: Health, Biometrics & Gradual Habit Engine

### 3.1 Purpose: Energy as the Fuel & Science-Backed Gradual Change

Attempting to overhaul multiple habits simultaneously produces cognitive overload, decision fatigue, and systemic relapse. Behavioral research indicates that habit automaticity requires a median duration of 59–66 days (ranging across individuals from 18 to 254 days) and functions as a direct product of the [BJ Fogg Behavior Model](https://behaviormodel.org/) (B = M * A * P). Module 3 monitors real-time physiological readiness and enforces progressive behavioral overload to ensure long-term neural stabilization.

### 3.2 Health & Biometric Monitoring

#### Unified Biometric Ingestion

1. **Primary Bridge (Apple HealthKit):** Continuous background synchronization of sleep staging (Core, Deep, REM, Awake), Resting Heart Rate (RHR), Heart Rate Variability (HRV via SDNN and RMSSD), step counts, active energy expenditure, recorded workouts, body mass, and blood oxygen saturation (SpO2). Natively aggregates data from Apple Watch, [Oura Ring](https://ouraring.com/), [Ultrahuman Ring AIR](https://www.ultrahuman.com/), [Whoop](https://www.whoop.com/), and Amazfit/Zepp devices syncing through HealthKit.

2. **Custom Wearable / DIY Hardware Bridge:** Exposes an authenticated REST endpoint (POST /v1/integrations/biometrics/ingest) alongside an iOS CoreBluetooth (BLE) standard heart-rate and activity adapter. This facilitates arbitrary ingest from custom hardware, DIY microcontrollers, or unsupported rings/bands.

3. **Cross-Platform Bridge Architecture:** The Flutter BiometricHealthService interface wraps native **Swift Apple HealthKit** on iOS first, and cleanly integrates **Kotlin Google Health Connect** when Android launches—both feeding identical biometric normalization and daily readiness math implemented centrally in the Rust backend.

| Ingestion Parameter | Transport Layer | Payload Attributes | Processing Latency Target |
| --- | --- | --- | --- |
| HealthKit Observer | Native iOS Background Query | Staged sleep, RHR, HRV, Active Energy | Real-time on OS delivery (< 10s) |
| Ingest Webhook | HTTPS POST (Bearer Auth) | Device ID, Metric Type, Timestamp, Value, Units | < 250ms pipeline execution |
| CoreBluetooth Adapter | Standard BLE Profile | Instantaneous HR, RR-Intervals | Local buffered streaming (< 1s) |

#### Health Profile & Medical Conditions Graph

4. Persists chronic, latent, and transient medical conditions (e.g., exercise-induced asthma, patellofemoral knee syndrome, adenosine/caffeine clearance profiles, essential hypertension, systemic allergens, and active pharmaceutical/supplement regimens).

5. **Safety Constraint Layer:** Evaluates all System 2 algorithmic suggestions against clinical constraint rules. For example, joint injury flags intercept and nullify high-impact plyometric or running recommendations, while metabolic profile constraints adjust the circadian caffeine cutoff window to 9 hours prior to target sleep onset.

#### Daily Energy Readiness Engine (0–100 Scale)

Readiness scores are computed daily upon wake detection using a rolling 7-day Gaussian baseline:

1. **Sleep Duration Contribution (35%):** Total nocturnal restorative sleep vs. 7-day baseline demand.

2. **Sleep Architecture & Timing Consistency (20%):** Regularity of bedtime and wake anchors alongside Deep/REM proportion.

3. **HRV Anomaly Ratio (25%):** Morning log-transformed RMSSD compared to standard deviation bands.

4. **Resting Heart Rate Deviation (10%):** Absolute deviation below or above baseline RHR.

5. **Subjective Calibration Input (10%):** Discrete user morning check-in state.

6. **Days 1–6 (Baseline Calibration):** When fewer than 7 days of HRV/RHR samples exist, compute Readiness from Sleep Duration (70%) + Subjective Check-In (30%) and display a calm "Calibrating Baseline (Day X/7)" badge.

7. **No Wearable Connected (Zero-Hardware Mode):** LifeOS remains 100% functional using the 2-second Morning Subjective Energy Slider (1–5) + optional manual sleep hours, automatically upgrading to biometric Readiness the moment Apple HealthKit or a custom ring/band connects.

**Urgent Health Anomaly Flagging:** System 1 identifies multi-day sleep deprivation (under 5 hours across consecutive nights), acute RHR elevation (+10 bpm above baseline indicating acute infection or systemic overtraining), or omitted essential medical regimens. Flags escalate directly to a Tier 3 Critical Alert.

### 3.3 The Gradual Habit Engine (Progressive Overload for Life)

#### Capacity Cap Rule (Anti-Burnout Guard)

The engine limits the user to a strict ceiling of maximum 2 concurrent active "Building" habits. Any attempts to initialize an additional habit while existing behaviors remain below an 80% automaticity threshold automatically route the new habit to the Habit Incubator Queue with an explicit unlocking criteria log.

#### Tiny-Habit Anchoring (BJ Fogg Protocol)

All behavioral acquisitions begin as a micro-action requiring under 2 minutes of active execution, bound to a stable anchor:

*Anchor Pattern:* "Immediately after [Anchor Event], I will [Micro-Action]."

1. **Weeks 1–2 (Seed Phase):** Micro-scale execution focused exclusively on lowering initiation friction and establishing the neurological loop (e.g., complete 5 bodyweight squats or read 1 physical page).

2. **Weeks 3–6 (Sprout Phase):** Once the 14-day execution consistency clears 80%, the engine triggers an automated progressive expansion of 25–50% total volume.

3. **Weeks 7–10 (Rooted Phase):** Habit scales to full operational volume (e.g., complete 30-minute structured session). Upon maintaining target volume for 14 continuous days, the habit transfers to the "Maintenance" tier, liberating an active slot in the Capacity Cap.

#### Exponential Momentum Score (Replacing Brittle Streaks)

Habit stability is tracked via a 21-day weighted moving average score (0–100%), preventing the psychological demotivation inherent to standard binary streaks.

| Scenario | Streak Impact | Momentum Score Impact | Algorithmic Response |
| --- | --- | --- | --- |
| Single Missed Day | Drops to 0 days | Drops 7% (e.g., 88% to 81%) | No operational change; reinforce next anchor |
| Consecutive Miss (Day 2) | Stays at 0 days | Drops 14% (e.g., 81% to 67%) | Friction audit initiated; prompts micro-downgrade |
| 14-Day Consistency > 80% | Increments to 14 | Climbs to > 90% | Triggers ladder upgrade recommendation |

### 3.4 Smart Medication, Supplement & Lab Protocol Engine

Daily medications and supplements directly govern baseline energy, focus, and sleep—yet standard pill reminders fail because they ignore absorption rules, food/coffee timing, and drug-mineral conflicts. Module 3.4 brings clinical-grade operational rigor (inspired by Apple Health Medications, Medisafe, MyTherapy, Bearable, and Thyra) while remaining strictly educational and non-diagnostic.

#### 1. Unified Regimen Registry (health_regimens & regimen_logs)

6. Supports any prescription, vitamin, mineral, or temporary treatment classified into 4 urgency tiers:

  1. prescription_critical (e.g., Levothyroxine / T4 — eligible for **Tier 3 Urgent Missed-Dose Alerts** and strict brand-consistency notes).

  2. daily_supplement (e.g., multivitamins like Limitless Man, Omega-3, Vitamin D3, Magnesium for sleep — calm **Tier 2** anchor reminders).

  3. temporary_course (e.g., 7-day antibiotic with automatic start/end dates).

  4. as_needed_prn (e.g., analgesic, antihistamine — logged on demand without nagging reminders).

7. Each regimen stores: name, active_ingredients[] (normalized tags such as levothyroxine, calcium, iron, magnesium, zinc, omega_3, vitamin_d, caffeine), dosage_amount, dosage_unit, timing_anchor (upon_waking_fasted, after_fajr, with_breakfast, with_main_meal, after_maghrib, before_sleep, fixed_time), food_rule (empty_stomach, with_meal, with_fatty_meal, any), brand_consistency_required, and **Refill Inventory** (pills_remaining, refill_threshold_days default 7, pack_size, estimated_pack_cost_egp).

#### 2. Deterministic Pharmacokinetic Timing & Interaction Guard (Pure Rust domain/)

8. **Mandatory Educational Disclaimer:** All timing and interaction alerts display *"Educational safety check based on standard guidelines — always confirm dosing changes with your doctor or pharmacist."*

9. **Empty-Stomach & Coffee/Food Buffer Timer:** Logging a fasted medication (e.g., Levothyroxine) automatically activates a calm **30–60 minute Buffer Countdown** (configurable, default 45 min) on the Temporal Horizon / Live Activity so the user knows the exact minute breakfast or morning espresso is safe without impairing absorption.

10. **Automated Mineral & Drug Separation Guard (****4-Hour Rule****):** Evaluates active_ingredients[] across all active regimens whenever a new item is added or scheduled. Automatically detects known absorption conflicts—for example, multivitamins containing Iron, Calcium, or Magnesium (such as Limitless Man) or standalone Magnesium supplements binding to Levothyroxine—and enforces a **>= 4-hour separation window**:

  1. *Example Auto-Structured Safe Stack:*

    1. **Slot 1 — Upon Waking / Post-Fajr (Fasted):** Levothyroxine (T4) -> starts 45m coffee/meal countdown.

    2. **Slot 2 — Lunch / Main Meal (>= 4h after T4, With Fat):** Multivitamin + Omega-3 (fat-soluble vitamins & Omega-3 absorb best with food, safely >4h after T4).

    3. **Slot 3 — Pre-Sleep Wind-Down (30–60m before bed):** Magnesium (supports sleep latency, safely separated from T4).

11. **Dynamic Late-Dose Ripple Shift:** If the user logs a morning fasted medication late (e.g., 10:30 AM instead of 7:00 AM), the Rust engine automatically shifts today's conflicting mineral/multivitamin slot forward (to >= 2:30 PM) and displays the updated safe time so absorption is never accidentally compromised.

12. **Ramadan & Fasting Auto-Adaptation (Cross-Module with Module 6 Deen):** When Ramadan schedule mode activates, prompts the user to switch to a clinician-approved fasting timing template (e.g., fasted pre-Suhoor or 3–4h post-Iftar bedtime spacing) instead of firing invalid daytime pill reminders.

#### 3. Stock Tracking, Pharmacy Finance Sync & Lab Biomarkers (health_lab_results)

13. **Auto-Decrement & Refill Alerts:** Every 1-tap Taken log decrements pills_remaining. When stock reaches <= refill_threshold_days, emits regimen.refill_due (Tier 1/2) with estimated cost and optionally queues a pharmacy errand in the AI Calendar Supervisor.

14. **Pharmacy Purchase Sync (Cross-Module with Module 4 Finance):** Laya System 1 recognizes Egyptian pharmacies (El Ezaby, Seif, 19011, Roshdy, Misr Pharmacies) and tags spending under the Health & Supplements Unified Category while offering 1-tap inventory restock.

15. **Lab Results & Doctor-Ready Summary:** Logs periodic lab panels (e.g., TSH, Free T4, Vitamin D, Ferritin, B12, HbA1c, Lipids) with reference bands, next test due date (feeds AI Calendar Supervisor to propose a morning fasting lab appointment), and 1-tap shareable Markdown/PDF summary for clinician visits.

16. **Biometric Adherence Correlation:** System 2 correlates adherence logs with HealthKit sleep & Energy Readiness (*"Deep sleep averaged +18m on nights Magnesium was logged before 11 PM"*).

## MODULE 4: Automated Personal Finance & Wealth Engine

### 4.1 Purpose: Effortless Awareness Aligned with Future-Self Goals

Module 4 unifies frictionless automated capture across cash, regional Egyptian/MENA payment ecosystems, and global multi-currency structures. It incorporates behavioural intentionality tagging inspired by modern triage paradigms like [Copilot Money](https://www.copilot.money/), replacing manual spreadsheets with real-time intent classification.

### 4.2 Multi-Channel Capture Pipeline (Built for iOS Constraints)

#### Channel 1 — Apple Pay & Native Wallet Interception

1. Native iOS Personal Automation triggers an exported LifeOS App Intent immediately upon near-field communication (NFC) transaction completion.

2. Provides structured parameters: Merchant, Raw Amount, Card Identifier, and Timestamp.

3. System 1 locally parses transaction parameters within 1000ms, displaying an actionable Live Activity notification: *"Paid 185 EGP at Zayed Coffee · Class: Want/Treat (92% confidence) — [Confirm] [Reclassify]"*.

#### Channel 2 — Regional Financial Parser (SMS, InstaPay & Mobile Wallets)

4. Custom iOS Shortcuts templates ingest transactional SMS alerts from banking institutions (e.g., CIB, Banque Misr, NBE, QNB), the national Egyptian payment engine [InstaPay](https://www.instapay.eg/), and localized telco wallets (Vodafone Cash, Orange Cash, Etisalat Cash).

5. Trigger conditions identify English and Arabic financial syntax (تم خصم, تم تحويل, تم ايداع, InstaPay, EGP, USD).

6. Data payloads are routed to the deterministic regex engine with a multilingual fallback, extracting transaction direction, parsed amount, ISO currency code, origin account, destination party, and remaining balance.

7. System triggers an instant modal triage chip for ambiguous transfers: *"Assign InstaPay transfer of 1,500 EGP to Ahmed"* with options: Family, Business Operation, Bill/Fixed Need, Split/Reimbursable, Loan/Receivable.

#### Channel 3 — Rapid Manual Entry & Recurring Engine

8. Lock Screen and macOS system shortcuts (Cmd+Shift+Space) enable natural language input processing (e.g., "50 taxi cash" evaluates to Amount: 50, Currency: Default EGP, Category: Transport, Source: Cash Wallet).

9. Schedules incoming recurring receivables (fixed client retainers, payroll distributions, fractional real-estate dividends) and active subscriptions (servers, SaaS domains, utility distributions) with pre-charge validation alerts dispatched 72 hours prior to execution.

10. **Future Android Advantage & Parity:** While iOS relies on Apple Pay and SMS iOS Shortcuts (via Swift AppIntents), the identical Flutter Finance Triage UI and core Rust financial parser will seamlessly bind to Android's native NotificationListenerService and SMS broadcast receivers upon Android rollout. This unlocks zero-Shortcut, fully automated ingestion of Egyptian banking alerts, InstaPay transfers, and Vodafone Cash notifications.

### 4.3 Multi-Wallet & Intent Taxonomy

#### Account Structure

The ledger maintains multi-currency double-entry isolation across:

1. Physical Cash Accounts

2. Commercial Bank Checking and Savings

3. Credit Cards and Revolving Facilities

4. Mobile Telephony Wallets (Vodafone Cash)

5. Global Equity, Asset, and Crypto Accounts

6. Business Operational Accounts

Supported base denominations include EGP, USD, EUR, and SAR, normalized against real-time central exchange feeds.

**Exact Decimal Precision Rule:** All monetary balances, transaction amounts, FX rates, Zakat Hawl valuations, and runway calculations MUST be strictly represented and computed using exact decimal arithmetic (rust_decimal::Decimal in Rust backend services and PostgreSQL NUMERIC(18,4) storage)—floating-point arithmetic is strictly prohibited across all financial subsystems.

#### Intent-Based Allocation Framework

1. **Essential Needs:** Contractual obligations, residential overhead, essential sustenance, utilities, clinical maintenance, essential transit.

2. **Future-Self & Business Investment:** Infrastructure hosts, development tooling, domain leases, venture reserves, advertising capital.

3. **Self-Growth:** Literature, continuous education, specialized mentorship, fitness equipment.

4. **Charity & Family (Barakah / Giving):** Obligatory Zakat transfers, spontaneous Sadaqah, familial maintenance.

5. **Lifestyle & Wants:** Discretionary hospitality, cultural entertainment, unstructured consumer retail.

6. **Unified Cross-Domain Category Tagging (Linked to Module 5 Taxonomy):** Alongside the 5 financial Intent Buckets (essential_need, business_investment, self_growth, charity_family, lifestyle_want), every transaction carries a primary_category_id from the global life_categories taxonomy (e.g., Religion, Business, Software Engineering, Health & Supplements, Chess, Personal Development). This enables exact **Category Investment vs. Progress ROI** across Finance, Knowledge, Habits, and Goals without duplicating category lists.

### 4.4 Financial Intelligence & Edge Cases

7. **Transfer Deduplication:** Paired algorithmic detection identifies internal liquidity routing (e.g., checking account debit mirroring a Vodafone Cash credit via InstaPay) to eliminate synthetic income or expenditure inflation.

8. **Receivable & Liability Ledger:** Transfers classified as corporate advances or interpersonal loans bypass standard spending calculations, isolating in an asset-liability ledger until balanced.

9. **Impulse Spending Circuit Breakers:** System 1 evaluates discretionary Lifestyle/Want transactions against biological metrics. If a non-essential purchase occurs outside typical operating hours during low Energy Readiness (<50%), the transaction is flagged for retrospective weekly review.

10. **Zakat & Strategic Runway Metrics:** Tracks zakatable net asset values across the lunar year cycle (*Hawl*) and projects commercial runway by computing total liquid reserves against monthly operational overhead.

### 4.5 Tangible & Financial Asset Registry, TCO & Preventive Maintenance

True wealth management tracks both liquid cash and real-world owned assets—along with what those assets actually cost to keep running.

#### 1. Multi-Class Asset Registry (assets Table)

11. Supports all major personal asset categories:

  1. **Vehicles:** Exact Make, Model, Year, Trim, Engine/Gearbox, Current Mileage (km), Condition Grade, License/Insurance Renewal Dates (e.g., Speranza A113 or any owned vehicle).

  2. **Real Estate:** Apartments, residential land plots, and fractional real estate shares (City/District, Area sqm, Ownership %, Purchase Price, Rental/Distribution Yield).

  3. **Hardware & Productive Gear:** Laptops, phones, wearables, camera/studio gear (linked to depreciation & upgrade cycles).

  4. **Investments & Stores of Value:** Gold (grams & karat), equities, bank certificates (CDs), crypto, and digital IP (domain portfolios, SaaS equity).

12. Every asset tracks: purchase_price, purchase_date, liquidity_tier (liquid_cash, semi_liquid, illiquid_physical), asset_behavior (appreciating, income_producing, depreciating), and live **Mark-to-Market Valuation** (market_value_low, market_value_median, market_value_high, last_valued_at, source_urls[]).

#### 2. Asset-Linked Operating Costs (Total Cost of Ownership — TCO)

13. Any transaction in Module 4 (fuel/petrol, oil changes, spare parts, mechanic repairs, car wash, tires, licensing, apartment HOA/maintenance fees, property tax) can be linked directly to an asset_id and asset_expense_type.

14. **Auto-Linkage via Laya System 1:** Recognizes Egyptian fuel stations (Wataniya, ChillOut, Mobil, Total, Emarat Misr), mechanics, and recurring property payments automatically from Apple Pay / SMS capture and links them to the matching owned asset.

15. **TCO & "Money-Pit" Intelligence:**

  1. Calculates monthly/annual Cost of Ownership and cost-per-km (for vehicles).

  2. Tracks **Preventive Maintenance Schedules** (e.g., oil change every 5,000 km or 6 months, license renewal 30 days ahead) and hands upcoming tasks to the **AI Calendar Supervisor (Module 2.4)** to propose the best appointment slot.

  3. **Money-Pit Alert:** Flags when trailing 12-month repair expenses exceed a configurable threshold (e.g., 20% of the vehicle's current market value) and proactively models an upgrade vs. keep comparison.

### 4.6 Live Market Valuation, Asset Acquisition Goals & Anti-Overextension Guardrails

#### 1. Live Mark-to-Market Asset Valuation (Exact Model Lookup)

16. On demand or on a monthly schedule, LifeOS queries live Egyptian and global marketplaces & social networks for the **exact make, model, year, and condition** of your owned assets AND any target asset you want to buy:

  1. **Egyptian Classifieds:** [Dubizzle Egypt](https://www.dubizzle.com.eg/) (formerly OLX), Hatla2ee, ContactCars (vehicles), Aqarmap & Property Finder Egypt (real estate).

  2. **Social Marketplaces:** Facebook Marketplace (geo-filtered by city/radius in Egypt), public Facebook car/real-estate groups, and Instagram dealer/store pages (unlocked via the Social & Classifieds MCP Adapters below).

17. **Egyptian Market Sanitizer (Critical Domain Rule):** Egyptian classifieds frequently list *down payments* (مقدم / قسط), rental prices, or dummy numbers (1 EGP, 123456) in the price field. Before calculating fair market value, Laya System 1 + Rust statistical filters strip installment/rental listings and extreme outliers (10% trimmed median), outputting a trustworthy **Fair Market Band (****Low / Median / High****)** plus clickable sample listings—and automatically updating your Total Net Worth.

18. **Cost-Zero Valuation Caching & Quota Guardrails:** Cache market valuations for **30 days** by default (manual re-valuation rate-limited to 1/week per asset) and execute scheduled refreshes during off-peak windows. This keeps Bright Data Web MCP (5,000 free reqs/mo), Apify MCP ($5/mo free tier), Brave Search API ($5/mo free tier), and self-hosted SearXNG ($0) strictly within **$0/month** at personal scale.

#### 2. Asset Acquisition & Trade-In Upgrade Goals (asset_goals)

19. Users can create structured goals for any future asset (e.g., *"Upgrade to a newer car"*, *"Buy an apartment"*, *"Buy a smart ring"*).

20. **Automatic Trade-In / Swap Calculation:** When upgrading an existing asset (e.g., selling your current car to buy a newer model), the engine pulls live market values for **both** assets and calculates:

  1. Net Cash Gap = Target Asset Live Median Price - Current Owned Asset Live Median Resale Value + Registration/Inspection/Transfer Buffer (default 6%).

21. **Reverse-Engineered Milestone Plan:** Converts the safe target amount into monthly savings targets, projected completion date, and shows how hitting Active Season business/income milestones pulls the acquisition date closer.

#### 3. Anti-Overextension Portfolio Allocation Guardrails (Pure Rust domain/)

To ensure LifeOS **never lets you spend all your money on a depreciating asset like a car**, every asset acquisition goal is gated by deterministic financial safety ceilings (computed in rust_decimal::Decimal):

22. **Emergency Cash Floor:** Post-purchase liquid cash MUST stay at or above N months of essential living expenses (default: **6 months**).

23. **Max Single Depreciating Asset Cap:** A single depreciating asset (such as a vehicle) MUST NOT exceed a configurable share of Total Net Worth (default: **25%–30% max**) and MUST NOT drain protected Business Runway reserves.

24. **Post-Purchase Cashflow Burden Cap:** Estimated new monthly operating costs (petrol + insurance + maintenance + any installments) MUST stay under **15%** of reliable monthly income.

25. **Chief-of-Staff Guardrail Verdict:** If buying now breaches any rule, the app refuses to mark the goal "Ready to Buy" and instead shows the exact **Safe-to-Buy Net Worth & Liquid Cash Target** required so the purchase stays financially healthy.

## MODULE 5: Knowledge, Courses, Active Subscriptions & Value-First Acquisition Brain

### 5.1 Purpose: Maximize What You Have Before Buying Anything New

People repeatedly buy courses, books, and subscriptions they forget about while missing high-value free resources or overpaying for tools. Module 5 acts as an intelligent **Personal Resource & Learning Steward** that knows every book, course, tool, and paid subscription you own, researches what is already unlocked inside your subscriptions, and applies a strict value-first waterfall whenever you need a new skill or resource.

### 5.2 Core Capabilities

#### 0. Unified Cross-Domain Taxonomy & "Category Life Hubs" (life_categories & entity_categories)

1. **2-Tier Shared Taxonomy Across the Entire Ecosystem:**

  1. *Tier 1 — 7 Core Life Pillars (Fixed):* Deen / Religion, Business & Mission, Career & Income, Health & Energy, Finance & Wealth, Family & Relations, Knowledge & Growth (inheriting Doc 01 semantic pillar colors).

  2. *Tier 2 — User & AI-Assisted Custom Categories / Skill Hubs:* Unlimited sub-categories mapped under a parent pillar (e.g., under Deen / Religion: Quran & Tafsir, Aqeedah & Fiqh, Seerah; under Business: Sales & Pricing, SaaS Architecture, Marketing; under Knowledge & Growth: Chess Mastery, Leadership & Persuasion, History; under Health: Thyroid & Endocrine, Strength & Fitness).

2. **One Category Unites Every Module (No Silos):** Books, courses, active subscriptions, notes/highlights, financial transactions, budgets, habits, goals, ClickUp tasks, MCP sensors, and Smart Memory facts can all attach to primary_category_id (plus optional secondary tags via entity_categories).

3. **Category Life Hubs ("Everything About X in One Calm View"):** Opening any category (e.g., **Religion** or **Business** or **Chess**) aggregates 4 clean sections automatically:

  1. *1. Resources & Learning:* Owned books + purchased courses + unlocked courses inside active subscriptions + saved highlights/notes.

  2. *2. Active Execution:* Linked Goals (including Live MCP progress rings), active Micro-Habits, and Focus hours logged this week (Mac/iOS telemetry).

  3. *3. Financial Investment & ROI:* Total EGP/USD spent in that category from Module 4 Finance (books, courses, subscriptions, gear, charity/pharmacy) vs. completion & goal movement.

  4. *4. AI Next Best Step:* System 2 surfaces the #1 highest-leverage next book chapter, course lesson, or action inside that category.

4. **Automatic Categorization (Zero Manual Friction):** Laya System 1 automatically predicts primary_category_id on new books (ISBN/title), courses, subscriptions, and financial charges (e.g., Asfar Bookstore -> Religion or History; Udemy NestJS -> Software Engineering), learning from user confirmations during weekly CPU calibration.

#### 1. Unified Resource & Active Subscription Inventory (Auto-Synced with Finance Module 4)

5. **Owned Assets Registry:** Catalogs physical books, e-books/PDFs, purchased courses (Udemy, Coursera, local academies, etc.), saved YouTube playlists, articles, software/hardware tools, and verified skills.

6. **Multimodal Quick Intake:** ISBN barcode scan, bookshelf spine photo OCR, URL paste, or manual registration—auto-enriched with topic tags, chapter/lesson breakdowns, and estimated completion hours.

7. **Active Subscriptions Intelligence (Cross-Module Link to Module 4 Finance):**

  1. Automatically detects recurring learning, software, and productivity subscriptions from Module 4 transactions (e.g., almentor.net, Coursera Plus, Udemy, Chess.com, Spotify, OpenCode Go, cloud/SaaS plans) OR allows manual registration with renewal date, cost, and billing cycle.

  2. **Subscription Catalog Research Agent:** Whenever a subscription is registered or detected, an asynchronous AI web-research job searches the platform's public catalog and benefits (via the Search Provider Adapter) to index what courses, tracks, and features are **already included at zero extra cost**—storing them in the Knowledge Vector Index so the AI actually knows what you have access to.

#### 2. Goal-Aligned Learning & Resource Queue

8. Dynamically reads the Active Season and current Boss Fight bottleneck from Module 1 (e.g., "Build My Business — bottleneck: pricing & B2B customer acquisition").

9. Ranks owned books, purchased courses, AND courses already unlocked inside active subscriptions by **Goal Relevance Score**, surfacing the top 1–3 highest-leverage lessons right into your Weekly Plan (while preserving an optional Joy/Broadening slot).

#### 3. The 4-Tier Value-First Acquisition Waterfall (AI Course, Tool & Price Research)

Whenever the AI detects a skill/resource gap for your goals (or when you ask *"I need to learn X"* or *"What should I get for Y?"*), System 2 executes a strict 4-tier lookup—never recommending a paid purchase until Tiers 1–3 are evaluated:

10. **Tier 1 — Owned Inventory Check (Hybrid RAG):** Searches your owned books, courses, notes, and PDFs first (*"You already own 'The Lean Startup' Ch. 4 and a saved pricing guide—start there before watching anything new."*).

11. **Tier 2 — Active Subscription Unlock Check (0 EGP Extra Cost):** Searches your indexed active subscriptions (*"Your active almentor.net subscription already includes a 4-hour course on 'Executive Presence & Persuasion'—included in what you already pay."*).

12. **Tier 3 — High-Quality Free Alternative Search (AI Web Research):** Runs live web search across YouTube, MIT OCW, freeCodeCamp, GitHub open curricula, official documentation, and top Arabic/English free courses to find equivalent high-rated free alternatives, explicitly comparing depth and freshness against paid options.

13. **Tier 4 — Best-Price & Best-Value Paid Discovery (Smart Price Hunter):** Only when Tiers 1–3 cannot adequately solve the need (or for necessary physical items, books, wearables, or specialized paid courses), AI searches multiple marketplaces and regional pricing (Egypt/MENA local bookstores, Udemy recurring discount cycles, Coursera Financial Aid, regional PPP pricing, used/digital options, bundle deals) and generates a structured **Acquisition ROI Card**:

  1. *Best Free Alternative* (link + pros/cons)

  2. *Best-Value / Cheapest Quality Paid Option* (exact price in EGP/USD, seller/platform, why it beats pricier options)

  3. *Budget Impact Check* (reads your Module 4 Self-Growth / Business budget remaining this month before you buy).

#### 4. Subscription Underutilization & Renewal Audit (Cross-Module with Finance + Telemetry)

14. Cross-references recurring subscription costs (Module 4) against actual usage (Module 2 macOS/iOS telemetry + Module 5 course progress).

15. Five days before renewal, if a subscription has near-zero usage over the past 30 days, triggers a Tier 1/2 chief-of-staff prompt: *"Your [Platform] subscription renews in 5 days (X EGP). You logged 0 hours this month—queue [Top Goal-Aligned Course] for this week, or cancel to save X EGP/year?"*

#### 5. Read/Watch-to-Action Experiment Converter

Transforms passive reading and course watching into measurable execution. Finishing a book chapter or course module prompts immediate distillation into:

16. [A] A 7-Day Behavioral Experiment

17. [B] A New Gradual Micro-Habit (Module 3 Capacity-Capped)

18. [C] An Actionable Task Exported to Your Private ClickUp Workspace (Integrations SDK)

## EXTERNAL INTEGRATIONS & EXTENSIBLE CONNECTOR SDK

### 1. Unified Connector Architecture

Third-party platform synchronization runs on a decoupled, interface-driven plugin model (ConnectorAdapter) implemented as strongly-typed Rust async traits. Each registered integration isolates OAuth2 token rotation, rate-limiting budgets, idempotent webhook listeners, sync cursor states, and strategic pillar metadata tags, powered by Redis/Valkey apalis background sync workers.

+-------------------------------------------------------------+

|                      ConnectorAdapter                       |

+-------------------------------------------------------------+

| + authenticate(): Result<OAuthSession, AuthError>           |

| + registerWebhook(endpoint: URL): Result<HookId, NetError>  |

| + pullDeltas(cursor: SyncCursor): Result<DeltaSet, NetError>|

| + pushMutations(mutations: MutationList): Result<Ack, Error>|

+-------------------------------------------------------------+

                               |

        +----------------------+----------------------+

        |                                             |

+-------v---------------+                     +-------v---------------+

| ClickUpMultiWorkspace |                     | BiometricsWebhookBLE  |

+-----------------------+                     +-----------------------+

### 2. Multi-Workspace ClickUp Integration (First-Class Support)

Facilitates isolated synchronization across multiple independent ClickUp accounts simultaneously without data leakage:

[ClickUp Instance A: Enterprise Employment]  --> Tagged: career_income

[ClickUp Instance B: Private Venture Engine] --> Tagged: business_mission



1. **Bi-Directional State Synchronization:** Ingests assigned items, deadline boundaries, priority indices, and project lists into unified timeline interfaces. Modifying task completion or logging deep-work intervals in LifeOS dispatches equivalent mutation payloads back to the corresponding ClickUp instance.

2. **Contextual Hierarchy Prioritization:** Differentiates between maintenance obligations (preserving current baseline income) and high-leverage strategic venture tasks, preventing administrative busywork from dominating the daily schedule.

### 3. Integrated Platform Directory

3. **Calendar Systems (**[**Apple Calendar**](https://www.apple.com/macos/continuity/)**,** [**Google Calendar**](https://calendar.google.com/)**):** Two-way synchronization of scheduled focus time blocks, incorporating localized prayer windows and recovery margins to prevent external meeting collisions.

4. **Biometric Hardware:** Native Apple HealthKit event streaming combined with a standardized fallback REST Webhook/CoreBluetooth framework.

5. **Financial Data Streams:** Native iOS Shortcuts App Intents (Apple Pay and SMS/InstaPay capture pipelines), manual batch OFX/CSV ingest engines, and extensible Open Banking interfaces.

6. **Local Agent Model Context Protocol (MCP) Server:** Local authenticated MCP server exposing real-time queries for daily operational priorities, physiological readiness metrics, and scheduling states to authorized external AI environments.

7. **AI Web Search & Price Research Providers (****SearchProvider** **Rust Trait):** Pluggable live web search for Subscription Catalog indexing, Free Course discovery, and Best-Price comparison. Defaults to [**Brave Search API**](https://brave.com/search/api/) (independent index, structural Zero Data Retention, $5/month free credit covering ~1,000 queries) with a zero-cost self-hosted [**SearXNG**](https://docs.searxng.org/) Docker fallback (and optional [**Exa**](https://exa.ai/) semantic search adapter). All search queries are PII-stripped before leaving the server.

8. **Social Networks & Classifieds Market Intelligence (Skills + MCP Adapters for Facebook, Instagram & Dubizzle Egypt):** Standard search engines cannot reliably search inside Facebook Marketplace, Facebook Groups, Instagram, or anti-bot classifieds. LifeOS uses a pluggable Rust MarketValuationProvider trait combining Agent Skills (SKILL.md workflow instructions) with specialized 2026 MCP/API extraction connectors. Valuations are cached for 30 days (manual re-valuation rate-limited to 1/week per asset) with off-peak background batching to guarantee strict $0/month operational spend across all free tiers:

  1. [**Bright Data Web MCP**](https://brightdata.com/ai/mcp-server) **+ Official** [**SKILL.md**](https://brightdata.com/SKILL.md)**:** Free tier includes **5,000 monthly requests**, native public [**Facebook MCP Server**](https://brightdata.com/ai/mcp-server/facebook) (public pages, open groups, posts, comments—zero login required), Instagram extraction, and managed Web Unlocker / Stealth Browser for anti-bot sites.

  2. [**Apify MCP Server**](https://apify.com/) (https://mcp.apify.com/): Free tier includes **$5/month usage** (~2,000–5,000 listings/month) with ready-made structured Actors directly callable via MCP or REST: [apify/facebook-marketplace-scraper](https://apify.com/apify/facebook-marketplace-scraper) / [curious_coder/facebook-marketplace](https://apify.com/curious_coder/facebook-marketplace) (Egypt location/radius vehicle & property search) and [alien_force/dubizzle-listings-scraper](https://apify.com/alien_force/dubizzle-listings-scraper/api) / [gio21/dubizzle-egypt-property-scraper](https://apify.com/gio21/dubizzle-egypt-property-scraper) for live **Dubizzle Egypt (****dubizzle.com.eg****)** car & property pricing.

  3. **Social Research Skills / Unified Social APIs:** Optional connectors for [**ScrapeSocial Facebook Research Skill**](https://skillatlas.sh/skills/scrapesocial-facebook) and [**Social Fetch MCP**](https://www.socialfetch.dev/blog/best-social-media-scraping-apis-2026) (unified JSON across 26 social networks including Facebook, Instagram, TikTok, X, and Reddit) for dealer/community price discovery. All queries strictly access public data with zero user PII.

### 4. Universal MCP Client Hub & Goal-Bound MCP Sensors (Connect Any Custom MCP)

#### 4.1 Purpose: Infinite Goal Extensibility Without Hardcoding Every Domain

Every user builds unique personal projects and goals (for example, a custom **Chess.com MCP server** that tracks games and runs engine analysis toward a 1000 Rapid rating goal, a custom gym/strength MCP, an Anki/Quran memorization MCP, or a startup metrics MCP). Instead of hardcoding one-off integrations for every hobby or side project, **LifeOS operates as a full Universal MCP Host/Client**—allowing the user to connect any custom or third-party Model Context Protocol (MCP) server and bind its tools directly to LifeOS Goals (GoalNode), Habits, and System 2 Coaching.

#### 4.2 Official Rust MCP Client Runtime & Dual-Transport Architecture

Built on the official Rust MCP SDK [**rmcp**](https://github.com/modelcontextprotocol/rust-sdk)[**v3.8+**](https://github.com/modelcontextprotocol/rust-sdk) (Apache 2.0, implementing the [**MCP**](https://blog.modelcontextprotocol.io/posts/2026-07-28-release-candidate/)[**2026-07-28**](https://blog.modelcontextprotocol.io/posts/2026-07-28-release-candidate/)[**Stateless Specification**](https://blog.modelcontextprotocol.io/posts/2026-07-28-release-candidate/) with backward compatibility for 2025-11-25):

9. **Transport 1 — Remote Streamable HTTP MCP Servers (Rust Backend Native):**

  1. Connects directly from the Rust backend (transport-streamable-http-client-reqwest) to any self-hosted (Coolify/VPS) or cloud MCP endpoint using **OAuth 2.1**, Bearer Token, or custom API headers stored encrypted (AES-256) in the credential vault.

  2. Supports server/discover, tools/list, tools/call, resources/read, structured tool outputs, ttlMs/cacheScope response caching, W3C traceparent tracing, and the MCP Long-Running Tasks extension.

  3. **Opt-In subscriptions/listen (SEP-2575):** Supports the stateless MCP 2026-07-28 subscriptions/listen notification stream (toolsListChanged, resourcesListChanged, resourceSubscriptions) strictly on an opt-in per-server allowlist with bounded reconnects (re-fetching tools/list on disconnect since missed notifications are not replayed).

10. **Transport 2 — Local** **stdio** **MCP Bridge (macOS Companion Daemon):**

  1. Many personal MCP servers run locally as CLI processes on the user's MacBook (e.g., a local Stockfish + Chess.com analyzer MCP or local Obsidian/filesystem MCP).

  2. The macOS companion spawns user-approved stdio MCP servers (rmcp TokioChildProcess), caches their tool schemas, and tunnels tool invocations securely over the authenticated WebSocket connection to the Rust backend—so **even the iPhone app** can view goal metrics and trigger live analysis whenever the Mac is online (and view cached snapshots when the Mac is asleep).

#### 4.3 Goal-Bound MCP Sensors (mcp_goal_bindings) — 3 Operational Modes

Once an MCP server is registered in LifeOS, the user can bind it to one or more GoalNodes, LifePillars, or Habits across three modes (illustrated with a Chess.com 1000 Rating MCP as a concrete pattern):

1. **Automated Metric Polling & Habit Verification (Scheduled** **apalis** **Job):**

  1. Maps a **read-only** MCP tool (e.g., get_chess_stats) + a deterministic JSONPath / structured-field extractor (e.g., $.rapid.rating) directly to GoalNode.metric_current (e.g., 485 / 1000).

  2. Optionally maps a boolean/count predicate (e.g., games_reviewed_today >= 1) to auto-verify a linked Module 3 Habit without manual check-in.

  3. Polls on a user-defined cadence (hourly, every 6h, daily, or manual refresh) and stores time-series points in mcp_metric_snapshots so LifeOS tracks true trajectory, sticking rate, and stalls automatically.

2. **Deep Analytical Coaching Tools (System 2 On-Demand & Weekly Review):**

  1. Exposes analytical read-only MCP tools (e.g., analyze_recent_games, get_blunder_patterns, get_opening_accuracy) to System 2 (OpenCode Go) during Goal Coaching chats and Weekly Life Reviews.

  2. Enables cross-module synthesis: e.g., *"Your Chess MCP shows Rapid rating reached 485 (+45 this week), but 60% of losses came from late-night games when Energy Readiness was under 55%—proposed shifting chess study to a 20m post-Asr slot."*

  3. Distilled analytical takeaways are persisted into the Bi-Temporal Smart Memory (memory_facts) so LifeOS remembers your long-term progress and recurring weaknesses across months.

3. **Action / Write Tools (Strict Approval-Gated Execution):**

  1. Any MCP tool marked readOnlyHint: false or destructiveHint: true (or lacking a read-only annotation) is **never executed silently**. System 2 must emit a Level 1 Propose-and-Ask Approval Card showing exact tool name and arguments before execution.

#### 4.4 Security, Anti-Bloat & Reliability Guardrails

11. **Dynamic Goal-Scoped Tool Injection (Zero Prompt Bloat):** If a user connects 10+ MCP servers exposing 150+ tools, dumping all schemas into System 2 wastes tokens and degrades accuracy. LifeOS indexes tool descriptions in mcp_tools_cache (with pgvector embeddings) and injects **only** tools bound to the active Goal/Pillar plus top-K semantically relevant tools for the current prompt.

12. **SSRF & Data-Leak Protection:** Remote Streamable HTTP clients block cross-host auth header forwarding and restrict loopback/private-IP redirects unless explicitly marked as a trusted local LAN/VPN endpoint. LifeOS never passes sensitive Health, Finance, or Spiritual data to third-party MCP tools unless explicitly authorized in the tool's parameter mapping.

13. **Fault Isolation:** Per-server circuit breakers, 15-second default tool timeouts (up to 60s for MCP Tasks extension), and graceful fallback to the last cached mcp_metric_snapshots entry if a personal MCP server is offline.

#### 4.5 Architectural Boundary: MCP vs. Continuous Sensory Streams

14. **Use MCP (Plane A):** For structured tools, domain queries, goal sensors (e.g., Chess.com rating & game analysis), actions/actuators (ClickUp, Home Assistant, Obsidian), and lightweight resource-update notifications (e.g., a room-mic companion notifying transcript://session-42 is ready).

15. **Use the Ambient Sensory Ingestion Bus (Plane B — Section 5):** For continuous raw audio/video streams (living room mics, live calls, smart glasses POV frames). Never push raw 24/7 PCM audio or video frames over JSON-RPC MCP tool calls.

### 5. Ambient Sensory Ingestion Bus ("Second Brain" Microphones, Calls & Smart Glasses SDK)

#### 5.1 Purpose: Hardware-Agnostic Real-World Memory & Situational Intelligence

LifeOS is architected from Day 1 to evolve beyond screens into a **multimodal Second Brain** capable of ingesting real-world audio, meetings, phone/video calls, and future egocentric smart-glasses streams—turning spoken ideas, meetings, and daily interactions into searchable memory, tracked commitments, and empathetic people context without requiring manual note-taking.

#### 5.2 Supported Sensory Input Modalities (Pluggable Hardware Nodes)

16. **Ambient Room & Desk Microphones:** Always-available living room / office mic nodes (Raspberry Pi, ESP32-S3 audio nodes, Mac desktop mic, or wearable AI pendants) acting as a passive spoken Second Brain for spontaneous ideas, family conversations, and in-person meetings.

17. **Meeting & Call Audio Capture:** Native macOS ScreenCaptureKit system-audio + microphone capture for Zoom, Google Meet, Microsoft Teams, and WhatsApp/VoIP calls, plus iOS voice memos / call-recording intake.

18. **Smart Glasses & Egocentric Companions (Future-Ready):** Ready for camera+mic+HUD smart glasses (e.g., Meta Ray-Ban Display, Android XR glasses, waveguide HUD glasses) supporting bidirectional voice/whisper output, on-demand POV visual context (reading whiteboards, business cards, environments), and real-time colleague/meeting recall.

#### 5.3 Dual-Plane Real-Time Transport Architecture

19. **Real-Time Bidirectional Plane — Self-Hosted** [**LiveKit**](https://livekit.io/) **(WebRTC):** Industry-standard 2026 transport for egocentric smart glasses and live meeting co-pilots—multiplexing low-latency Opus audio, deduplicated POV keyframes, and JSON control/HUD whisper data channels over a single resilient WebRTC connection (validated in recent WWW '26 smart-glasses agent research).

20. **Low-Power & Offline-Buffered Plane — Authenticated WebSocket / Chunked Opus REST (****POST /v1/sensory/ingest****):** Designed for constrained edge devices (ESP32-S3 room mics, Raspberry Pi nodes, or offline-buffered wearable pendants) that stream VAD-segmented Opus audio clips or pre-transcribed JSON utterances with idempotent sequence IDs.

#### 5.4 The 5-Stage Edge-to-Memory Processing Pipeline

21. **Stage 1 — Edge Gatekeeping (Zero Silence, Zero Redundant Frames):**

  1. **Voice Activity Detection (Silero VAD via** [**sherpa-onnx**](https://k2-fsa.github.io/sherpa/onnx/)**):** Runs locally on the edge node / Mac / iPhone. Silence, TV background noise, and music are dropped locally—zero bytes leave the room.

  2. **Visual Keyframe Deduplication (Smart Glasses):** Uses perceptual hashing + scene-change detection on the companion device so only meaningful keyframes (new person/whiteboard/document or user tap/voice trigger) are processed—never continuous 30fps video streaming.

22. **Stage 2 — Local Bilingual STT & Speaker Diarization (Arabic Egyptian + English Code-Switching):**

  1. **Primary Engine:** Local whisper-large-v3-turbo (whisper.cpp / MLX on Apple Silicon or VPS) for high-accuracy Egyptian Arabic + English mixed meetings and technical vocabulary.

  2. **Ultra-Light Edge Engine:** sherpa-onnx (supports CPU-only ONNX quantized Arabic/English streaming models like moonshine-base-ar/en plus speaker diarization embeddings across macOS, iOS, Android, and Raspberry Pi).

  3. **Speaker Diarization:** Segments utterances (Speaker_01, Speaker_02) and matches voiceprints locally against opt-in enrolled contacts in Module 6's People & Relational Graph.

23. **Stage 3 — Laya System 1 Multimodal Gatekeeper (~33–140ms Local Filter):**

  1. Evaluates every finalized utterance/segment before waking System 2: classifies into meeting_decision | commitment_by_me | commitment_to_me | idea_second_brain | people_insight | family_moment | casual_smalltalk | noise_ignore and computes worth_remembering (noul) + live_whisper_urgency (score 0..3).

  2. **Aggressive Noise Rejection:** Casual small talk and filler are discarded immediately from RAM—never polluting Bi-Temporal Smart Memory or spending OpenCode Go tokens.

24. **Stage 4 — System 2 Meeting, Promise & People Distillation (Async):**

  1. Extracts structured **Meeting Summaries**, **Key Decisions**, **Commitments Made BY Me** (*"I told Khaled I'll send the API spec Tuesday"* -> emits Level 1 Proposal Card for ClickUp + AI Calendar Supervisor), **Commitments Made TO Me** (*"Dina will share Q3 roadmap Friday"* -> adds to Waiting-For tracker), and **People Context Updates** (Module 6 Relational Graph).

  2. Commits distilled facts into **Bi-Temporal Smart Memory** (memory_facts, memory_episodes) tagged with source_modality, device_id, and participants[].

25. **Stage 5 — Privacy, Consent & Physical Sanctuary Guardrails (Non-Negotiable):**

  1. **Zero-Raw-Audio Retention by Default:** Raw audio buffers live in encrypted ephemeral RAM/tmp storage and auto-purge immediately after transcription + Laya filtering (configurable 0 min to 24h), retaining only structured text facts unless explicitly starred by the user.

  2. **Hardware Kill-Switch & Voice Privacy Commands:** Every room mic/glasses node supports instant physical mute (with mandatory hardware recording LED indicator) plus instant voice/app commands: *"LifeOS, pause listening"* and *"LifeOS, forget the last 5 minutes"* (hard-purges buffer + recent uncommitted episodes).

  3. **Automatic Sanctuary Mute Zones:** Ambient microphones and glasses capture automatically pause during the 5 daily Prayer Windows, Sleep Hours, and user-defined Private Rooms/Times.

  4. **Local-Only Opt-In Biometrics & Ethical People Recall:** For Smart Glasses and Meetings, colleague identification defaults to **Calendar Attendees + Voice Diarization + Manual Tagging**. Any optional local voiceprint or visual face-embedding matching runs 100% locally encrypted (never uploaded to third-party cloud APIs), requires explicit opt-in compliance with local consent laws, and serves strictly as an empathetic **Executive Recall & Promise Assistant**—never manipulative scoring or covert surveillance.
