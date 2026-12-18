// Device walkthrough for TASK-204B: the Finance Deep View, Triage Sheet and
// Shortcuts Wizard + Test SMS Sandbox rendered from the app's own pixels on
// Android (Genymotion), iOS Simulator and macOS (Doc 09 Guard 2), in Dark EN,
// Light EN and Dark RTL AR.
//
// Network and native seams are stubbed through provider overrides so the run
// needs no server; tokens, fonts, widgets and state switches are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/application/finance_triage_controller.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_cache_store.dart';
import 'package:lifeos_app/features/finance/data/finance_capture_host.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/finance/presentation/finance_triage_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

const _arabicVodafoneSms =
    'تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح. '
    'رصيدك الحالي 1,120 جنيه';

class _FixedDashboard extends FinanceDashboardController {
  _FixedDashboard(this.value);
  final FinanceDashboardState value;
  @override
  Future<FinanceDashboardState> build() async => value;
}

class _FixedTriage extends FinanceTriageController {
  _FixedTriage(this.value);
  final FinanceTriageState value;
  @override
  Future<FinanceTriageState> build() async => value;
}

class _FixedWizard extends ShortcutsWizardController {
  _FixedWizard(this.value);
  final ShortcutsWizardState value;
  @override
  ShortcutsWizardState build() => value;
}

class _MemoryCache implements FinanceCache {
  final Map<String, String> _values = {};
  @override
  Future<String?> read(String suffix) async => _values[suffix];
  @override
  Future<void> write(String suffix, String payload) async =>
      _values[suffix] = payload;
}

class _FakeGateway extends Fake implements FinanceGateway {
  List<FinanceAccount> accounts = [];
  CaptureOutcome? captureOutcome;
  CaptureDryRunPreview? dryRunPreview;
  List<ShortcutTemplate> templates = const [];
  ShortcutEventsResult? eventsResult;

  @override
  Future<List<FinanceAccount>> listAccounts() async => accounts;
  @override
  Future<List<FinanceTransaction>> listTransactions() async => [];
  @override
  Future<List<RecurringBillAlert>> listRecurringAlerts() async => [];
  @override
  Future<CaptureOutcome> captureSms({
    required String rawText,
    required String idempotencyKey,
  }) async => captureOutcome!;
  @override
  Future<CaptureOutcome> captureQuickAdd({
    required String text,
    required String idempotencyKey,
  }) async => captureOutcome!;
  @override
  Future<CaptureDryRunPreview> dryRunCapture({
    required String sourceKind,
    required String text,
  }) async => dryRunPreview ?? const CaptureDryRunPreview();
  @override
  Future<List<ShortcutTemplate>> listShortcutTemplates() async => templates;
  @override
  Future<ShortcutEventsResult> submitShortcutEvents(
    List<ShortcutEvent> events,
  ) async => eventsResult ?? ShortcutEventsResult(applied: events.length);
  @override
  Future<FinanceAccount> createAccount({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  }) async {
    if (accounts.isEmpty) throw const FinanceFailure('no account');
    return accounts.first;
  }
}

class _FakeHost implements FinanceCaptureHost {
  @override
  Future<String> registerAppIntents() async => 'ok';
  @override
  Future<List<String>> fetchPendingShortcutEvents() async => const [];
  @override
  Future<String> exportShortcutTemplateUrl(String type) async =>
      'file:///tmp/$type.json';
  @override
  Future<String> shareShortcutTemplate(String type) async => '$type.json';
}

ExactDecimal _dec(String raw) => ExactDecimal.parse(raw);

FinanceAccount _account({
  String id = 'acc-vf',
  String name = 'Vodafone Cash',
  String accountType = 'wallet',
  String currency = 'EGP',
  String balance = '2500.00',
}) => FinanceAccount(
  id: id,
  name: name,
  accountType: accountType,
  currency: currency,
  balance: _dec(balance),
);

FinanceTransaction _tx({
  String id = 'tx-1',
  String accountId = 'acc-vf',
  String direction = 'debit',
  String amount = '185.00',
  String currency = 'EGP',
  DateTime? createdAt,
  TriageStatus triageStatus = TriageStatus.auto,
  String? counterparty,
  String? merchant = 'ZAYED COFFEE',
  IntentBucket? intentBucket = IntentBucket.lifestyleWant,
  bool impulseFlagged = false,
}) => FinanceTransaction(
  id: id,
  accountId: accountId,
  direction: direction,
  amount: _dec(amount),
  currency: currency,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 10),
  triageStatus: triageStatus,
  counterparty: counterparty,
  merchant: merchant,
  intentBucket: intentBucket,
  impulseFlagged: impulseFlagged,
);

