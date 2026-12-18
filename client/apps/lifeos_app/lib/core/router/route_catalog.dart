/// Route & surface visibility catalog (T-P7-05).
///
/// Single source of truth for every `GoRoute` and every off-router surface
/// (sheet, dialog, palette, popover, banner): where it is entered from, which
/// platform gate applies, its back semantics and its owner wave. The
/// automated visibility harness (`test/route_visibility_test.dart`) compares
/// this catalog against the live router so an orphan route or a stale catalog
/// entry fails CI.
library;

/// Canonical shell and module route paths.
abstract final class ShellRoutes {
  /// Signed-in shell root alias (legacy location kept for deep links).
  static const String home = '/';

  /// Today tab.
  static const String today = '/today';

  /// Horizon tab.
  static const String horizon = '/horizon';

  /// Pulse (Life Modules hub) tab.
  static const String pulse = '/pulse';

  /// Future Self tab.
  static const String futureSelf = '/future-self';

  /// Tab routes in bottom-bar order.
  static const List<String> tabPaths = [today, horizon, pulse, futureSelf];

  /// Strategy War Room deep view.
  static const String warRoom = '/war-room';

  /// Finance module deep view.
  static const String finance = '/finance';

  /// Finance SMS shortcuts wizard.
  static const String financeShortcutsWizard = '/finance/shortcuts-wizard';

  /// Health & Habits module deep view.
  static const String healthHabits = '/health-habits';

  /// Deen & Relations module deep view.
  static const String deenRelations = '/spiritual-relations';

  /// Knowledge Library module deep view.
  static const String knowledge = '/knowledge';

  /// Settings screen.
  static const String settings = '/settings';

  /// Memory inspector screen.
  static const String memory = '/settings/memory';

  /// Laser Mode bypass channel flow (native shield entry).
  static const String bypass = '/focus-shield/bypass';

  /// First-run introduction.
  static const String intro = '/intro';

  /// Mobile email/password sign-in.
  static const String login = '/login';

  /// Password reset (public).
  static const String reset = '/reset';

  /// Mac QR pairing-as-sign-in.
  static const String macSignIn = '/sign-in/mac';

  /// Mobile camera pairing scanner.
  static const String pair = '/pair';

  /// Signed-in excavation wizard.
  static const String onboarding = '/onboarding';
}

/// Who may see a route.
enum RouteAccess {
  /// Reachable before signing in.
  public,

  /// First launch before the introduction completes.
  firstRun,

  /// Requires a signed-in, onboarded account.
  signedIn,
}

/// Platform gate applied to a route or surface entry.
enum RoutePlatformGate {
  /// Reachable on every platform.
  none,

  /// Reachable on the macOS companion only (redirects elsewhere).
  macOnly,

  /// Reachable on iOS/Android only (redirects on desktop).
  mobileOnly,

  /// Route resolves everywhere, but its UI entry is desktop-only.
  desktopEntry,

  /// Surface exists only on the desktop shell (keyboard/sidebar driven).
  desktopOnly,
}

/// How the back affordance behaves from a route.
enum BackSemantics {
  /// The route owns a 48dp back affordance (`ModuleRouteFrame` or app bar).
  backAffordance,

  /// Root destination — system back leaves the app / shell.
  rootTab,

  /// Signed-in landing that replaces auth routes via redirect.
  redirectLanding,
}

/// One catalogued route.
class RouteCatalogEntry {
  /// Creates a route catalog entry.
  const RouteCatalogEntry({
    required this.path,
    required this.surface,
    required this.sourceFile,
    required this.symbol,
    required this.access,
    required this.entries,
    required this.states,
    required this.owner,
    this.platformGate = RoutePlatformGate.none,
    this.back = BackSemantics.backAffordance,
  });

  /// Declared `GoRoute.path`.
  final String path;

  /// Human-readable surface name.
  final String surface;

  /// Implementation file relative to `lib/`.
  final String sourceFile;

  /// Widget symbol defined in [sourceFile].
  final String symbol;

  /// Who may reach the route.
  final RouteAccess access;

  /// User-visible entry points that reach this route (or the explicit
  /// platform-gated reason when no UI entry exists on a platform).
  final List<String> entries;

