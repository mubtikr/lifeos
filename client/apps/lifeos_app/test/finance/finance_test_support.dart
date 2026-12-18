/// Shared fakes for the TASK-204B Finance suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:api_client/api.dart';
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

/// Exact decimal shorthand for fixtures.
ExactDecimal dec(String raw) => ExactDecimal.parse(raw);

/// In-memory [FinanceCache] for repository tests.
class MemoryFinanceCache implements FinanceCache {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String suffix) async => _values[suffix];

  @override
  Future<void> write(String suffix, String payload) async {
    _values[suffix] = payload;
  }
}

/// Builds a wallet fixture.
FinanceAccount sampleAccount({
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
  balance: dec(balance),
);

/// Builds a transaction fixture.
FinanceTransaction sampleTransaction({
  String id = 'tx-1',
  String accountId = 'acc-vf',
  String direction = 'debit',
  String amount = '350.00',
  String currency = 'EGP',
  DateTime? createdAt,
  TriageStatus triageStatus = TriageStatus.auto,
  String? counterparty,
  String? merchant,
  IntentBucket? intentBucket,
  String? egpEquivalent,
  String? transferPairId,
  bool impulseFlagged = false,
}) => FinanceTransaction(
  id: id,
  accountId: accountId,
  direction: direction,
  amount: dec(amount),
  currency: currency,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 10, 12),
  triageStatus: triageStatus,
  counterparty: counterparty,
  merchant: merchant,
  intentBucket: intentBucket,
  egpEquivalent: egpEquivalent == null ? null : dec(egpEquivalent),
  transferPairId: transferPairId,
  impulseFlagged: impulseFlagged,
);

/// Fake [FinanceGateway] with configurable canned responses and failures.
class FakeFinanceGateway implements FinanceGateway {
  List<FinanceAccount> accounts = [];
  List<FinanceTransaction> transactions = [];
  List<RecurringBillAlert> alerts = [];
  CaptureOutcome? captureOutcome;
  FinanceFailure? failure;
  FinanceFailure? dryRunFailure;
  FinanceFailure? templatesFailure;
  FinanceFailure? eventsFailure;
  CaptureDryRunPreview? dryRunPreview;
  List<ShortcutTemplate> templates = [];
  ShortcutEventsResult? eventsResult;
  final List<String> capturedKeys = [];
  final List<String> capturedTexts = [];
  final List<String> dryRunTexts = [];
  final List<String> dryRunSourceKinds = [];
  final List<List<ShortcutEvent>> submittedEvents = [];
  int listCalls = 0;
  int templateCalls = 0;

  @override
  Future<List<FinanceAccount>> listAccounts() async {
    _maybeFail();
    return accounts;
  }

  @override
  Future<List<FinanceTransaction>> listTransactions() async {
    _maybeFail();
    listCalls += 1;
    return transactions;
  }

  @override
  Future<List<RecurringBillAlert>> listRecurringAlerts() async {
    _maybeFail();
    return alerts;
  }

  @override
  Future<CaptureOutcome> captureSms({
    required String rawText,
    required String idempotencyKey,
  }) async {
    _maybeFail();
    capturedKeys.add(idempotencyKey);
    capturedTexts.add(rawText);
    return captureOutcome ??
        CaptureOutcome(
          transaction: sampleTransaction(
            id: 'tx-sms',
            merchant: 'Vodafone Cash',
            intentBucket: IntentBucket.essentialNeed,
          ),
          replayed: false,
        );
  }

  @override
  Future<CaptureOutcome> captureQuickAdd({
    required String text,
    required String idempotencyKey,
  }) async {
    _maybeFail();
    capturedKeys.add(idempotencyKey);
    capturedTexts.add(text);
    return captureOutcome ??
        CaptureOutcome(
          transaction: sampleTransaction(id: 'tx-quick'),
          replayed: false,
        );
  }

