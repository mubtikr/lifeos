import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/macos_menubar/application/menubar_controller.dart';
import 'package:lifeos_app/features/macos_menubar/data/menubar_providers.dart';
import 'package:lifeos_app/features/macos_menubar/data/native_telemetry_host.dart';
import 'package:lifeos_app/features/macos_menubar/data/telemetry_gateway.dart';
import 'package:lifeos_app/features/macos_menubar/domain/focus_breakdown.dart';
import 'package:lifeos_app/features/macos_menubar/popover_entry.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/macos_menubar_screen.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/data/persisted_appearance.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGateway extends TelemetryGateway {
  _FakeGateway({this.summary, this.failure}) : super(Dio());

  MenubarSummary? summary;
  GatewayFailure? failure;
  bool toggleResult = true;
  DateTime? toggleStartedAt;
  Completer<LaserToggleResult>? toggleGate;
  int toggleCalls = 0;

  @override
  Future<MenubarSummary> fetchSummary() async {
    final err = failure;
    if (err != null) throw err;
    return summary!;
  }

  @override
  Future<LaserToggleResult> toggleLaser() async {
    toggleCalls += 1;
    final gate = toggleGate;
    if (gate != null) return gate.future;
    return (
      active: toggleResult,
      startedAt: toggleStartedAt ?? DateTime.utc(2026, 12, 14, 12),
    );
  }
}

class _FakeAuthSession extends AuthSession {
  @override
  Future<AuthTokens?> read() async => null;

  @override
  Future<String> deviceId() async => 'device-test';
}

class _FakeHost implements NativeTelemetryHost {
  int pending = 10;
  final List<String> snapshots = [];
  int showWindowCalls = 0;

  @override
  Future<int> pendingSessionCount() async => pending;

  @override
  Future<void> updateStatusSnapshot(String statusJson) async {
    snapshots.add(statusJson);
  }

  @override
  Future<void> updateSessionToken(String token, String deviceId) async {}

  @override
  Future<void> showMainWindow() async {
    showWindowCalls += 1;
  }
}

const _populatedSummary = MenubarSummary(
  breakdown: FocusBreakdown(
    deepWorkSec: 42 * 60,
    workMaintenanceSec: 18 * 60,
    driftSec: 7 * 60,
    otherSec: 0,
    totalSec: 67 * 60,
  ),
  highlight: HighlightBrief(
    title: 'Ship Shelvo Auth',
    status: 'locked',
    category: 'satisfaction',
  ),
);

Widget _app(
  _FakeGateway gateway,
  _FakeHost host, {
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      telemetryGatewayProvider.overrideWithValue(gateway),
      nativeTelemetryHostProvider.overrideWithValue(host),
      authSessionProvider.overrideWithValue(_FakeAuthSession()),
    ],
    child: MaterialApp(
      theme: LifeOsTheme.build(Brightness.dark),
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const MacOsMenubarScreen(),
    ),
  );
}

