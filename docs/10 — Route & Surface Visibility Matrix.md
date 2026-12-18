# 10 — Route & Surface Visibility Matrix

Binding companion to **Doc 09 v3.11 §4 (Route/surface visibility gate)** and
`PLAN.md` §9.3. Every route declared by `AppRouter` and every off-router
surface (sheet, dialog, palette, popover, banner) is catalogued in
`client/apps/lifeos_app/lib/core/router/route_catalog.dart`.

The automated harness
`client/apps/lifeos_app/test/route_visibility_test.dart` fails when:

- a `GoRoute` exists that is not in `routeCatalog` (orphan route);
- a `routeCatalog` entry no longer exists in `AppRouter` (stale entry);
- a catalog entry has no entry point, states, owner, or its `sourceFile` /
  `symbol` no longer exists;
- an off-router surface is duplicated, has an unknown kind, lacks an entry, or
  its source symbol is missing;
- this matrix stops listing any catalogued route path or surface id.

New routes/screens/sheets must update the router, `route_catalog.dart`, this
matrix, and ship entry, platform-gating, back/accessibility/state coverage and
tests in the same PR. No orphan route, unreachable sheet, dead control or fake
affordance may ship.

## 1. Route matrix (`GoRoute`)

Access: `public` (before sign-in) · `firstRun` (fresh install) · `signedIn`
(auth + onboarding gate). Gates: `none` · `macOnly` · `mobileOnly` ·
`desktopEntry` (route resolves everywhere, the UI entry is desktop-only).
Back: `rootTab` · `backAffordance` (`ModuleRouteFrame`/app bar 48dp) ·
`redirectLanding`.

| Path | Surface | Access | Gate | Entry points | Back | States | Owner |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `/` | Signed-in shell root (Today) | signedIn | none | Signed-in landing redirect; `ModuleRouteFrame` back fallback | rootTab | loading, empty, populated, offline, error | T-P7-04 |
| `/today` | Today tab | signedIn | none | Phone bottom nav · Sidebar Daily > Today · Deep link · ⌘1 / Ctrl+1 | rootTab | loading, empty, populated, offline, error | T-P7-04 |
| `/horizon` | Horizon tab | signedIn | none | Phone bottom nav · Sidebar Daily > Horizon · Deep link · ⌘2 / Ctrl+2 | rootTab | loading, empty, populated, offline, error | T-P7-04 |
| `/pulse` | Pulse tab (Life Modules hub) | signedIn | none | Phone bottom nav · Sidebar Daily > Pulse · Deep link · ⌘3 / Ctrl+3 | rootTab | populated, empty, offline | T-P7-04 |
| `/future-self` | Future Self tab | signedIn | none | Phone bottom nav · Sidebar Daily > Future Self · Deep link · ⌘4 / Ctrl+4 | rootTab | loading, empty, populated, offline, error | T-P7-04 |
| `/war-room` | Strategy War Room | signedIn | desktopEntry | Pulse hub desktop War Room entry · Sidebar Strategy > War Room · Deep link | backAffordance | loading, empty, populated, offline, error | TASK-405 |
| `/finance` | Finance deep view | signedIn | none | Pulse hub Finance card · Sidebar Life > Finance · Deep link | backAffordance | loading, empty, populated, offline, error | TASK-506 |
| `/finance/shortcuts-wizard` | Finance SMS shortcuts wizard | signedIn | none | Finance deep view shortcuts setup action · Deep link | backAffordance | default, loading, error | TASK-506 |
| `/health-habits` | Health & Habits deep view | signedIn | none | Pulse hub Health & Habits card · Sidebar Life > Health & Habits · Deep link | backAffordance | loading, empty, populated, offline, error | TASK-506 |
| `/spiritual-relations` | Deen & Relations deep view | signedIn | none | Pulse hub Deen & Relations card · Sidebar Life > Deen & Relations · Deep link | backAffordance | loading, empty, populated, offline, error | TASK-506 |
| `/knowledge` | Knowledge Library deep view | signedIn | none | Pulse hub Knowledge Library card · Sidebar Life > Knowledge · Deep link | backAffordance | loading, empty, populated, offline, error | TASK-506 |
| `/settings` | Settings | signedIn | none | Today header settings action · Sidebar System > Settings · ⌘, / Ctrl+, · Deep link | backAffordance | loading, populated, offline, error | TASK-009 |
| `/settings/memory` | Memory inspector | signedIn | none | Settings > Memory row · Sidebar System > Memory · Deep link | backAffordance | loading, empty, populated, offline, error | TASK-401 |
| `/focus-shield/bypass` | Laser Mode bypass channels | signedIn | none | Focus Shield native bypass request · Deep link | backAffordance | default, thermal delay, friction, channel sheet | TASK-105 |
| `/intro` | First-run introduction | firstRun | none | Fresh install redirect while `firstRunComplete` is false | redirectLanding | loading, populated, error | TASK-009 |
| `/login` | Mobile sign-in | public | mobileOnly | Signed-out mobile landing redirect (macOS redirects to `/sign-in/mac`) | redirectLanding | default, loading, offline, error | TASK-009 |
| `/reset` | Password reset | public | mobileOnly | Login screen "Forgot password" action | backAffordance | default, loading, offline, error | TASK-009 |
| `/sign-in/mac` | Mac QR pairing sign-in | public | macOnly | Signed-out macOS landing redirect (pairing-as-sign-in) | redirectLanding | loading, code, expired, error | TASK-010 |
| `/pair` | Mobile pair-a-Mac scanner | signedIn | mobileOnly | Mobile onboarding pairing step · Settings "Pair a Mac" action | backAffordance | default, permission denied, error | TASK-010 |
| `/onboarding` | Excavation onboarding wizard | signedIn | none | Signed-in redirect while onboarding status is incomplete | redirectLanding | loading, populated, offline, error | TASK-101 |

