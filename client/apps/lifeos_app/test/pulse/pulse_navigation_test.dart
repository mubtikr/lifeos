import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/pulse/presentation/module_route_frame.dart';
import 'package:lifeos_app/features/pulse/presentation/pulse_hub_screen.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../finance/finance_test_support.dart';
import '../health_habits/task303b_support.dart';
import '../health_habits/task304b_support.dart';
import '../knowledge/knowledge_support.dart';
import '../sensory/sensory_support.dart';
import '../spiritual_relations/task401_support.dart';
import '../supervisor_support.dart';
import '../task103b_support.dart';
import '../war_room_support.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

class _StubSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  TargetPlatform platform = TargetPlatform.iOS,
}) async {
  SharedPreferences.setMockInitialValues({});
  final container = ProviderContainer(
    overrides: [
      sensoryGatewayProvider.overrideWithValue(
        FakeSensoryGateway.empty(),
      ),
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(platform: platform),
      ),
      authControllerProvider.overrideWith(_StubAuthController.new),
      appSettingsProvider.overrideWith(_StubSettings.new),
      onboardingCompleteProvider.overrideWith((ref) async => true),
      todayHomeProvider.overrideWith(() => FakeTodayHome(samplePopulatedDay())),
      prayerHorizonProvider.overrideWith(FixedHorizon.new),
      regimenStackControllerProvider.overrideWith(
        () => FixedRegimenStackController(emptyRegimenState()),
      ),
      supervisorProposalsProvider.overrideWith(
        () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
      ),
      financeDashboardControllerProvider.overrideWith(
        () => FixedFinanceDashboardController(const FinanceDashboardEmpty()),
      ),
      shortcutsWizardControllerProvider.overrideWith(
        () => FixedShortcutsWizardController(const ShortcutsWizardState()),
      ),
      healthHabitsControllerProvider.overrideWith(
        () => FixedHealthHabitsController(const HealthHabitsEmpty()),
      ),
      deenRelationsControllerProvider.overrideWith(
        () => FixedDeenRelationsController(const DeenRelationsEmpty()),
      ),
      knowledgeLibraryControllerProvider.overrideWith(
        () => FixedKnowledgeLibraryController(
          const KnowledgeLibraryPopulated(
            items: [],
            subscriptions: [],
            experiments: [],
          ),
        ),
      ),
      warRoomControllerProvider.overrideWith(
        () => FixedWarRoomController(warRoomPopulated()),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: LifeOsTheme.build(Brightness.dark),
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: ref.watch(appRouterProvider),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
  final context = tester.element(find.byType(Navigator).first);
  return GoRouter.of(context);
}

void main() {
  testWidgets(
    'Pulse module cards open their routes and back returns to Pulse',
    (
      tester,
    ) async {
      final router = await _pumpApp(tester);
      await tester.tap(find.text('Pulse'));
      await tester.pumpAndSettle();
      expect(find.byType(PulseHubScreen), findsOneWidget);

      const cases = <(String, Type, String)>[
        ('Finance', FinanceDeepViewScreen, '/finance'),
        ('Health & Habits', HealthDeepViewScreen, '/health-habits'),
        ('Deen & Relations', DeenRelationsScreen, '/spiritual-relations'),
        ('Knowledge Library', KnowledgeDeepViewScreen, '/knowledge'),
      ];
      for (final (label, screenType, path) in cases) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.byType(screenType), findsOneWidget, reason: label);
        expect(find.byType(ModuleRouteFrame), findsOneWidget, reason: label);
        expect(find.byTooltip('Back'), findsOneWidget, reason: label);
        expect(
          GoRouterState.of(tester.element(find.byType(screenType))).uri.path,
          path,
          reason: label,
        );
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(PulseHubScreen), findsOneWidget, reason: label);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/',
          reason: label,
        );
      }
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, 2);
    },
  );

  testWidgets('shortcuts wizard and direct deep links resolve with back', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    router.go(ShortcutsWizardScreen.routePath);
    await tester.pumpAndSettle();
    expect(find.byType(ShortcutsWizardScreen), findsOneWidget);
    expect(find.byType(ModuleRouteFrame), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/finance/shortcuts-wizard',
    );

    router.go(FinanceDeepViewScreen.routePath);
    await tester.pumpAndSettle();
    expect(find.byType(FinanceDeepViewScreen), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/finance',
    );
    // A direct deep link has no stack below it; back falls home to the shell.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayNavShell), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
  });

  testWidgets(
    'desktop War Room card opens /war-room and back returns to Pulse',
    (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1400, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = await _pumpApp(tester, platform: TargetPlatform.macOS);
      await tester.tap(find.text('Pulse'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Strategy War Room'), findsOneWidget);

      await tester.tap(find.text('Strategy War Room'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byType(WarRoomScreen), findsOneWidget);
      expect(find.byType(ModuleRouteFrame), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(WarRoomScreen))).uri.path,
        '/war-room',
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(PulseHubScreen), findsOneWidget);
      expect(find.text('Strategy War Room'), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/');
    },
  );

  testWidgets('Arabic hub copy renders RTL with the same routes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(
          const PlatformCapabilities(platform: TargetPlatform.iOS),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: LifeOsTheme.build(Brightness.dark),
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: PulseHubScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('وحدات الحياة'), findsOneWidget);
    expect(find.text('المال'), findsOneWidget);
    expect(find.text('الصحة والعادات'), findsOneWidget);
    expect(find.text('الدين وصلة الرحم'), findsOneWidget);
    expect(find.text('مكتبة المعرفة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(PulseHubScreen))),
      TextDirection.rtl,
    );
  });
}
