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
import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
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

  /// Visible snapshot for assertions.
  Map<String, String> get values => Map.unmodifiable(_values);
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
  String? note,
  String? accountName,
  String? primaryCategoryId,
  String? sourceKind,
  String? rawText,
  int? confidencePercent,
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
  note: note,
  accountName: accountName,
  primaryCategoryId: primaryCategoryId,
  sourceKind: sourceKind,
  rawText: rawText,
  confidencePercent: confidencePercent,
);

/// Builds a recurring schedule fixture.
RecurringSchedule sampleSchedule({
  String id = 'rec-1',
  String title = 'Netflix',
  String direction = 'bill',
  String amount = '165.00',
  String currency = 'EGP',
  String cadence = 'monthly',
  String anchorDate = '2026-12-01',
  String nextDueDate = '2026-12-12',
  int alertLeadHours = 72,
  bool active = true,
  String? accountId = 'acc-vf',
}) => RecurringSchedule(
  id: id,
  title: title,
  direction: direction,
  amount: dec(amount),
  currency: currency,
  cadence: cadence,
  anchorDate: anchorDate,
  nextDueDate: nextDueDate,
  alertLeadHours: alertLeadHours,
  active: active,
  accountId: accountId,
);

/// Builds a recurring bill alert fixture.
RecurringBillAlert sampleAlert({
  String id = 'rec-1',
  String title = 'Netflix',
  String direction = 'bill',
  String amount = '165.00',
  String currency = 'EGP',
  String cadence = 'monthly',
  String nextDueDate = '2026-12-12',
  int hoursUntilDue = 12,
  String? accountId = 'acc-vf',
}) => RecurringBillAlert(
  id: id,
  title: title,
  direction: direction,
  amount: dec(amount),
  currency: currency,
  cadence: cadence,
  nextDueDate: nextDueDate,
  hoursUntilDue: hoursUntilDue,
  accountId: accountId,
  alertLeadHours: 72,
);

/// Fake [FinanceGateway] with configurable canned responses and failures.
class FakeFinanceGateway implements FinanceGateway {
  List<FinanceAccount> accounts = [];
  List<FinanceTransaction> transactions = [];
  List<RecurringBillAlert> alerts = [];
  List<RecurringSchedule> recurring = [];
  FinanceSummary? summary;
  CaptureOutcome? captureOutcome;
  DryRunPreview? dryRunCapturePreview;
  FinanceFailure? failure;
  FinanceFailure? dryRunFailure;
  FinanceFailure? templatesFailure;
  FinanceFailure? eventsFailure;
  CaptureDryRunPreview? dryRunPreview;
  List<ShortcutTemplate> templates = [];
  ShortcutEventsResult? eventsResult;
  bool failAfterFirstWrite = false;
  final List<TransactionPage> searchPages = [];