## 2. Off-router surface matrix

Sheets, dialogs, palettes, popovers and banners never have a route; each must
have a visible entry point or an explicit platform gate.

| Id | Kind | Surface symbol | Entry point | Gate | Owner |
| --- | --- | --- | --- | --- | --- |
| `shell_command_palette` | palette | `ShellCommandPalette` | Desktop ⌘K / Ctrl+K · sidebar palette button | desktopOnly | T-P7-04 |
| `quick_capture_sheet` | sheet | `QuickCaptureSheet` | Quick capture FAB on every tab · desktop ⌘⇧Space / Ctrl+Shift+Space | none | TASK-103B |
| `supervisor_triage_sheet` | sheet | `SupervisorTriageSheet` | Today pending-triage banner · supervisor proposal card | none | TASK-502 |
| `morning_ritual_sheet` | sheet | `MorningRitualSheet` | Today hero Plan today / Morning ritual action | none | TASK-104 |
| `evening_ritual_sheet` | sheet | `EveningRitualSheet` | Today evening close action · Quick capture memory action | none | TASK-104 |
| `prayer_city_picker` | sheet | `showPrayerCityPicker` | Temporal horizon card city row | none | TASK-102 |
| `calendar_connect_sheet` | sheet | `CalendarConnectSheet` | Horizon calendar connect action | none | TASK-205B |
| `horizon_auto_block_panel` | sheet | `HorizonAutoBlockPanel` | Horizon calendar management sheet Auto-Block Rules row | none | T-API-05 / T-W6-01 |
| `finance_triage_sheet` | sheet | `FinanceTriageSheet` | Finance deep view triage action | none | TASK-506 |
| `finance_manual_entry_sheet` | sheet | `ManualEntrySheet` | Finance deep view manual expense action | none | TASK-506 |
| `health_add_habit_sheet` | sheet | `AddHabitSheet` | Health & Habits deep view add habit action | none | TASK-506 |
| `health_add_lab_result_sheet` | sheet | `AddLabResultSheet` | Health & Habits deep view add lab result action | none | TASK-506 |
| `spiritual_relations_add_relative_sheet` | sheet | `AddRelativeSheet` | Deen & Relations deep view add relative action | none | TASK-506 |
| `spiritual_relations_prayer_log_sheet` | sheet | `PrayerLogSheet` | Deen & Relations deep view prayer log action | none | TASK-506 |
| `knowledge_quick_intake_sheet` | sheet | `QuickIntakeSheet` | Knowledge Library deep view quick intake action | none | TASK-506 |
| `knowledge_register_subscription_sheet` | sheet | `showRegisterSubscriptionSheet` | Knowledge Library deep view register subscription action | none | TASK-506 |
| `knowledge_cancel_guidance_sheet` | sheet | `showCancelGuidanceSheet` | Knowledge Library renewal audit card action | none | TASK-506 |
| `war_room_command_palette` | palette | `WarRoomCommandPalette` | Strategy War Room ⌘K shortcut · header action | none | TASK-405 |
| `bypass_channel_sheet` | sheet | `BypassChannelSheet` | Laser Mode bypass flow screen | none | TASK-105 |
| `emergency_reason_sheet` | sheet | `EmergencyReasonSheet` | Laser Mode bypass flow emergency channel | none | TASK-105 |
| `pairing_confirm_sheet` | sheet | `PairingConfirmSheet` | Mobile scanner pairing confirmation | mobileOnly | TASK-010 |