TriageEntry _entry({bool flagged = false, bool needsReview = false}) =>
    TriageEntry(
      transaction: _tx(
        id: 'tx-pending',
        amount: needsReview ? '1,500.00' : '185.00',
        merchant: needsReview ? null : 'ZAYED COFFEE',
        counterparty: needsReview ? 'ahmed.ali@instapay' : null,
        intentBucket: needsReview ? null : IntentBucket.lifestyleWant,
        triageStatus: TriageStatus.pendingReview,
        impulseFlagged: flagged,
      ),
      walletLabel: needsReview ? null : 'CIB Card',
    );

final _now = DateTime.utc(2026, 12, 15);

FinanceDashboardPopulated _dashboard({String query = ''}) =>
    FinanceDashboardPopulated(
      accounts: [
        _account(),
        _account(
          id: 'acc-bank',
          name: 'CIB Current',
          accountType: 'bank',
          balance: '12000.00',
        ),
      ],
      transactions: [
        _tx(id: 't1'),
        _tx(
          id: 't2',
          merchant: 'Vodafone Cash',
          intentBucket: IntentBucket.essentialNeed,
          amount: '350.00',
          createdAt: DateTime.utc(2026, 12, 9),
        ),
        _tx(
          id: 't3',
          direction: 'credit',
          merchant: 'Studio retainer',
          intentBucket: IntentBucket.businessInvestment,
          amount: '4000.00',
          createdAt: DateTime.utc(2026, 12),
        ),
        _tx(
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
          amount: _dec('165.00'),
          currency: 'EGP',
          cadence: 'monthly',
          nextDueDate: '2026-12-16',
          hoursUntilDue: 20,
        ),
      ],
      query: query,
      now: _now,
    );

Future<void> _settle(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/task204b_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK204B_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK204B_B64 $name ${offset ~/ chunk} '
      '${encoded.substring(offset, end)}',
    );
  }
  print('TASK204B_B64_END $name');
}

Widget _app({
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
  overrides: overrides.cast(),
  child: RepaintBoundary(
    key: _rootKey,
    child: MaterialApp(
      theme: LifeOsTheme.build(brightness),
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  ),
);

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  int frames = 12,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: home,
      overrides: overrides,
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester, frames);
  await _capture(name);
}

List<Object> _triage(List<Object> overrides, FinanceTriageState state) => [
  ...overrides,
  financeTriageControllerProvider.overrideWith(() => _FixedTriage(state)),
];

List<Object> _dash(List<Object> overrides, FinanceDashboardState state) => [
  ...overrides,
  financeDashboardControllerProvider.overrideWith(
    () => _FixedDashboard(state),
  ),
];

List<Object> _wizard(List<Object> overrides, ShortcutsWizardState state) => [
  ...overrides,
  platformCapabilitiesProvider.overrideWithValue(
    const PlatformCapabilities(platform: TargetPlatform.iOS),
  ),
  shortcutsWizardControllerProvider.overrideWith(() => _FixedWizard(state)),
];

