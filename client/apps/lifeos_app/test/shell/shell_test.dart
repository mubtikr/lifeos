import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/core/router/route_catalog.dart';
import 'package:lifeos_app/core/shell/app_sidebar.dart';
import 'package:lifeos_app/core/shell/command_palette.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/presentation/future_self_screen.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/pulse/presentation/pulse_hub_screen.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../future_self/future_self_support.dart';
import '../health_habits/task304b_support.dart';
import '../mcp_hub/mcp_hub_support.dart';
import '../sensory/sensory_support.dart';
import '../supervisor_support.dart';
import '../task103b_support.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

class _RecordingAuthController extends AuthController {
  int signOutCalls = 0;

  @override
  Future<AuthState> build() async => const AuthSignedIn();

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

class _StubSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

class _FakeHorizonController extends HorizonController {
  @override
  Future<HorizonState> build() async => const HorizonEmpty();
}

List<Override> _shellOverrides({
  required TargetPlatform platform,
  AuthController Function()? auth,
  List<Override> extra = const [],
}) => [
  platformCapabilitiesProvider.overrideWithValue(
    PlatformCapabilities(platform: platform),
  ),
  authControllerProvider.overrideWith(auth ?? _StubAuthController.new),
  appSettingsProvider.overrideWith(_StubSettings.new),
  onboardingCompleteProvider.overrideWith((ref) async => true),
  todayHomeProvider.overrideWith(() => FakeTodayHome(samplePopulatedDay())),
  prayerHorizonProvider.overrideWith(FixedHorizon.new),
  horizonControllerProvider.overrideWith(_FakeHorizonController.new),
  filmstripProvider.overrideWith(() => FakeFilmstrip(const FilmstripEmpty())),
  futureSelfControllerProvider.overrideWith(
    () => FixedFutureSelfController(const FutureSelfEmpty()),
  ),
  regimenStackControllerProvider.overrideWith(
    () => FixedRegimenStackController(emptyRegimenState()),
  ),
  mcpHubGatewayProvider.overrideWithValue(FakeMcpHubGateway.empty()),
  sensoryGatewayProvider.overrideWithValue(FakeSensoryGateway.empty()),
  mcpBoundProgressProvider.overrideWith((ref) async => const []),
  supervisorProposalsProvider.overrideWith(
    () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
  ),
  ...extra,
];

const List<LocalizationsDelegate<dynamic>> _delegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

void _setSurface(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<GoRouter> _pumpRouterApp(
  WidgetTester tester, {
  required TargetPlatform platform,
}) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(
    overrides: _shellOverrides(platform: platform),
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: LifeOsTheme.build(Brightness.dark),
          locale: const Locale('en'),
          localizationsDelegates: _delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: ref.watch(appRouterProvider),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return GoRouter.of(tester.element(find.byType(Navigator).first));
}

Widget _routeStub(String label) => Scaffold(body: Text(label));

Future<GoRouter> _pumpDesktopShell(
  WidgetTester tester, {
  TargetPlatform platform = TargetPlatform.macOS,
  Size size = const Size(1440, 1200),
  AuthController Function()? auth,
}) async {
  _setSurface(tester, size);
  SharedPreferences.setMockInitialValues({});
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const TodayNavShell()),
      GoRoute(
        path: ShellRoutes.settings,
        builder: (_, _) => _routeStub('Settings Route'),
      ),
      GoRoute(
        path: ShellRoutes.finance,
        builder: (_, _) => _routeStub('Finance Route'),
      ),
      GoRoute(
        path: ShellRoutes.memory,
        builder: (_, _) => _routeStub('Memory Route'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: _shellOverrides(platform: platform, auth: auth),
      child: MaterialApp.router(
        theme: LifeOsTheme.build(Brightness.dark),
        locale: const Locale('en'),
        localizationsDelegates: _delegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _pressWithMeta(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool shift = false,
}) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  await tester.pumpAndSettle();
}

Future<void> _pressWithControl(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

Future<void> _sendMenuCommand(String method) async {
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        shellMenuChannel.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
        (_) {},
      );
}

Finder _inSidebar(String label) => find.descendant(
  of: find.byType(AppSidebar),
  matching: find.text(label),
);

Finder _inPalette(String label) => find.descendant(
  of: find.byType(ShellCommandPalette),
  matching: find.text(label),
);

void main() {
  testWidgets('per-tab routes deep-link into the matching shell tab', (
    tester,
  ) async {
    final router = await _pumpRouterApp(tester, platform: TargetPlatform.iOS);
    final screens = <Type>[
      TodayScreen,
      HorizonScreen,
      PulseHubScreen,
      FutureSelfScreen,
    ];
    for (var i = 0; i < ShellRoutes.tabPaths.length; i++) {
      router.go(ShellRoutes.tabPaths[i]);
      await tester.pumpAndSettle();
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        ShellRoutes.tabPaths[i],
      );
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, i, reason: ShellRoutes.tabPaths[i]);
      expect(find.byType(screens[i]), findsOneWidget);
    }
  });

  testWidgets('large desktop window class renders the grouped sidebar', (
    tester,
  ) async {
    await _pumpDesktopShell(tester);
    expect(find.byType(AppSidebar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    for (final label in [
      'Daily',
      'Life',
      'Strategy',
      'System',
      'Today',
      'Horizon',
      'Pulse',
      'Future Self',
      'Finance',
      'Health & Habits',
      'Deen & Relations',
      'Knowledge',
      'War Room',
      'Memory',
      'Settings',
      'Sign out',
    ]) {
      expect(_inSidebar(label), findsOneWidget, reason: label);
    }

    // Sections collapse and expand in place.
    await tester.tap(_inSidebar('Life'));
    await tester.pumpAndSettle();
    expect(_inSidebar('Finance'), findsNothing);
    await tester.tap(_inSidebar('Life'));
    await tester.pumpAndSettle();
    expect(_inSidebar('Finance'), findsOneWidget);

    // Sidebar destinations switch tabs and push module routes.
    await tester.tap(_inSidebar('Horizon'));
    await tester.pumpAndSettle();
    expect(find.byType(HorizonScreen), findsOneWidget);

    // The sidebar search button opens the global command palette.
    await tester.tap(find.byTooltip('Command palette').first);
    await tester.pumpAndSettle();
    expect(find.byType(ShellCommandPalette), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ShellCommandPalette), findsNothing);

    await tester.tap(_inSidebar('Finance'));
    await tester.pumpAndSettle();
    expect(find.text('Finance Route'), findsOneWidget);
    expect(
      GoRouterState.of(tester.element(find.text('Finance Route'))).uri.path,
      ShellRoutes.finance,
    );
  });

  testWidgets('sidebar sign out invokes the auth controller', (tester) async {
    final auth = _RecordingAuthController();
    await _pumpDesktopShell(tester, auth: () => auth);
    await tester.tap(_inSidebar('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
  });

  testWidgets('window classes switch rail labels and the large sidebar', (
    tester,
  ) async {
    await _pumpDesktopShell(tester, size: const Size(560, 900));
    final compactRail = tester.widget<NavigationRail>(
      find.byType(NavigationRail),
    );
    expect(compactRail.labelType, NavigationRailLabelType.none);
    expect(find.byType(NavigationBar), findsNothing);

    await _pumpDesktopShell(tester, size: const Size(1200, 900));
    final mediumRail = tester.widget<NavigationRail>(
      find.byType(NavigationRail),
    );
    expect(mediumRail.labelType, NavigationRailLabelType.all);
    expect(find.byType(AppSidebar), findsNothing);

    await _pumpDesktopShell(tester, size: const Size(1440, 900));
    expect(find.byType(AppSidebar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('Cmd+K opens the palette, filters, selects, and Esc closes', (
    tester,
  ) async {
    await _pumpDesktopShell(tester);
    await _pressWithMeta(tester, LogicalKeyboardKey.keyK);
    expect(find.byType(ShellCommandPalette), findsOneWidget);
    expect(find.text('Go to'), findsOneWidget);
    expect(find.text('Actions'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'pulse');
    await tester.pumpAndSettle();
    expect(_inPalette('Finance'), findsNothing);
    expect(_inPalette('Pulse'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ShellCommandPalette), findsNothing);
    expect(find.byType(PulseHubScreen), findsOneWidget);

    await _pressWithMeta(tester, LogicalKeyboardKey.keyK);
    expect(find.byType(ShellCommandPalette), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ShellCommandPalette), findsNothing);
  });

  testWidgets('desktop shortcuts switch tabs and trigger quick capture', (
    tester,
  ) async {
    await _pumpDesktopShell(tester);
    await _pressWithMeta(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(HorizonScreen), findsOneWidget);
    await _pressWithMeta(tester, LogicalKeyboardKey.digit3);
    expect(find.byType(PulseHubScreen), findsOneWidget);
    await _pressWithMeta(tester, LogicalKeyboardKey.digit4);
    expect(find.byType(FutureSelfScreen), findsOneWidget);
    await _pressWithMeta(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(TodayScreen), findsOneWidget);

    await _pressWithMeta(tester, LogicalKeyboardKey.space, shift: true);
    expect(find.byType(QuickCaptureSheet), findsOneWidget);
  });

  testWidgets('Cmd+, opens Settings through the router', (tester) async {
    await _pumpDesktopShell(tester);
    await _pressWithMeta(tester, LogicalKeyboardKey.comma);
    final settingsScreen = tester.element(find.text('Settings Route'));
    expect(GoRouterState.of(settingsScreen).uri.path, '/settings');
  });

  testWidgets('Windows desktop shortcuts use Ctrl', (tester) async {
    await _pumpDesktopShell(tester, platform: TargetPlatform.windows);
    await _pressWithControl(tester, LogicalKeyboardKey.keyK);
    expect(find.byType(ShellCommandPalette), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ShellCommandPalette), findsNothing);

    await _pressWithControl(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(HorizonScreen), findsOneWidget);
  });

  testWidgets('native menu channel switches tabs and opens Settings', (
    tester,
  ) async {
    await _pumpDesktopShell(tester);
    await _sendMenuCommand('tab_pulse');
    await tester.pumpAndSettle();
    expect(find.byType(PulseHubScreen), findsOneWidget);
    await _sendMenuCommand('tab_horizon');
    await tester.pumpAndSettle();
    expect(find.byType(HorizonScreen), findsOneWidget);
    await _sendMenuCommand('tab_future_self');
    await tester.pumpAndSettle();
    expect(find.byType(FutureSelfScreen), findsOneWidget);
    await _sendMenuCommand('tab_today');
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
    await _sendMenuCommand('settings');
    await tester.pumpAndSettle();
    final settingsScreen = tester.element(find.text('Settings Route'));
    expect(GoRouterState.of(settingsScreen).uri.path, '/settings');
  });

  testWidgets('native menu channel opens palette and quick capture', (
    tester,
  ) async {
    await _pumpDesktopShell(tester);
    await _sendMenuCommand('command_palette');
    await tester.pumpAndSettle();
    expect(find.byType(ShellCommandPalette), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await _sendMenuCommand('quick_capture');
    await tester.pumpAndSettle();
    expect(find.byType(QuickCaptureSheet), findsOneWidget);
  });
}
