// Device walkthrough for TASK-506 / follow-up F7: the Pulse Life Modules Hub
// and deep-view navigation wiring rendered from the app's own pixels on
// Android (Genymotion), iOS Simulator and macOS (Doc 09 Guard 2), in Dark EN,
// Light EN and Dark RTL AR — the 2×2 hub, every module deep view behind the
// shared back affordance, the desktop-only Strategy War Room card and route,
// auth-gated deep links, and a real loopback HTTP load of the Finance deep
// view triggered by tapping its Pulse card (Doc 09 v3.5/v3.6).
//
// Controllers are stubbed through provider overrides except for the loopback
// network check; tokens, fonts, router, widgets and navigation are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/mac_pairing_signin_screen.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lifeos_app/features/pulse/presentation/module_route_frame.dart';
import 'package:lifeos_app/features/pulse/presentation/pulse_hub_screen.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/finance/finance_test_support.dart' as fin;
import '../test/health_habits/task303b_support.dart';
import '../test/health_habits/task304b_support.dart';
import '../test/knowledge/knowledge_support.dart' as knowledge;
import '../test/spiritual_relations/task401_support.dart' as deen;
import '../test/task103b_support.dart';
import '../test/war_room_support.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedAuthController extends AuthController {
  _FixedAuthController(this.value);

  final AuthState value;

  @override
  Future<AuthState> build() async => value;

  @override
  Future<PairRequestOutcome> startPairRequest({
    required String deviceName,
    required String attestationSecret,
  }) async => const PairRequestOffline();
}

class _StubSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

class _StubOnboardingController extends OnboardingController {
  @override
  Future<OnboardingState> build() async =>
      OnboardingReady(draft: OnboardingDraft.empty(), stage: 0);
}

TargetPlatform _hostPlatform() {
  if (Platform.isMacOS) return TargetPlatform.macOS;
  if (Platform.isIOS) return TargetPlatform.iOS;
  if (Platform.isAndroid) return TargetPlatform.android;
  if (Platform.isWindows) return TargetPlatform.windows;
  return TargetPlatform.linux;
}

FinanceDashboardPopulated _populatedFinance() {
  final now = DateTime.utc(2026, 12, 15);
  return FinanceDashboardPopulated(
    accounts: [
      fin.sampleAccount(),
      fin.sampleAccount(
        id: 'acc-bank',
        name: 'CIB Current',
        accountType: 'bank',
        balance: '12000.00',
      ),
    ],
    transactions: [
      fin.sampleTransaction(
        id: 't1',
        merchant: 'ZAYED COFFEE',
        intentBucket: IntentBucket.lifestyleWant,
        amount: '185.00',
        createdAt: DateTime.utc(2026, 12, 10),
      ),
      fin.sampleTransaction(
        id: 't2',
        merchant: 'Vodafone Cash',
        intentBucket: IntentBucket.essentialNeed,
        createdAt: DateTime.utc(2026, 12, 9),
      ),
      fin.sampleTransaction(
        id: 't3',
        direction: 'credit',
        merchant: 'Studio retainer',
        intentBucket: IntentBucket.businessInvestment,
        amount: '4000.00',
        createdAt: DateTime.utc(2026, 12),
      ),
      fin.sampleTransaction(
        id: 't4',
        merchant: 'Home rent',
        intentBucket: IntentBucket.essentialNeed,
        amount: '3000.00',
        createdAt: DateTime.utc(2026, 11, 20),
      ),
    ],
    alerts: [
      RecurringBillAlert(
        title: 'Netflix',
        direction: 'bill',
        amount: fin.dec('165.00'),
        currency: 'EGP',
        cadence: 'monthly',
        nextDueDate: '2026-12-16',
        hoursUntilDue: 20,
      ),
    ],
    now: now,
  );
}

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() predicate, {
  int maxFrames = 120,
  String? reason,
}) async {
  for (var i = 0; i < maxFrames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (predicate()) return;
  }
  fail('condition not met${reason == null ? '' : ': $reason'}');
}