/// Pumps until the controller's async build resolves and timers settle.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('loading face renders obsidian shimmer skeletons', (
    tester,
  ) async {
    final gateway = _FakeGateway(summary: _populatedSummary);
    await tester.pumpWidget(_app(gateway, _FakeHost()));
    expect(find.byType(LoadingShimmer), findsWidgets);
    await _settle(tester);
  });

  testWidgets('empty face offers the Plan today Highlight CTA', (tester) async {
    final gateway = _FakeGateway(
      summary: const MenubarSummary(
        breakdown: FocusBreakdown(
          deepWorkSec: 0,
          workMaintenanceSec: 0,
          driftSec: 0,
          otherSec: 0,
          totalSec: 0,
        ),
      ),
    );
    final host = _FakeHost();
    await tester.pumpWidget(_app(gateway, host));
    await _settle(tester);
    expect(find.text("Plan today's Highlight"), findsWidgets);
    await tester.tap(find.text("Plan today's Highlight").last);
    await tester.pump();
    expect(host.showWindowCalls, 1);
  });

  testWidgets('populated face shows breakdown, Laser CTA and capture rows', (
    tester,
  ) async {
    final host = _FakeHost();
    await tester.pumpWidget(
      _app(_FakeGateway(summary: _populatedSummary), host),
    );
    await _settle(tester);
    expect(find.text('Ship Shelvo Auth'), findsOneWidget);
    expect(find.text('Deep Work'), findsOneWidget);
    expect(find.text('Work Maintenance'), findsOneWidget);
    expect(find.text('Drift'), findsOneWidget);
    expect(find.text('42m'), findsOneWidget);
    expect(find.text('Start Laser'), findsOneWidget);
    expect(find.text('Quick capture'), findsOneWidget);
    expect(find.text('Arrives with its module'), findsOneWidget);
    expect(find.textContaining('Arrives with macOS Shielding'), findsOneWidget);
    // The pill snapshot was pushed for the native host.
    expect(host.snapshots, hasLength(1));
    final snapshot = jsonDecode(host.snapshots.single) as Map<String, Object?>;
    expect(snapshot['mode'], 'normal');
    expect(snapshot['highlightTitle'], 'Ship Shelvo Auth');
  });

  testWidgets(
    'Laser toggle starts a session and republishes the pill snapshot',
    (
      tester,
    ) async {
      final gateway = _FakeGateway(summary: _populatedSummary)
        ..toggleStartedAt = DateTime.now().toUtc();
      final host = _FakeHost();
      await tester.pumpWidget(_app(gateway, host));
      await _settle(tester);
      await tester.tap(find.text('Start Laser'));
      await _settle(tester);
      expect(gateway.toggleCalls, 1);
      expect(find.text('Pause Laser'), findsOneWidget);
      expect(find.text('Laser Mode · 0m'), findsOneWidget);
      final snapshot = jsonDecode(host.snapshots.last) as Map<String, Object?>;
      expect(snapshot['mode'], 'laser');
      expect(snapshot['laserActive'], true);
    },
  );

  testWidgets('Laser CTA is disabled while a toggle request is in flight', (
    tester,
  ) async {
    final gate = Completer<LaserToggleResult>();
    final gateway = _FakeGateway(summary: _populatedSummary)..toggleGate = gate;
    await tester.pumpWidget(_app(gateway, _FakeHost()));
    await _settle(tester);
    await tester.tap(find.text('Start Laser'));
    await tester.pump();
    final button = tester.widget<LifeOsButton>(find.byType(LifeOsButton));
    expect(button.onPressed, isNull, reason: 'busy disables the CTA');
    // A second tap while busy is ignored (no second request).
    await tester.tap(find.text('Start Laser'), warnIfMissed: false);
    await tester.pump();
    expect(gateway.toggleCalls, 1);
    gate.complete((active: true, startedAt: DateTime.now().toUtc()));
    await _settle(tester);
    expect(find.text('Pause Laser'), findsOneWidget);
  });

  testWidgets('offline face shows the pending buffer count and retry', (
    tester,
  ) async {
    final gateway = _FakeGateway(failure: const GatewayNetwork());
    final host = _FakeHost()..pending = 10;
    await tester.pumpWidget(_app(gateway, host));
    await _settle(tester);
    expect(
      find.text('Offline — buffering locally, 10 sessions pending'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('error face shows calm copy plus retry', (tester) async {
    final gateway = _FakeGateway(failure: const GatewayUnknown());
    await tester.pumpWidget(_app(gateway, _FakeHost()));
    await _settle(tester);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text("Couldn't load your focus breakdown."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Arabic locale renders RTL copy', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeGateway(summary: _populatedSummary),
        _FakeHost(),
        locale: const Locale('ar'),
      ),
    );
    await _settle(tester);
    expect(find.text('إنجاز اليوم'), findsOneWidget);
    expect(find.text('ابدأ وضع الليزر'), findsOneWidget);
    expect(find.text('عمل عميق'), findsOneWidget);
  });

  testWidgets('controller exposes every mandated face', (tester) async {
    final container = ProviderContainer(
      overrides: [
        telemetryGatewayProvider.overrideWithValue(
          _FakeGateway(summary: _populatedSummary),
        ),
        nativeTelemetryHostProvider.overrideWithValue(_FakeHost()),
        authSessionProvider.overrideWithValue(_FakeAuthSession()),
      ],
    );
    addTearDown(container.dispose);
    final state = await container.read(menubarControllerProvider.future);
    expect(state, isA<MenubarPopulated>());
    container.dispose();
  });

  testWidgets('popover applies persisted dark theme and Arabic before '
      'the first frame', (tester) async {
    SharedPreferences.setMockInitialValues({
      themeModeStorageKey: 'dark',
      localeStorageKey: 'ar',
    });
    final appearance = await PersistedAppearance.load();
    expect(appearance.themeMode, ThemeMode.dark);
    expect(appearance.locale, const Locale('ar'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          telemetryGatewayProvider.overrideWithValue(
            _FakeGateway(summary: _populatedSummary),
          ),
          nativeTelemetryHostProvider.overrideWithValue(_FakeHost()),
          authSessionProvider.overrideWithValue(_FakeAuthSession()),
        ],
        child: MenubarPopoverApp(appearance: appearance),
      ),
    );
    await _settle(tester);

    final context = tester.element(find.byType(MacOsMenubarScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('إنجاز اليوم'), findsOneWidget);
    expect(find.text('ابدأ وضع الليزر'), findsOneWidget);
  });

  testWidgets('popover follows system locale when no preference is stored', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.localesTestValue = const [Locale('ar')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final appearance = await PersistedAppearance.load();
    expect(appearance.themeMode, ThemeMode.system);
    expect(appearance.locale, isNull);
    expect(appearance.resolveLocale(const [Locale('fr')]), const Locale('en'));
    expect(appearance.resolveLocale(const [Locale('ar')]), const Locale('ar'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          telemetryGatewayProvider.overrideWithValue(
            _FakeGateway(summary: _populatedSummary),
          ),
          nativeTelemetryHostProvider.overrideWithValue(_FakeHost()),
          authSessionProvider.overrideWithValue(_FakeAuthSession()),
        ],
        child: MenubarPopoverApp(appearance: appearance),
      ),
    );
    await _settle(tester);
    final context = tester.element(find.byType(MacOsMenubarScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('إنجاز اليوم'), findsOneWidget);
  });

  testWidgets('quick capture rows expose disabled button semantics with hint', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(_FakeGateway(summary: _populatedSummary), _FakeHost()),
    );
    await _settle(tester);

    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('menubar-quick-capture-expense')),
      ),
      isSemantics(
        label: 'Expense',
        hint: 'Arrives with its module',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    expect(
      find.bySemanticsLabel(
        'Global quick capture shortcut: Command Shift Space',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('menubar-laser-toggle')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Distraction Blocker. Arrives with macOS Shielding',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