  /// Platform gate for the entry (never an unmarked dead route).
  final RoutePlatformGate platformGate;

  /// Back affordance behaviour.
  final BackSemantics back;

  /// States implemented by the surface (Doc 01 §8-3 five states).
  final String states;

  /// Owning task/wave.
  final String owner;
}

/// One catalogued off-router surface (sheet, dialog, palette, popover, banner).
class OffRouterSurface {
  /// Creates an off-router surface entry.
  const OffRouterSurface({
    required this.id,
    required this.kind,
    required this.sourceFile,
    required this.symbol,
    required this.entry,
    required this.owner,
    this.platformGate = RoutePlatformGate.none,
  });

  /// Stable surface id.
  final String id;

  /// Surface chrome kind (`sheet`, `dialog`, `palette`, `popover`, `banner`).
  final String kind;

  /// Implementation file relative to `lib/`.
  final String sourceFile;

  /// Widget or show-function symbol defined in [sourceFile].
  final String symbol;

  /// User-visible entry point that opens the surface.
  final String entry;

  /// Owning task/wave.
  final String owner;

  /// Platform gate for the entry.
  final RoutePlatformGate platformGate;
}

/// Every `GoRoute` declared by `AppRouter` (T-P7-05).
const List<RouteCatalogEntry> routeCatalog = [
  RouteCatalogEntry(
    path: ShellRoutes.home,
    surface: 'Signed-in shell root (Today)',
    sourceFile: 'features/today/presentation/today_nav_shell.dart',
    symbol: 'TodayNavShell',
    access: RouteAccess.signedIn,
    entries: [
      'Signed-in landing redirect (auth gate)',
      'ModuleRouteFrame back fallback when no history exists',
    ],
    back: BackSemantics.rootTab,
    states: 'loading, empty, populated, offline, error',
    owner: 'T-P7-04',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.today,
    surface: 'Today tab',
    sourceFile: 'features/today/presentation/today_nav_shell.dart',
    symbol: 'TodayNavShell',
    access: RouteAccess.signedIn,
    entries: [
      'Phone bottom navigation: Today',
      'Desktop sidebar Daily > Today',
      'Deep link /today and ⌘1 / Ctrl+1',
    ],
    back: BackSemantics.rootTab,
    states: 'loading, empty, populated, offline, error',
    owner: 'T-P7-04',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.horizon,
    surface: 'Horizon tab',
    sourceFile: 'features/today/presentation/today_nav_shell.dart',
    symbol: 'TodayNavShell',
    access: RouteAccess.signedIn,
    entries: [
      'Phone bottom navigation: Horizon',
      'Desktop sidebar Daily > Horizon',
      'Deep link /horizon and ⌘2 / Ctrl+2',
    ],
    back: BackSemantics.rootTab,
    states: 'loading, empty, populated, offline, error',
    owner: 'T-P7-04',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.pulse,
    surface: 'Pulse tab (Life Modules hub)',
    sourceFile: 'features/today/presentation/today_nav_shell.dart',
    symbol: 'TodayNavShell',
    access: RouteAccess.signedIn,
    entries: [
      'Phone bottom navigation: Pulse',
      'Desktop sidebar Daily > Pulse',
      'Deep link /pulse and ⌘3 / Ctrl+3',
    ],
    back: BackSemantics.rootTab,
    states: 'populated, empty, offline',
    owner: 'T-P7-04',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.futureSelf,
    surface: 'Future Self tab',
    sourceFile: 'features/today/presentation/today_nav_shell.dart',
    symbol: 'TodayNavShell',
    access: RouteAccess.signedIn,
    entries: [
      'Phone bottom navigation: Future Self',
      'Desktop sidebar Daily > Future Self',
      'Deep link /future-self and ⌘4 / Ctrl+4',
    ],
    back: BackSemantics.rootTab,
    states: 'loading, empty, populated, offline, error',
    owner: 'T-P7-04',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.warRoom,
    surface: 'Strategy War Room',
    sourceFile: 'features/war_room/presentation/war_room_screen.dart',
    symbol: 'WarRoomScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Pulse hub desktop War Room entry',
      'Desktop sidebar Strategy > War Room',
      'Deep link /war-room',
    ],
    platformGate: RoutePlatformGate.desktopEntry,
    states: 'loading, empty, populated, offline, error',
    owner: 'TASK-405',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.finance,
    surface: 'Finance deep view',
    sourceFile: 'features/finance/presentation/finance_deep_view_screen.dart',
    symbol: 'FinanceDeepViewScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Pulse hub Finance card',
      'Desktop sidebar Life > Finance',
      'Deep link /finance',
    ],
    states: 'loading, empty, populated, offline, error',
    owner: 'TASK-506',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.financeShortcutsWizard,
    surface: 'Finance SMS shortcuts wizard',
    sourceFile:
        'features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart',
    symbol: 'ShortcutsWizardScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Finance deep view shortcuts setup action',
      'Deep link /finance/shortcuts-wizard',
    ],
    states: 'default, loading, error',
    owner: 'TASK-506',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.healthHabits,
    surface: 'Health & Habits deep view',
    sourceFile:
        'features/health_habits/presentation/health_deep_view_screen.dart',
    symbol: 'HealthDeepViewScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Pulse hub Health & Habits card',
      'Desktop sidebar Life > Health & Habits',
      'Deep link /health-habits',
    ],
    states: 'loading, empty, populated, offline, error',
    owner: 'TASK-506',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.deenRelations,
    surface: 'Deen & Relations deep view',
    sourceFile:
        'features/spiritual_relations/presentation/deen_relations_screen.dart',
    symbol: 'DeenRelationsScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Pulse hub Deen & Relations card',
      'Desktop sidebar Life > Deen & Relations',
      'Deep link /spiritual-relations',
    ],
    states: 'loading, empty, populated, offline, error',
    owner: 'TASK-506',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.knowledge,
    surface: 'Knowledge Library deep view',
    sourceFile:
        'features/knowledge/presentation/knowledge_deep_view_screen.dart',
    symbol: 'KnowledgeDeepViewScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Pulse hub Knowledge Library card',
      'Desktop sidebar Life > Knowledge',
      'Deep link /knowledge',
    ],
    states: 'loading, empty, populated, offline, error',
    owner: 'TASK-506',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.settings,
    surface: 'Settings',
    sourceFile: 'features/settings/presentation/settings_screen.dart',
    symbol: 'SettingsScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Today header settings action',
      'Desktop sidebar System > Settings',
      'Keyboard ⌘, / Ctrl+,',
      'Deep link /settings',
    ],
    states: 'loading, populated, offline, error',
    owner: 'TASK-009',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.memory,
    surface: 'Memory inspector',
    sourceFile: 'features/settings/memory_inspector/presentation/memory_inspector_screen.dart',
    symbol: 'MemoryInspectorScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Settings > Memory row',
      'Desktop sidebar System > Memory',
      'Deep link /settings/memory',
    ],
    states: 'loading, empty, populated, offline, error',
    owner: 'TASK-401',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.bypass,
    surface: 'Laser Mode bypass channels',
    sourceFile: 'features/focus_shield/presentation/bypass_flow_screen.dart',
    symbol: 'BypassFlowScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Focus Shield native bypass request (bootstrap redirect)',
      'Deep link /focus-shield/bypass',
    ],
    states: 'default, thermal delay, friction, channel sheet',
    owner: 'TASK-105',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.intro,
    surface: 'First-run introduction',
    sourceFile: 'features/auth/presentation/first_run_screen.dart',
    symbol: 'FirstRunScreen',
    access: RouteAccess.firstRun,
    entries: ['Fresh install redirect while firstRunComplete is false'],
    back: BackSemantics.redirectLanding,
    states: 'loading, populated, error',
    owner: 'TASK-009',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.login,
    surface: 'Mobile sign-in',
    sourceFile: 'features/auth/presentation/login_screen.dart',
    symbol: 'LoginScreen',
    access: RouteAccess.public,
    entries: ['Signed-out mobile landing redirect'],
    platformGate: RoutePlatformGate.mobileOnly,
    back: BackSemantics.redirectLanding,
    states: 'default, loading, offline, error',
    owner: 'TASK-009',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.reset,
    surface: 'Password reset',
    sourceFile: 'features/auth/presentation/reset_password_screen.dart',
    symbol: 'ResetPasswordScreen',
    access: RouteAccess.public,
    entries: ['Login screen "Forgot password" action'],
    platformGate: RoutePlatformGate.mobileOnly,
    states: 'default, loading, offline, error',
    owner: 'TASK-009',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.macSignIn,
    surface: 'Mac QR pairing sign-in',
    sourceFile: 'features/auth/presentation/mac_pairing_signin_screen.dart',
    symbol: 'MacPairingSignInScreen',
    access: RouteAccess.public,
    entries: ['Signed-out macOS landing redirect (pairing-as-sign-in)'],
    platformGate: RoutePlatformGate.macOnly,
    back: BackSemantics.redirectLanding,
    states: 'loading, code, expired, error',
    owner: 'TASK-010',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.pair,
    surface: 'Mobile pair-a-Mac scanner',
    sourceFile: 'features/auth/presentation/scanner_screen.dart',
    symbol: 'ScannerScreen',
    access: RouteAccess.signedIn,
    entries: [
      'Mobile onboarding pairing step and Settings "Pair a Mac" action',
    ],
    platformGate: RoutePlatformGate.mobileOnly,
    states: 'default, permission denied, error',
    owner: 'TASK-010',
  ),
  RouteCatalogEntry(
    path: ShellRoutes.onboarding,
    surface: 'Excavation onboarding wizard',
    sourceFile: 'features/onboarding/presentation/onboarding_screen.dart',
    symbol: 'OnboardingScreen',
    access: RouteAccess.signedIn,
    entries: ['Signed-in redirect while onboarding status is incomplete'],
    back: BackSemantics.redirectLanding,
    states: 'loading, populated, offline, error',
    owner: 'TASK-101',
  ),
];