Future<void> _capture(String name) async {
  final boundary =
      _rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1.5);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  print(
    'TASK506_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
  image.dispose();
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  AuthState auth = const AuthSignedIn(),
  bool onboarded = true,
  bool fixedFinance = true,
  List<Object> extraOverrides = const [],
}) async {
  if (Platform.isMacOS) {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  SharedPreferences.setMockInitialValues({});
  _rootKey = GlobalKey();
  final container = ProviderContainer(
    overrides: [
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(platform: _hostPlatform()),
      ),
      authControllerProvider.overrideWith(() => _FixedAuthController(auth)),
      appSettingsProvider.overrideWith(_StubSettings.new),
      onboardingCompleteProvider.overrideWith((ref) async => onboarded),
      if (!onboarded)
        onboardingControllerProvider.overrideWith(
          _StubOnboardingController.new,
        ),
      todayHomeProvider.overrideWith(() => FakeTodayHome(samplePopulatedDay())),
      prayerHorizonProvider.overrideWith(FixedHorizon.new),
      regimenStackControllerProvider.overrideWith(
        () => FixedRegimenStackController(sampleRegimenState()),
      ),
      if (fixedFinance)
        financeDashboardControllerProvider.overrideWith(
          () => fin.FixedFinanceDashboardController(_populatedFinance()),
        ),
      shortcutsWizardControllerProvider.overrideWith(
        () => fin.FixedShortcutsWizardController(const ShortcutsWizardState()),
      ),
      healthHabitsControllerProvider.overrideWith(
        () => FixedHealthHabitsController(samplePopulatedState()),
      ),
      deenRelationsControllerProvider.overrideWith(
        () => deen.FixedDeenRelationsController(deen.samplePopulated()),
      ),
      knowledgeLibraryControllerProvider.overrideWith(
        () => knowledge.FixedKnowledgeLibraryController(
          knowledge.samplePopulated(),
        ),
      ),
      warRoomControllerProvider.overrideWith(
        () => FixedWarRoomController(warRoomPopulated()),
      ),
      ...extraOverrides.cast(),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: _rootKey,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: LifeOsTheme.build(brightness),
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: ref.watch(appRouterProvider),
            debugShowCheckedModeBanner: false,
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  return container;
}

Future<void> _openPulse(WidgetTester tester) async {
  final pulseIcon = find.byIcon(Icons.grid_view_outlined);
  expect(pulseIcon, findsOneWidget);
  await tester.tap(pulseIcon);
  await _settle(tester);
  expect(find.byType(PulseHubScreen), findsOneWidget);
}

Future<void> _openModuleFromPulse(
  WidgetTester tester, {
  required IconData cardIcon,
  required Type screenType,
  required String expectedPath,
}) async {
  await tester.tap(find.byIcon(cardIcon));
  await _settle(tester);
  expect(find.byType(screenType), findsOneWidget);
  expect(find.byType(ModuleRouteFrame), findsOneWidget);
  expect(
    GoRouterState.of(tester.element(find.byType(screenType))).uri.path,
    expectedPath,
  );
}

Future<void> _tapBack(WidgetTester tester, {String tooltip = 'Back'}) async {
  final back = find.byTooltip(tooltip);
  expect(back, findsOneWidget);
  await tester.tap(back);
  await _settle(tester);
  expect(find.byType(PulseHubScreen), findsOneWidget);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TASK-506 Pulse hub + module deep views (device pixels)', (
    tester,
  ) async {
    // 01 — Dark EN hub (desktop macOS also shows the Strategy War Room card).
    await _pumpApp(tester);
    await _openPulse(tester);
    expect(find.text('Life Modules'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Health & Habits'), findsOneWidget);
    expect(find.text('Deen & Relations'), findsOneWidget);
    expect(find.text('Knowledge Library'), findsOneWidget);
    if (Platform.isMacOS) {
      expect(find.text('Strategy War Room'), findsOneWidget);
    } else {
      expect(find.text('Strategy War Room'), findsNothing);
    }
    await _capture('01-hub_dark_en');

    // 02 — Light EN hub.
    await _pumpApp(tester, brightness: Brightness.light);
    await _openPulse(tester);
    await _capture('02-hub_light_en');

    // 03/04 — Dark RTL AR hub + RTL-back arrow on a deep view.
    await _pumpApp(tester, locale: const Locale('ar'));
    await _openPulse(tester);
    expect(find.text('وحدات الحياة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(PulseHubScreen))),
      TextDirection.rtl,
    );
    await _capture('03-hub_dark_rtl_ar');
    await _openModuleFromPulse(
      tester,
      cardIcon: Icons.menu_book_outlined,
      screenType: DeenRelationsScreen,
      expectedPath: '/spiritual-relations',
    );
    await _capture('04-deen_deep_view_dark_rtl_ar');
    await _tapBack(tester, tooltip: 'رجوع');

    // 05–09 — Every module card opens its deep view, back returns to Pulse.
    await _pumpApp(tester);
    await _openPulse(tester);
    await _openModuleFromPulse(
      tester,
      cardIcon: Icons.account_balance_wallet_outlined,
      screenType: FinanceDeepViewScreen,
      expectedPath: '/finance',
    );
    await _capture('05-finance_deep_view_dark_en');
    await _tapBack(tester);

    await _openModuleFromPulse(
      tester,
      cardIcon: Icons.favorite_border,
      screenType: HealthDeepViewScreen,
      expectedPath: '/health-habits',
    );
    await _capture('06-health_deep_view_dark_en');
    await _tapBack(tester);

    await _openModuleFromPulse(
      tester,
      cardIcon: Icons.menu_book_outlined,
      screenType: DeenRelationsScreen,
      expectedPath: '/spiritual-relations',
    );
    await _capture('07-deen_deep_view_dark_en');
    await _tapBack(tester);

    await _openModuleFromPulse(
      tester,
      cardIcon: Icons.library_books_outlined,
      screenType: KnowledgeDeepViewScreen,
      expectedPath: '/knowledge',
    );
    await _capture('08-knowledge_deep_view_dark_en');
    await _tapBack(tester);

    // 10 — Desktop-only Strategy War Room card opens /war-room and back.
    if (Platform.isMacOS) {
      await _openModuleFromPulse(
        tester,
        cardIcon: Icons.insights_outlined,
        screenType: WarRoomScreen,
        expectedPath: '/war-room',
      );
      await _capture('10-war_room_desktop_dark_en');
      await _tapBack(tester);
    }

    // 11 — Direct deep link to the shortcuts wizard resolves with back.
    final container = await _pumpApp(tester);
    container.read(appRouterProvider).go(ShortcutsWizardScreen.routePath);
    await _settle(tester);
    expect(find.byType(ShortcutsWizardScreen), findsOneWidget);
    expect(find.byType(ModuleRouteFrame), findsOneWidget);
    expect(
      GoRouterState.of(tester.element(find.byType(ShortcutsWizardScreen)))
          .uri
          .path,
      '/finance/shortcuts-wizard',
    );
    await _capture('11-shortcuts_wizard_deep_link_dark_en');
    await tester.tap(find.byTooltip('Back'));
    await _settle(tester);
    expect(find.byType(PulseHubScreen), findsNothing);
  });

  testWidgets('TASK-506 deep links stay auth-gated (device pixels)', (
    tester,
  ) async {
    // 12 — Signed-out deep link bounces to the platform sign-in landing.
    final signedOut = await _pumpApp(tester, auth: const AuthSignedOut());
    signedOut.read(appRouterProvider).go('/finance');
    await _settle(tester);
    expect(find.byType(FinanceDeepViewScreen), findsNothing);
    if (Platform.isMacOS) {
      expect(find.byType(MacPairingSignInScreen), findsOneWidget);
    } else {
      expect(find.byType(LoginScreen), findsOneWidget);
    }
    await _capture('12-signedout_finance_deep_link_dark_en');

    // 13 — Signed-in non-onboarded deep link stays on onboarding.
    final notOnboarded = await _pumpApp(tester, onboarded: false);
    notOnboarded.read(appRouterProvider).go('/knowledge');
    await _settle(tester);
    expect(find.byType(KnowledgeDeepViewScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await _capture('13-non_onboarded_knowledge_deep_link_dark_en');
  });

  testWidgets('TASK-506 Pulse → Finance deep view loads over loopback HTTP', (
    tester,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final records = <Map<String, Object?>>[];
    final subscription = server.listen((request) async {
      final path = request.uri.path;
      var status = 200;
      Object? body;
      if (request.method == 'GET' && path == '/api/v1/finance/accounts') {
        body = [
          {
            'id': 'acc-vf',
            'name': 'Vodafone Cash',
            'account_type': 'wallet',
            'currency': 'EGP',
            'balance': '2500.00',
          },
        ];
      } else if (request.method == 'GET' &&
          path == '/api/v1/finance/transactions') {
        body = [
          {
            'id': 'tx-1',
            'account_id': 'acc-vf',
            'direction': 'debit',
            'amount': '185.00',
            'currency': 'EGP',
            'created_at': '2026-12-10T12:00:00Z',
            'triage_status': 'auto',
            'merchant': 'ZAYED COFFEE',
            'intent_bucket': 'lifestyle_want',
          },
        ];
      } else if (request.method == 'GET' &&
          path == '/api/v1/finance/recurring/alerts') {
        body = [
          {
            'alert_opens_at': '2026-12-15T00:00:00Z',
            'hours_until_due': 20,
            'schedule': {
              'id': 'sched-1',
              'direction': 'bill',
              'title': 'Netflix',
              'amount': '165.00',
              'currency': 'EGP',
              'cadence': 'monthly',
              'anchor_date': '2026-01-01',
              'next_due_date': '2026-12-16',
              'alert_lead_hours': 72,
              'active': true,
            },
          },
        ];
      } else {
        status = 404;
        body = {'detail': 'not found'};
      }
      request.response.statusCode = status;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(body));
      await request.response.close();
      records.add({
        'method': request.method,
        'path': path,
        'status': status,
        'responseBody': jsonEncode(body),
      });
    });
    addTearDown(() async {
      await subscription.cancel();
      await server.close(force: true);
    });

    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
    final gateway = DioFinanceGateway(dio, () async => 'device-506');
    await _pumpApp(
      tester,
      fixedFinance: false,
      extraOverrides: [
        financeRepositoryProvider.overrideWith(
          (ref) async => CachedFinanceRepository(
            gateway: gateway,
            cache: fin.MemoryFinanceCache(),
            host: fin.FakeFinanceCaptureHost(),
          ),
        ),
      ],
    );
    await _openPulse(tester);
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
    await _pumpUntil(
      tester,
      () =>
          records.length >= 3 &&
          find.textContaining('Vodafone Cash').evaluate().isNotEmpty,
      reason: 'Finance deep view did not populate from loopback HTTP',
    );
    expect(find.byType(FinanceDeepViewScreen), findsOneWidget);
    expect(find.byType(ModuleRouteFrame), findsOneWidget);
    await _capture('14-finance_deep_view_loopback_dark_en');
    print('TASK506_NETWORK ${jsonEncode(records)}');
  });
}