  @override
  Future<CaptureDryRunPreview> dryRunCapture({
    required String sourceKind,
    required String text,
  }) async {
    final pending = dryRunFailure ?? failure;
    if (pending != null) throw pending;
    dryRunSourceKinds.add(sourceKind);
    dryRunTexts.add(text);
    return dryRunPreview ??
        CaptureDryRunPreview(
          direction: 'debit',
          amount: dec('350.00'),
          currency: 'EGP',
          merchant: 'Vodafone Cash',
          intentBucket: IntentBucket.essentialNeed,
          triageStatus: TriageStatus.pendingReview,
          accountId: 'acc-vf',
          accountName: 'Vodafone Cash',
          institution: 'vodafone_cash',
          confidence: 0.92,
        );
  }

  @override
  Future<List<ShortcutTemplate>> listShortcutTemplates() async {
    final pending = templatesFailure ?? failure;
    if (pending != null) throw pending;
    templateCalls += 1;
    return templates;
  }

  @override
  Future<ShortcutEventsResult> submitShortcutEvents(
    List<ShortcutEvent> events,
  ) async {
    final pending = eventsFailure ?? failure;
    if (pending != null) throw pending;
    submittedEvents.add(List.of(events));
    return eventsResult ?? ShortcutEventsResult(applied: events.length);
  }

  @override
  Future<FinanceAccount> createAccount({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  }) async {
    _maybeFail();
    final created = sampleAccount(
      id: 'acc-new',
      name: name,
      accountType: accountType,
      currency: currency,
      balance: openingBalance ?? '0.00',
    );
    accounts = [...accounts, created];
    return created;
  }

  void _maybeFail() {
    final pending = failure;
    if (pending != null) throw pending;
  }
}

/// Fake [FinanceCaptureHost] for the wizard share + drain seam.
class FakeFinanceCaptureHost implements FinanceCaptureHost {
  String? returnedUrl;
  String? sharedTemplateName;
  List<String> pendingEvents = [];
  Exception? error;
  final List<String> exportedTypes = [];
  final List<String> sharedTypes = [];
  final List<String> requests = [];

  @override
  Future<String> registerAppIntents() async {
    requests.add('register');
    return 'ok';
  }

  @override
  Future<List<String>> fetchPendingShortcutEvents() async {
    requests.add('drain');
    return pendingEvents;
  }

  @override
  Future<String> exportShortcutTemplateUrl(String type) async {
    exportedTypes.add(type);
    final failure = error;
    if (failure != null) throw failure;
    return returnedUrl ?? 'file:///tmp/$type.json';
  }

  @override
  Future<String> shareShortcutTemplate(String type) async {
    sharedTypes.add(type);
    final failure = error;
    if (failure != null) throw failure;
    return sharedTemplateName ?? '$type.json';
  }
}

/// Builds a real repository over the fakes.
CachedFinanceRepository buildRepository({
  required FakeFinanceGateway gateway,
  required MemoryFinanceCache cache,
  required FakeFinanceCaptureHost host,
}) => CachedFinanceRepository(gateway: gateway, cache: cache, host: host);

/// Pins the dashboard controller to one state (goldens / widget tests).
class FixedFinanceDashboardController extends FinanceDashboardController {
  FixedFinanceDashboardController(this.value);

  final FinanceDashboardState value;

  @override
  Future<FinanceDashboardState> build() async => value;
}

/// Pins the triage controller to one state (goldens / widget tests).
class FixedFinanceTriageController extends FinanceTriageController {
  FixedFinanceTriageController(this.value);

  final FinanceTriageState value;

  @override
  Future<FinanceTriageState> build() async => value;
}

/// Pins the wizard controller to one state (goldens / widget tests).
class FixedShortcutsWizardController extends ShortcutsWizardController {
  FixedShortcutsWizardController(this.value);

  final ShortcutsWizardState value;

  @override
  ShortcutsWizardState build() => value;

  @override
  Future<void> ensureInitialized() async {}
}

/// DTO fixture for mapper smoke tests.
TransactionDto sampleTransactionDto({
  String id = 'tx-1',
  String merchant = 'ZAYED COFFEE',
  String? intentBucket = 'lifestyle_want',
  String triageStatus = 'pending_review',
  String amount = '185.00',
}) => TransactionDto(
  id: id,
  accountId: 'acc-vf',
  direction: 'debit',
  amount: amount,
  currency: 'EGP',
  createdAt: '2026-12-10T12:00:00Z',
  triageStatus: triageStatus,
  merchant: merchant,
  intentBucket: intentBucket,
);