const _sheetHome = Scaffold(
  body: SafeArea(
    child: Align(
      alignment: AlignmentDirectional.bottomCenter,
      child: FinanceTriageSheet(),
    ),
  ),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('finance triage sheet: states + RTL (device pixels)', (
    tester,
  ) async {
    await _render(
      tester,
      name: 'triage-01-populated_dark_en',
      home: _sheetHome,
      overrides: _triage(
        const [],
        FinanceTriagePopulated(entries: [_entry()]),
      ),
    );
    await _render(
      tester,
      name: 'triage-02-flagged_light_en',
      home: _sheetHome,
      brightness: Brightness.light,
      overrides: _triage(
        const [],
        FinanceTriagePopulated(entries: [_entry(flagged: true)]),
      ),
    );
    await _render(
      tester,
      name: 'triage-03-needs-review_dark_rtl_ar',
      home: _sheetHome,
      locale: const Locale('ar'),
      overrides: _triage(
        const [],
        FinanceTriagePopulated(entries: [_entry(needsReview: true)]),
      ),
    );
    await _render(
      tester,
      name: 'triage-04-empty_dark_en',
      home: _sheetHome,
      overrides: _triage(const [], const FinanceTriageEmpty()),
    );
    await _render(
      tester,
      name: 'triage-05-error_dark_en',
      home: _sheetHome,
      overrides: _triage(const [], const FinanceTriageError()),
    );
    await _render(
      tester,
      name: 'triage-06-offline_dark_en',
      home: _sheetHome,
      overrides: _triage(
        const [],
        FinanceTriageOffline(entries: [_entry()]),
      ),
    );
  });

  testWidgets('finance dashboard: populated + states (device pixels)', (
    tester,
  ) async {
    await _render(
      tester,
      name: 'dashboard-01-populated_dark_en',
      home: const FinanceDeepViewScreen(),
      overrides: _dash(const [], _dashboard()),
    );
    await _render(
      tester,
      name: 'dashboard-02-search_light_en',
      home: const FinanceDeepViewScreen(),
      brightness: Brightness.light,
      overrides: _dash(const [], _dashboard(query: 'zayed')),
    );
    await _render(
      tester,
      name: 'dashboard-03-populated_dark_rtl_ar',
      home: const FinanceDeepViewScreen(),
      locale: const Locale('ar'),
      overrides: _dash(const [], _dashboard()),
    );
    await _render(
      tester,
      name: 'dashboard-04-empty_dark_en',
      home: const FinanceDeepViewScreen(),
      overrides: _dash(const [], const FinanceDashboardEmpty()),
    );
    await _render(
      tester,
      name: 'dashboard-05-error_light_en',
      home: const FinanceDeepViewScreen(),
      brightness: Brightness.light,
      overrides: _dash(const [], const FinanceDashboardError()),
    );
    await _render(
      tester,
      name: 'dashboard-06-offline_dark_en',
      home: const FinanceDeepViewScreen(),
      overrides: _dash(
        const [],
        FinanceDashboardOffline(
          accounts: _dashboard().accounts,
          transactions: _dashboard().transactions,
          alerts: _dashboard().alerts,
          now: _now,
        ),
      ),
    );
  });

  testWidgets('shortcuts wizard + sandbox (device pixels)', (tester) async {
    await _render(
      tester,
      name: 'wizard-01-sources_dark_en',
      home: const ShortcutsWizardScreen(),
      overrides: _wizard(const [], const ShortcutsWizardState()),
    );
    await _render(
      tester,
      name: 'wizard-02-step-light_light_en',
      home: const ShortcutsWizardScreen(),
      brightness: Brightness.light,
      overrides: _wizard(
        const [],
        const ShortcutsWizardState(
          selectedSource: 'vodafone_cash',
          step: WizardStep.automation,
        ),
      ),
    );
    await _render(
      tester,
      name: 'wizard-03-step_dark_rtl_ar',
      home: const ShortcutsWizardScreen(),
      locale: const Locale('ar'),
      overrides: _wizard(
        const [],
        const ShortcutsWizardState(
          selectedSource: 'vodafone_cash',
          step: WizardStep.automation,
        ),
      ),
    );
  });

  testWidgets('AC1 live sandbox: Arabic Vodafone Cash SMS parses on device', (
    tester,
  ) async {
    final gateway = _FakeGateway()
      ..accounts = [_account()]
      ..dryRunPreview = CaptureDryRunPreview(
        direction: 'debit',
        amount: _dec('350.00'),
        currency: 'EGP',
        merchant: 'Vodafone Cash',
        intentBucket: IntentBucket.essentialNeed,
      );
    final repo = CachedFinanceRepository(
      gateway: gateway,
      cache: _MemoryCache(),
      host: _FakeHost(),
    );
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: const ShortcutsWizardScreen(),
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(platform: TargetPlatform.iOS),
          ),
          financeRepositoryProvider.overrideWith((ref) async => repo),
        ],
        locale: const Locale('ar'),
      ),
    );
    await _settle(tester, 6);
    await tester.ensureVisible(find.text('فودافون كاش'));
    await tester.pump();
    await tester.tap(find.text('فودافون كاش'));
    await _settle(tester, 4);
    await tester.ensureVisible(find.text('المتابعة إلى المعاينة'));
    await tester.pump();
    await tester.tap(find.text('المتابعة إلى المعاينة'));
    await _settle(tester, 4);
    await tester.enterText(find.byType(TextField), _arabicVodafoneSms);
    await tester.pump();
    await tester.ensureVisible(find.text('تحليل الرسالة'));
    await tester.pump();
    await tester.tap(find.text('تحليل الرسالة'));
    await _settle(tester, 8);
    expect(find.text('350.00 EGP'), findsOneWidget);
    expect(find.text('احتياجات أساسية'), findsOneWidget);
    await tester.ensureVisible(find.text('احتياجات أساسية'));
    await tester.pump();
    await _settle(tester, 4);
    await _capture('sandbox-01-parsed_dark_rtl_ar');
  });
}