/// Every off-router surface (sheet, dialog, palette, popover, banner).
const List<OffRouterSurface> offRouterSurfaces = [
  OffRouterSurface(
    id: 'shell_command_palette',
    kind: 'palette',
    sourceFile: 'core/shell/command_palette.dart',
    symbol: 'ShellCommandPalette',
    entry: 'Desktop ⌘K / Ctrl+K, sidebar palette button',
    owner: 'T-P7-04',
    platformGate: RoutePlatformGate.desktopOnly,
  ),
  OffRouterSurface(
    id: 'quick_capture_sheet',
    kind: 'sheet',
    sourceFile: 'features/today/presentation/widgets/quick_capture_fab.dart',
    symbol: 'QuickCaptureSheet',
    entry: 'Quick capture FAB on every tab; desktop ⌘⇧Space / Ctrl+Shift+Space',
    owner: 'TASK-103B',
  ),
  OffRouterSurface(
    id: 'supervisor_triage_sheet',
    kind: 'sheet',
    sourceFile:
        'features/today/presentation/widgets/supervisor_triage_sheet.dart',
    symbol: 'SupervisorTriageSheet',
    entry: 'Today pending-triage banner and supervisor proposal card',
    owner: 'TASK-502',
  ),
  OffRouterSurface(
    id: 'morning_ritual_sheet',
    kind: 'sheet',
    sourceFile: 'features/rituals/presentation/morning_ritual_sheet.dart',
    symbol: 'MorningRitualSheet',
    entry: 'Today hero Plan today / Morning ritual action',
    owner: 'TASK-104',
  ),
  OffRouterSurface(
    id: 'evening_ritual_sheet',
    kind: 'sheet',
    sourceFile: 'features/rituals/presentation/evening_ritual_sheet.dart',
    symbol: 'EveningRitualSheet',
    entry: 'Today evening close action and Quick capture memory action',
    owner: 'TASK-104',
  ),
  OffRouterSurface(
    id: 'prayer_city_picker',
    kind: 'sheet',
    sourceFile: 'features/spiritual/presentation/city_picker_sheet.dart',
    symbol: 'showPrayerCityPicker',
    entry: 'Temporal horizon card city row',
    owner: 'TASK-102',
  ),
  OffRouterSurface(
    id: 'calendar_connect_sheet',
    kind: 'sheet',
    sourceFile:
        'features/horizon/presentation/widgets/calendar_connect_sheet.dart',
    symbol: 'CalendarConnectSheet',
    entry: 'Horizon calendar connect action',
    owner: 'TASK-205B',
  ),
  OffRouterSurface(
    id: 'horizon_auto_block_panel',
    kind: 'sheet',
    sourceFile:
        'features/horizon/presentation/widgets/horizon_auto_block_panel.dart',
    symbol: 'HorizonAutoBlockPanel',
    entry: 'Horizon calendar management sheet Auto-Block Rules row',
    owner: 'T-API-05 / T-W6-01',
  ),
  OffRouterSurface(
    id: 'finance_triage_sheet',
    kind: 'sheet',
    sourceFile: 'features/finance/presentation/finance_triage_sheet.dart',
    symbol: 'FinanceTriageSheet',
    entry: 'Finance deep view triage action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'finance_manual_entry_sheet',
    kind: 'sheet',
    sourceFile: 'features/finance/presentation/widgets/manual_entry_sheet.dart',
    symbol: 'ManualEntrySheet',
    entry: 'Finance deep view manual expense action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'health_add_habit_sheet',
    kind: 'sheet',
    sourceFile:
        'features/health_habits/presentation/widgets/add_habit_sheet.dart',
    symbol: 'AddHabitSheet',
    entry: 'Health & Habits deep view add habit action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'health_add_lab_result_sheet',
    kind: 'sheet',
    sourceFile:
        'features/health_habits/presentation/widgets/add_lab_result_sheet.dart',
    symbol: 'AddLabResultSheet',
    entry: 'Health & Habits deep view add lab result action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'spiritual_relations_add_relative_sheet',
    kind: 'sheet',
    sourceFile: 'features/spiritual_relations/presentation/widgets/add_relative_sheet.dart',
    symbol: 'AddRelativeSheet',
    entry: 'Deen & Relations deep view add relative action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'spiritual_relations_prayer_log_sheet',
    kind: 'sheet',
    sourceFile: 'features/spiritual_relations/presentation/widgets/prayer_log_sheet.dart',
    symbol: 'PrayerLogSheet',
    entry: 'Deen & Relations deep view prayer log action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'knowledge_quick_intake_sheet',
    kind: 'sheet',
    sourceFile:
        'features/knowledge/presentation/widgets/quick_intake_sheet.dart',
    symbol: 'QuickIntakeSheet',
    entry: 'Knowledge Library deep view quick intake action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'knowledge_register_subscription_sheet',
    kind: 'sheet',
    sourceFile: 'features/knowledge/presentation/widgets/register_subscription_sheet.dart',
    symbol: 'showRegisterSubscriptionSheet',
    entry: 'Knowledge Library deep view register subscription action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'knowledge_cancel_guidance_sheet',
    kind: 'sheet',
    sourceFile:
        'features/knowledge/presentation/widgets/renewal_audit_card.dart',
    symbol: 'showCancelGuidanceSheet',
    entry: 'Knowledge Library renewal audit card action',
    owner: 'TASK-506',
  ),
  OffRouterSurface(
    id: 'war_room_command_palette',
    kind: 'palette',
    sourceFile:
        'features/war_room/presentation/widgets/war_room_command_palette.dart',
    symbol: 'WarRoomCommandPalette',
    entry: 'Strategy War Room ⌘K shortcut and header action',
    owner: 'TASK-405',
  ),
  OffRouterSurface(
    id: 'bypass_channel_sheet',
    kind: 'sheet',
    sourceFile:
        'features/focus_shield/presentation/widgets/bypass_channel_sheet.dart',
    symbol: 'BypassChannelSheet',
    entry: 'Laser Mode bypass flow screen',
    owner: 'TASK-105',
  ),
  OffRouterSurface(
    id: 'emergency_reason_sheet',
    kind: 'sheet',
    sourceFile: 'features/focus_shield/presentation/widgets/emergency_reason_sheet.dart',
    symbol: 'EmergencyReasonSheet',
    entry: 'Laser Mode bypass flow emergency channel',
    owner: 'TASK-105',
  ),
  OffRouterSurface(
    id: 'pairing_confirm_sheet',
    kind: 'sheet',
    sourceFile: 'features/auth/presentation/widgets/pairing_confirm_sheet.dart',
    symbol: 'PairingConfirmSheet',
    entry: 'Mobile scanner pairing confirmation',
    owner: 'TASK-010',
    platformGate: RoutePlatformGate.mobileOnly,
  ),
];