## 3. Platform gates & shell adaptation

- **Window classes (T-P7-04):** compact (< 600) phone bottom navigation; medium
  (600–1023) tablet `NavigationRail`; expanded (1024–1439) desktop rail; large
  (≥ 1440) grouped collapsible sidebar (Daily / Life / Strategy / System).
  `LifeOsWindowClassScope` is installed at the app root.
- **Keyboard shortcuts (desktop only):** ⌘K / Ctrl+K command palette,
  ⌘⇧Space / Ctrl+Shift+Space quick capture, ⌘, / Ctrl+, Settings, ⌘1–4 /
  Ctrl+1–4 tabs, Esc/Enter handled inside the palette. macOS menu bar items
  route through the same `lifeos/shell_menu` channel; Windows shortcuts use
  Ctrl.
- **Deep links:** `/today`, `/horizon`, `/pulse`, `/future-self` render the
  shell on the matching tab; module routes open inside `ModuleRouteFrame` with
  a 48dp back affordance.
- **Min window:** 1024 × 700 enforced on macOS (`MainFlutterWindow`) and
  Windows (`WM_GETMINMAXINFO`).
- **Second engines:** menubar popover and drift banner boot through
  `SecondEngineApp`, using persisted theme and locale rather than opaque
  defaults.

## 4. Wave verification log

| Wave / task | Scope verified | Evidence |
| --- | --- | --- |
| T-P7-04 / T-P7-05 (this foundation) | Full route + off-router catalog, shell window classes, sidebar, palette, shortcuts, min window, second-engine bootstrap | `test/route_visibility_test.dart`, shell/sidebar/palette/shortcut tests, golden + device evidence in the PR body |
| T-API-05 / T-W6-01 (Auto-Block split from TASK-502) | Horizon Auto-Block Rules panel entry from the calendar management sheet, `GET/PUT /api/v1/calendar/auto-rules` rules, `[LifeOS]` auto-block semantics, loading/error/unavailable/success faces | `test/route_visibility_test.dart`, `test/horizon_auto_rules_test.dart`, `test/golden_horizon_test.dart` (6 variants × 4 panels), `integration_test/task205b_horizon_device_test.dart`, backend `calendar_supervisor` + `lifeos_application` tests |
| Later waves | Re-run the visibility harness in every wave PR that adds/changes a route or surface; record the task id and test result here | — |

Manual re-verification per wave: confirm each new/changed entry opens from its
listed entry point on its platforms, its states render, back/accessibility
work, and no dead or fake affordance ships.