  final List<String> capturedKeys = [];
  final List<String> capturedTexts = [];
  final List<String> dryRunTexts = [];
  final List<String> dryRunSourceKinds = [];
  final List<({String sourceKind, String text})> dryRunCalls = [];
  final List<List<ShortcutEvent>> submittedEvents = [];
  final List<Map<String, Object?>> createdAccountPayloads = [];
  final List<({String id, String? name, String? accountType, String? currency})>
  updatedAccounts = [];
  final List<String> deletedAccountIds = [];
  final List<
    ({String id, String actualBalance, String? note, String idempotencyKey})
  >
  reconciliations = [];
  final List<Map<String, Object?>> searchQueries = [];
  final List<Map<String, Object?>> createdTransactions = [];
  final List<
    ({
      String id,
      String? intentBucket,
      String? primaryCategoryId,
      String? merchant,
      String? counterparty,
      String? note,
      String? triageStatus,
    })
  >
  updatedTransactions = [];
  final List<String> deletedTransactionIds = [];
  final List<List<TriageConfirmItem>> bulkConfirms = [];
  final List<Map<String, Object?>> createdTransfers = [];
  final List<Map<String, Object?>> createdRecurring = [];
  final List<({String id, Map<String, Object?> fields})> updatedRecurring = [];
  final List<String> deletedRecurringIds = [];
  final List<({String id, Map<String, Object?> payload})> paidRecurring = [];
  int listCalls = 0;
  int templateCalls = 0;
  int searchCalls = 0;
  int recurringListCalls = 0;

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
  Future<List<RecurringSchedule>> listRecurring({bool? active}) async {
    _maybeFail();
    recurringListCalls += 1;
    if (active == null) return recurring;
    return recurring.where((s) => s.active == active).toList();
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
    dryRunCalls.add((sourceKind: sourceKind, text: text));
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
  Future<DryRunPreview> captureDryRun({
    required String sourceKind,
    required String text,
  }) async {
    final pending = dryRunFailure ?? failure;
    if (pending != null) throw pending;
    dryRunSourceKinds.add(sourceKind);
    dryRunTexts.add(text);
    dryRunCalls.add((sourceKind: sourceKind, text: text));
    return dryRunCapturePreview ??
        DryRunPreview(
          direction: 'debit',
          amount: dec('350.00'),
          currency: 'EGP',
          triageStatus: TriageStatus.confirmed,
          merchant: 'Vodafone Cash',
          intentBucket: IntentBucket.essentialNeed,
          accountId: 'acc-vf',
          accountName: 'Vodafone Cash',
          confidencePercent: 92,
          sourceKind: sourceKind,
          rawText: text,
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
    createdAccountPayloads.add({
      'name': name,
      'account_type': accountType,
      'currency': currency,
      if (openingBalance != null) 'opening_balance': openingBalance,
    });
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

  @override
  Future<FinanceAccount> updateAccount({
    required String id,
    String? name,
    String? accountType,
    String? currency,
  }) async {
    _maybeFail();
    updatedAccounts.add((
      id: id,
      name: name,
      accountType: accountType,
      currency: currency,
    ));
    final existing = accounts.where((a) => a.id == id).firstOrNull;
    final base = existing ?? sampleAccount(id: id, name: name ?? 'Wallet');
    final updated = base.copyWith(
      name: name,
      accountType: accountType,
      currency: currency,
    );
    accounts = [
      for (final a in accounts)
        if (a.id == id) updated else a,
    ];
    return updated;
  }

  @override
  Future<void> deleteAccount(String id) async {
    _maybeFail();
    deletedAccountIds.add(id);
    accounts = accounts.where((a) => a.id != id).toList();
  }

  @override
  Future<ReconcileOutcome> reconcileAccount({
    required String id,
    required String actualBalance,
    required String idempotencyKey,
    String? note,
  }) async {
    _maybeFail();
    reconciliations.add((
      id: id,
      actualBalance: actualBalance,
      note: note,
      idempotencyKey: idempotencyKey,
    ));
    final existing =
        accounts.where((a) => a.id == id).firstOrNull ??
        sampleAccount(id: id, balance: actualBalance);
    final updated = existing.copyWith(balance: dec(actualBalance));
    accounts = [
      for (final a in accounts)
        if (a.id == id) updated else a,
    ];
    return ReconcileOutcome(account: updated);
  }

  @override
  Future<TransactionPage> searchTransactions({
    String? q,
    String? cursor,
    int? limit,
    String? accountId,
    String? intentBucket,
    String? triageStatus,
    String? direction,
    String? from,
    String? to,
    String? categoryId,
  }) async {
    _maybeFail();
    searchCalls += 1;
    searchQueries.add({
      'q': q,
      'cursor': cursor,
      'limit': limit?.toString(),
      'account_id': accountId,
      'intent_bucket': intentBucket,
      'triage_status': triageStatus,
      'direction': direction,
      'from': from,
      'to': to,
      'category_id': categoryId,
    });
    final pages = searchPages;
    if (pages.isNotEmpty) return pages.removeAt(0);
    return TransactionPage(items: transactions);
  }

  @override
  Future<FinanceTransaction> createTransaction({
    required String accountId,
    required String direction,
    required String amount,
    required String currency,
    required String idempotencyKey,
    String? merchant,
    String? counterparty,
    String? intentBucket,
    String? primaryCategoryId,
    String? note,
    String? occurredAt,
  }) async {
    _maybeFail();
    createdTransactions.add({
      'account_id': accountId,
      'direction': direction,
      'amount': amount,
      'currency': currency,
      'merchant': merchant,
      'counterparty': counterparty,
      'intent_bucket': intentBucket,
      'primary_category_id': primaryCategoryId,
      'note': note,
      'occurred_at': occurredAt,
      'idempotency_key': idempotencyKey,
    });
    final created = sampleTransaction(
      id: 'tx-new-${createdTransactions.length}',
      accountId: accountId,
      direction: direction,
      amount: amount,
      currency: currency,
      merchant: merchant,
      counterparty: counterparty,
      intentBucket: IntentBucket.fromWire(intentBucket),
      note: note,
      triageStatus: IntentBucket.fromWire(intentBucket) == null
          ? TriageStatus.pendingReview
          : TriageStatus.confirmed,
    );
    transactions = [...transactions, created];
    return created;
  }

  @override
  Future<FinanceTransaction> updateTransaction(
    String id, {
    String? intentBucket,
    String? primaryCategoryId,
    String? merchant,
    String? counterparty,
    String? note,
    String? triageStatus,
  }) async {
    _maybeFail();
    updatedTransactions.add((
      id: id,
      intentBucket: intentBucket,
      primaryCategoryId: primaryCategoryId,
      merchant: merchant,
      counterparty: counterparty,
      note: note,
      triageStatus: triageStatus,
    ));
    final existing = transactions.where((t) => t.id == id).firstOrNull;
    final base = existing ?? sampleTransaction(id: id);
    final bucket = IntentBucket.fromWire(intentBucket);
    final status = TriageStatus.fromWire(triageStatus);
    final updated = base.copyWith(
      intentBucket: bucket,
      merchant: merchant,
      counterparty: counterparty,
      note: note,
      primaryCategoryId: primaryCategoryId,
      triageStatus: status,
      confirmedBucket: bucket,
    );
    if (existing == null) {
      transactions = [...transactions, updated];
    } else {
      transactions = [
        for (final t in transactions)
          if (t.id == id) updated else t,
      ];
    }
    return updated;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _maybeFail();
    deletedTransactionIds.add(id);
    transactions = transactions.where((t) => t.id != id).toList();
  }

  @override
  Future<TriageBulkResult> confirmTriage(
    List<TriageConfirmItem> items,
  ) async {
    _maybeFail();
    bulkConfirms.add(items);
    return TriageBulkResult(
      confirmed: [
        for (final item in items)
          sampleTransaction(
            id: item.transactionId,
            intentBucket: item.bucket,
            note: item.note,
            triageStatus: TriageStatus.confirmed,
          ),
      ],
      failed: const [],
    );
  }

  @override
  Future<TransferOutcome> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String amount,
    required String currency,
    required String idempotencyKey,
    String? note,
    String? occurredAt,
  }) async {
    _maybeFail();
    createdTransfers.add({
      'from_account_id': fromAccountId,
      'to_account_id': toAccountId,
      'amount': amount,
      'currency': currency,
      'note': note,
      'occurred_at': occurredAt,
      'idempotency_key': idempotencyKey,
    });
    final out = sampleTransaction(
      id: 'tx-transfer-out',
      accountId: fromAccountId,
      amount: amount,
      currency: currency,
      intentBucket: IntentBucket.internalTransfer,
      triageStatus: TriageStatus.confirmed,
    );
    final incoming = sampleTransaction(
      id: 'tx-transfer-in',
      accountId: toAccountId,
      direction: 'credit',
      amount: amount,
      currency: currency,
      intentBucket: IntentBucket.internalTransfer,
      triageStatus: TriageStatus.confirmed,
    );
    return TransferOutcome(outTransaction: out, inTransaction: incoming);
  }

  @override
  Future<RecurringSchedule> createRecurring({
    required String title,
    required String direction,
    required String amount,
    required String currency,
    required String cadence,
    required String nextDueDate,
    String? anchorDate,
    String? accountId,
    int? alertLeadHours,
  }) async {
    _maybeFail();
    final payload = {
      'title': title,
      'direction': direction,
      'amount': amount,
      'currency': currency,
      'cadence': cadence,
      'next_due_date': nextDueDate,
      'anchor_date': anchorDate,
      'account_id': accountId,
      'alert_lead_hours': alertLeadHours,
    };
    createdRecurring.add(payload);
    final created = sampleSchedule(
      id: 'rec-new-${createdRecurring.length}',
      title: title,
      direction: direction,
      amount: amount,
      currency: currency,
      cadence: cadence,
      anchorDate: anchorDate ?? nextDueDate,
      nextDueDate: nextDueDate,
      alertLeadHours: alertLeadHours ?? 72,
      accountId: accountId,
    );
    recurring = [...recurring, created];
    return created;
  }

  @override
  Future<RecurringSchedule> updateRecurring(
    String id, {
    String? title,
    String? direction,
    String? amount,
    String? currency,
    String? cadence,
    String? anchorDate,
    String? nextDueDate,
    String? accountId,
    int? alertLeadHours,
    bool? active,
  }) async {
    _maybeFail();
    updatedRecurring.add((
      id: id,
      fields: {
        'title': title,
        'direction': direction,
        'amount': amount,
        'currency': currency,
        'cadence': cadence,
        'anchor_date': anchorDate,
        'next_due_date': nextDueDate,
        'account_id': accountId,
        'alert_lead_hours': alertLeadHours,
        'active': active,
      },
    ));
    final existing =
        recurring.where((s) => s.id == id).firstOrNull ??
        sampleSchedule(id: id);
    final updated = RecurringSchedule(
      id: existing.id,
      title: title ?? existing.title,
      direction: direction ?? existing.direction,
      amount: amount == null ? existing.amount : dec(amount),
      currency: currency ?? existing.currency,
      cadence: cadence ?? existing.cadence,
      anchorDate: anchorDate ?? existing.anchorDate,
      nextDueDate: nextDueDate ?? existing.nextDueDate,
      alertLeadHours: alertLeadHours ?? existing.alertLeadHours,
      active: active ?? existing.active,
      accountId: accountId ?? existing.accountId,
    );
    recurring = [
      for (final s in recurring)
        if (s.id == id) updated else s,
    ];
    return updated;
  }

  @override
  Future<void> deleteRecurring(String id) async {
    _maybeFail();
    deletedRecurringIds.add(id);
    recurring = recurring.where((s) => s.id != id).toList();
  }

  @override
  Future<RecurringPayResult> payRecurring(
    String id, {
    required String idempotencyKey,
    String? accountId,
    String? amount,
    String? occurredAt,
    String? note,
  }) async {
    _maybeFail();
    paidRecurring.add((
      id: id,
      payload: {
        'account_id': accountId,
        'amount': amount,
        'occurred_at': occurredAt,
        'note': note,
        'idempotency_key': idempotencyKey,
      },
    ));
    final schedule =
        recurring.where((s) => s.id == id).firstOrNull ??
        sampleSchedule(id: id);
    final paidTransaction = sampleTransaction(
      id: 'tx-billpay-$id',
      accountId: accountId ?? schedule.accountId ?? 'acc-vf',
      amount: amount ?? schedule.amount.format(),
      currency: schedule.currency,
      merchant: schedule.title,
      intentBucket: IntentBucket.essentialNeed,
    );
    return RecurringPayResult(
      schedule: schedule,
      transaction: paidTransaction,
    );
  }

  @override
  Future<FinanceSummary?> fetchSummary({
    String? currency,
    String? month,
    int? runwayMonths,
  }) async {
    _maybeFail();
    return summary;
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
  accountName: 'Vodafone Cash',
  direction: 'debit',
  amount: amount,
  currency: 'EGP',
  createdAt: '2026-12-10T12:00:00Z',
  impulseFlag: false,
  source_: 'manual',
  triageStatus: triageStatus,
  updatedAt: '2026-12-10T12:00:00Z',
  merchant: merchant,
  intentBucket: intentBucket,
);
