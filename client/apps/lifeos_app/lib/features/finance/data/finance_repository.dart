/// Finance repository: online ledger with offline cache fallback, dry-run
/// sandbox parsing, manual entry, wallet mutations, server-backed triage
/// confirmation with an honest offline outbox, and recurring/summary seams.
library;

import 'dart:convert';
import 'dart:math';

import 'package:lifeos_app/features/finance/data/finance_cache_store.dart';
import 'package:lifeos_app/features/finance/data/finance_capture_host.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_repository.g.dart';

/// How a triage confirmation reached the backend.
enum TriageSync {
  /// The server accepted the confirmation.
  synced,

  /// The device is offline; the confirmation is queued in the local outbox.
  queuedOffline,
}

/// A ledger snapshot, online or served from the encrypted cache.
class FinanceLedger {
  /// Creates a ledger snapshot.
  const FinanceLedger({
    required this.accounts,
    required this.transactions,
    required this.alerts,
    required this.offline,
    this.recurring = const [],
    this.summary,
  });

  /// Wallet rows.
  final List<FinanceAccount> accounts;

  /// Ledger rows, newest first as the API returns them, with local
  /// confirmations applied.
  final List<FinanceTransaction> transactions;

  /// Upcoming recurring bill/income alerts.
  final List<RecurringBillAlert> alerts;

  /// True when the snapshot came from the Offline/Cached face.
  final bool offline;

  /// Full recurring schedules (tolerant; empty when unavailable).
  final List<RecurringSchedule> recurring;

  /// Server summary when the backend exposes it, else null (local fallback).
  final FinanceSummary? summary;
}

/// Cursor search/filter request for the ledger.
class TransactionQuery {
  /// Creates a ledger query.
  const TransactionQuery({
    this.q = '',
    this.cursor,
    this.limit,
    this.accountId,
    this.intentBucket,
    this.triageStatus,
    this.direction,
    this.from,
    this.to,
    this.categoryId,
  });

  /// Free-text search.
  final String q;

  /// Opaque pagination cursor.
  final String? cursor;

  /// Page size hint.
  final int? limit;

  /// Account filter.
  final String? accountId;

  /// Bucket filter wire value.
  final String? intentBucket;

  /// Triage status filter wire value.
  final String? triageStatus;

  /// `debit` / `credit` filter.
  final String? direction;

  /// Inclusive lower date bound (`YYYY-MM-DD`).
  final String? from;

  /// Inclusive upper date bound (`YYYY-MM-DD`).
  final String? to;

  /// Category filter.
  final String? categoryId;

  /// Copy positioned at [cursor].
  TransactionQuery nextPage(String cursor) => TransactionQuery(
    q: q,
    cursor: cursor,
    limit: limit,
    accountId: accountId,
    intentBucket: intentBucket,
    triageStatus: triageStatus,
    direction: direction,
    from: from,
    to: to,
    categoryId: categoryId,
  );

  /// True when any filter or query narrows the ledger.
  bool get isActive =>
      q.trim().isNotEmpty ||
      (accountId != null && accountId!.isNotEmpty) ||
      (intentBucket != null && intentBucket!.isNotEmpty) ||
      (triageStatus != null && triageStatus!.isNotEmpty) ||
      (direction != null && direction!.isNotEmpty) ||
      (from != null && from!.isNotEmpty) ||
      (to != null && to!.isNotEmpty) ||
      (categoryId != null && categoryId!.isNotEmpty);
}

/// A locally confirmed label waiting to sync to the backend.
class TriageConfirmation {
  /// Creates a confirmation record.
  const TriageConfirmation({
    required this.bucket,
    this.note,
    this.pendingSync = false,
  });

  /// Rehydrates a cached confirmation.
  factory TriageConfirmation.fromJson(Map<String, Object?> json) {
    final bucket = IntentBucket.fromWire(json['bucket'] as String?);
    return TriageConfirmation(
      bucket: bucket ?? IntentBucket.essentialNeed,
      note: json['note'] as String?,
      pendingSync: json['pending_sync'] as bool? ?? false,
    );
  }

  /// Confirmed bucket.
  final IntentBucket bucket;

  /// Optional one-line note.
  final String? note;

  /// True while the confirmation sits in the offline outbox.
  final bool pendingSync;

  /// Returns a copy with the sync flag replaced.
  TriageConfirmation withPendingSync(bool pending) => TriageConfirmation(
    bucket: bucket,
    note: note,
    pendingSync: pending,
  );

  /// Cache form.
  Map<String, Object?> toJson() => {
    'bucket': bucket.wireValue,
    'note': note,
    'pending_sync': pendingSync,
  };
}

/// The Finance repository contract consumed by the feature controllers.
abstract interface class FinanceRepository {
  /// Loads the ledger: online first, then the encrypted cache when offline.
  Future<FinanceLedger> loadLedger();

  /// Previews a pasted SMS through the no-write dry-run endpoint
  /// (`POST /finance/capture/dry-run`, T-P5-05 §4 / T-P5-07).
  Future<CaptureDryRunPreview> previewCapture(String rawText);

  /// Captures a pasted SMS through the real capture pipeline (legacy wizard
  /// sandbox; T-P5-07 owns migrating it to [dryRunCapture]).
  Future<CaptureOutcome> testParseSms(String rawText);

  /// Dry-run parse preview (`POST /finance/capture/dry-run`) — never writes.
  Future<DryRunPreview> dryRunCapture({
    required String sourceKind,
    required String text,
  });

  /// Captures a natural-language quick-add expense.
  Future<CaptureOutcome> quickAdd(String text);

  /// Persists and syncs a triage confirmation; offline queues it honestly.
  Future<TriageSync> confirmIntent({
    required String transactionId,
    required IntentBucket bucket,
    String? note,
  });

  /// Reverts a confirmation (undo) locally and best-effort on the server.
  Future<void> revertConfirmation(String transactionId);

  /// Persists a skip: hides the row from triage and best-effort PATCHes it.
  Future<TriageSync> skipIntent(String transactionId);

  /// Whether a pending transaction id was confirmed locally.
  Future<Map<String, TriageConfirmation>> readConfirmations();

  /// Lists wallets (used to resolve the sandbox's parsed source wallet).
  Future<List<FinanceAccount>> listAccounts();

  /// Saves a new wallet through the contract API.
  Future<FinanceAccount> createWallet({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  });

  /// Registers AppIntents metadata and the review notification category.
  Future<String> registerAppIntents();

  /// Opens the native share sheet for the bundled template of [type] and
  /// returns the shared file's name.
  Future<String> shareShortcutTemplate(String type);

  /// Fetches template metadata, falling back to the cached copy when offline.
  Future<List<ShortcutTemplate>> listShortcutTemplates();

  /// Drains queued native review actions to `POST /finance/shortcuts/events`
  /// through a persisted outbox so native-queue clears never lose an event.
  Future<ShortcutEventsResult> syncPendingShortcutEvents();

  /// Updates a wallet's editable fields.
  Future<FinanceAccount> updateWallet({
    required String id,
    String? name,
    String? accountType,
    String? currency,
  });

  /// Deletes a wallet (409 `account_has_transactions` surfaces as failure).
  Future<void> deleteWallet(String id);

  /// Reconciles a wallet against its real balance.
  Future<ReconcileOutcome> reconcileWallet({
    required String id,
    required String actualBalance,
    String? note,
  });

  /// Creates a structured manual transaction.
  Future<FinanceTransaction> createManualTransaction({
    required String accountId,
    required String direction,
    required String amount,
    required String currency,
    String? merchant,
    String? counterparty,
    String? intentBucket,
    String? primaryCategoryId,
    String? note,
    String? occurredAt,
  });

  /// Updates a transaction (category, party, note, status).
  Future<FinanceTransaction> updateTransaction(
    String id, {
    String? intentBucket,
    String? primaryCategoryId,
    String? merchant,
    String? counterparty,
    String? note,
    String? triageStatus,
  });

  /// Deletes a transaction (reverses the balance server-side).
  Future<void> deleteTransaction(String id);

  /// Cursor search/filter over the server ledger.
  Future<TransactionPage> searchTransactions(TransactionQuery query);

  /// Bulk triage confirmation (max 50 per call).
  Future<TriageBulkResult> confirmTriageBulk(List<TriageConfirmItem> items);

  /// Paired transfer.
  Future<TransferOutcome> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String amount,
    required String currency,
    String? note,
    String? occurredAt,
  });

  /// Lists active recurring schedules.
  Future<List<RecurringSchedule>> listRecurring();

  /// Creates a recurring schedule.
  Future<RecurringSchedule> createRecurring({
    required String title,
    required String direction,
    required String amount,
    required String currency,
    required String cadence,
    required String nextDueDate,
    String? accountId,
    int? alertLeadHours,
  });

  /// Updates a recurring schedule.
  Future<RecurringSchedule> updateRecurring(
    String id, {
    String? title,
    String? direction,
    String? amount,
    String? currency,
    String? cadence,
    String? nextDueDate,
    String? accountId,
    int? alertLeadHours,
    bool? active,
  });

  /// Deletes a recurring schedule.
  Future<void> deleteRecurring(String id);

  /// Marks a recurring schedule paid (creates the ledger row server-side).
  Future<RecurringPayResult> payRecurring(
    String id, {
    String? accountId,
    String? amount,
  });

  /// Server summary when available (null → local analytics fallback).
  Future<FinanceSummary?> loadSummary();

  /// Returns the bundled shortcut template URL for [type] (1-tap download).
  Future<String> exportShortcutTemplateUrl(String type);

  /// Drains queued native review actions (TASK-204A D10 consumer contract).
  Future<List<String>> drainPendingShortcutEvents();

  /// Forwards drained native review actions to the server (best effort).
  Future<int> forwardShortcutEvents(List<String> rawEvents);
}

/// Default repository implementation.
class CachedFinanceRepository implements FinanceRepository {
  /// Creates the repository.
  CachedFinanceRepository({
    required this.gateway,
    required this.cache,
    required this.host,
  });

  /// Finance API gateway.
  final FinanceGateway gateway;

  /// Encrypted offline cache port.
  final FinanceCache cache;

  /// Native capture host seam.
  final FinanceCaptureHost host;

  static const _transactionsKey = 'transactions';
  static const _accountsKey = 'accounts';
  static const _alertsKey = 'alerts';
  static const _confirmationsKey = 'confirmations';
  static const _templatesKey = 'shortcut_templates';
  static const _outboxKey = 'shortcut_events_outbox';
  static const _skipsKey = 'skips';
  static const _recurringKey = 'recurring';
  static const _summaryKey = 'summary';

  String _uniqueKey(String prefix) {
    final unique = Random.secure().nextInt(1 << 32).toRadixString(16);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return '$prefix-$stamp-$unique';
  }

  Future<List<T>> _optional<T>(Future<List<T>> Function() call) async {
    try {
      return await call();
    } on FinanceFailure {
      return const [];
    }
  }

  @override
  Future<FinanceLedger> loadLedger() async {
    try {
      await _flushOutbox();
      final required = await Future.wait<Object>([
        gateway.listAccounts(),
        gateway.listTransactions(),
      ]);
      final accounts = required[0] as List<FinanceAccount>;
      final transactions = required[1] as List<FinanceTransaction>;
      final alerts = await _optional(gateway.listRecurringAlerts);
      final recurring = await _optional(gateway.listRecurring);
      FinanceSummary? summary;
      try {
        summary = await gateway.fetchSummary();
      } on FinanceFailure {
        summary = null;
      }
      await _writeCache(
        accounts: accounts,
        transactions: transactions,
        alerts: alerts,
        recurring: recurring,
        summary: summary,
      );
      return FinanceLedger(
        accounts: List.unmodifiable(accounts),
        transactions: await _applyLocalState(transactions),
        alerts: List.unmodifiable(alerts),
        offline: false,
        recurring: List.unmodifiable(recurring),
        summary: summary,
      );
    } on FinanceFailure {
      return _cachedLedger();
    }
  }

  Future<FinanceLedger> _cachedLedger() async {
    final accounts = await _readAccounts();
    final transactions = await _readTransactions();
    final alerts = await _readAlerts();
    if (accounts.isEmpty && transactions.isEmpty && alerts.isEmpty) {
      throw const FinanceFailure('no network and no cached ledger');
    }
    final rawSummary = await cache.read(_summaryKey);
    FinanceSummary? summary;
    if (rawSummary != null && rawSummary.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSummary);
        if (decoded is Map) {
          summary = FinanceSummary.fromJson(decoded.cast<String, Object?>());
        }
      } on FormatException {
        summary = null;
      }
    }
    return FinanceLedger(
      accounts: List.unmodifiable(accounts),
      transactions: await _applyLocalState(transactions),
      alerts: List.unmodifiable(alerts),
      offline: true,
      recurring: List.unmodifiable(await _readRecurring()),
      summary: summary,
    );
  }

  @override
  Future<CaptureDryRunPreview> previewCapture(String rawText) =>
      gateway.dryRunCapture(sourceKind: 'sms', text: rawText);

  Future<void> _flushOutbox() async {
    final confirmations = await _readConfirmationsMap();
    var dirty = false;
    for (final entry in confirmations.entries.toList()) {
      if (!entry.value.pendingSync) continue;
      try {
        await gateway.updateTransaction(
          entry.key,
          intentBucket: entry.value.bucket.wireValue,
          note: entry.value.note,
        );
        confirmations[entry.key] = entry.value.withPendingSync(false);
        dirty = true;
      } on FinanceFailure catch (failure) {
        if (failure.kind == FinanceFailureKind.offline) break;
        // Server rejected the queued label; drop it so stale overlays do not
        // masquerade as confirmed.
        confirmations.remove(entry.key);
        dirty = true;
      }
    }
    if (dirty) await _writeConfirmations(confirmations);

    final skips = await _readSkips();
    if (skips.isEmpty) return;
    final remaining = <String>[];
    for (final id in skips) {
      try {
        await gateway.updateTransaction(
          id,
          triageStatus: TriageStatus.auto.wireValue,
        );
      } on FinanceFailure catch (failure) {
        if (failure.kind == FinanceFailureKind.offline) {
          remaining.add(id);
        }
      }
    }
    if (remaining.length != skips.length) {
      await _writeSkips(remaining);
    }
  }

  /// Sandbox parsing is strictly dry-run: it calls the server dry-run
  /// endpoint and never persists a transaction or replays an idempotency key.
  @override
  Future<CaptureOutcome> testParseSms(String rawText) async {
    final preview = await gateway.captureDryRun(
      sourceKind: 'sms',
      text: rawText,
    );
    if (!preview.isUsable) {
      throw const FinanceFailure(
        'dry-run preview could not parse the message',
        code: 'unparseable_sms',
      );
    }
    final synthetic = FinanceTransaction(
      id: 'dry-run',
      accountId: preview.accountId ?? '',
      direction: preview.direction,
      amount: preview.amount,
      currency: preview.currency,
      createdAt: DateTime.now().toUtc(),
      triageStatus: preview.triageStatus,
      counterparty: preview.counterparty,
      merchant: preview.merchant,
      intentBucket: preview.intentBucket,
      accountName: preview.accountName,
      sourceKind: preview.sourceKind ?? 'sms',
      rawText: preview.rawText ?? rawText,
      confidencePercent: preview.confidencePercent,
    );
    return CaptureOutcome(transaction: synthetic, replayed: false);
  }

  @override
  Future<DryRunPreview> dryRunCapture({
    required String sourceKind,
    required String text,
  }) => gateway.captureDryRun(sourceKind: sourceKind, text: text);

  @override
  Future<CaptureOutcome> quickAdd(String text) => gateway.captureQuickAdd(
    text: text,
    idempotencyKey: _uniqueKey('quickadd'),
  );

  @override
  Future<TriageSync> confirmIntent({
    required String transactionId,
    required IntentBucket bucket,
    String? note,
  }) async {
    final trimmed = (note == null || note.trim().isEmpty) ? null : note.trim();
    final confirmations = await _readConfirmationsMap();
    final previous = confirmations[transactionId];
    confirmations[transactionId] = TriageConfirmation(
      bucket: bucket,
      note: trimmed,
      pendingSync: true,
    );
    await _writeConfirmations(confirmations);
    try {
      await gateway.updateTransaction(
        transactionId,
        intentBucket: bucket.wireValue,
        note: trimmed,
      );
    } on FinanceFailure catch (failure) {
      if (failure.kind == FinanceFailureKind.offline) {
        return TriageSync.queuedOffline;
      }
      if (previous == null) {
        confirmations.remove(transactionId);
      } else {
        confirmations[transactionId] = previous;
      }
      await _writeConfirmations(confirmations);
      rethrow;
    }
    confirmations[transactionId] = TriageConfirmation(
      bucket: bucket,
      note: trimmed,
    );
    await _writeConfirmations(confirmations);
    return TriageSync.synced;
  }

  @override
  Future<void> revertConfirmation(String transactionId) async {
    final confirmations = await _readConfirmationsMap();
    if (confirmations.remove(transactionId) != null) {
      await _writeConfirmations(confirmations);
    }
    try {
      await gateway.updateTransaction(
        transactionId,
        triageStatus: TriageStatus.pendingReview.wireValue,
      );
    } on FinanceFailure {
      // Best effort: the local overlay is already reverted; a later refresh
      // reconciles with server state.
    }
  }

  @override
  Future<TriageSync> skipIntent(String transactionId) async {
    final skips = await _readSkips();
    if (!skips.contains(transactionId)) {
      await _writeSkips([...skips, transactionId]);
    }
    try {
      await gateway.updateTransaction(
        transactionId,
        triageStatus: TriageStatus.auto.wireValue,
      );
      final refreshed = await _readSkips();
      if (refreshed.contains(transactionId)) {
        await _writeSkips([
          for (final id in refreshed)
            if (id != transactionId) id,
        ]);
      }
      return TriageSync.synced;
    } on FinanceFailure catch (failure) {
      if (failure.kind == FinanceFailureKind.offline) {
        return TriageSync.queuedOffline;
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, TriageConfirmation>> readConfirmations() =>
      _readConfirmationsMap();

  @override
  Future<List<FinanceAccount>> listAccounts() => gateway.listAccounts();

  @override
  Future<FinanceAccount> createWallet({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  }) => gateway.createAccount(
    name: name,
    accountType: accountType,
    currency: currency,
    openingBalance: openingBalance,
  );

  @override
  @override
  Future<String> registerAppIntents() => host.registerAppIntents();

  @override
  Future<FinanceAccount> updateWallet({
    required String id,
    String? name,
    String? accountType,
    String? currency,
  }) => gateway.updateAccount(
    id: id,
    name: name,
    accountType: accountType,
    currency: currency,
  );

  @override
  Future<void> deleteWallet(String id) => gateway.deleteAccount(id);

  @override
  Future<ReconcileOutcome> reconcileWallet({
    required String id,
    required String actualBalance,
    String? note,
  }) => gateway.reconcileAccount(
    id: id,
    actualBalance: actualBalance,
    note: note,
    idempotencyKey: _uniqueKey('reconcile'),
  );

  @override
  Future<FinanceTransaction> createManualTransaction({
    required String accountId,
    required String direction,
    required String amount,
    required String currency,
    String? merchant,
    String? counterparty,
    String? intentBucket,
    String? primaryCategoryId,
    String? note,
    String? occurredAt,
  }) => gateway.createTransaction(
    accountId: accountId,
    direction: direction,
    amount: amount,
    currency: currency,
    merchant: merchant,
    counterparty: counterparty,
    intentBucket: intentBucket,
    primaryCategoryId: primaryCategoryId,
    note: note,
    occurredAt: occurredAt,
    idempotencyKey: _uniqueKey('manual'),
  );

  @override
  Future<FinanceTransaction> updateTransaction(
    String id, {
    String? intentBucket,
    String? primaryCategoryId,
    String? merchant,
    String? counterparty,
    String? note,
    String? triageStatus,
  }) => gateway.updateTransaction(
    id,
    intentBucket: intentBucket,
    primaryCategoryId: primaryCategoryId,
    merchant: merchant,
    counterparty: counterparty,
    note: note,
    triageStatus: triageStatus,
  );

  @override
  Future<void> deleteTransaction(String id) => gateway.deleteTransaction(id);

  @override
  Future<TransactionPage> searchTransactions(TransactionQuery query) async {
    final page = await gateway.searchTransactions(
      q: query.q,
      cursor: query.cursor,
      limit: query.limit,
      accountId: query.accountId,
      intentBucket: query.intentBucket,
      triageStatus: query.triageStatus,
      direction: query.direction,
      from: query.from,
      to: query.to,
      categoryId: query.categoryId,
    );
    return TransactionPage(
      items: await _applyLocalState(page.items),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<TriageBulkResult> confirmTriageBulk(
    List<TriageConfirmItem> items,
  ) async {
    if (items.isEmpty) {
      return const TriageBulkResult(confirmed: [], failed: []);
    }
    final result = await gateway.confirmTriage(items);
    if (result.confirmed.isNotEmpty) {
      final confirmations = await _readConfirmationsMap();
      for (final tx in result.confirmed) {
        TriageConfirmItem? chosen;
        for (final item in items) {
          if (item.transactionId == tx.id) {
            chosen = item;
            break;
          }
        }
        if (chosen == null) continue;
        confirmations[tx.id] = TriageConfirmation(
          bucket: tx.effectiveBucket ?? chosen.bucket,
          note: tx.note ?? chosen.note,
        );
      }
      await _writeConfirmations(confirmations);
    }
    return result;
  }

  @override
  Future<TransferOutcome> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String amount,
    required String currency,
    String? note,
    String? occurredAt,
  }) => gateway.createTransfer(
    fromAccountId: fromAccountId,
    toAccountId: toAccountId,
    amount: amount,
    currency: currency,
    note: note,
    occurredAt: occurredAt,
    idempotencyKey: _uniqueKey('transfer'),
  );

  @override
  Future<List<RecurringSchedule>> listRecurring() async {
    try {
      final remote = await gateway.listRecurring();
      await cache.write(
        _recurringKey,
        jsonEncode([for (final schedule in remote) schedule.toJson()]),
      );
      return remote;
    } on FinanceFailure {
      return _readRecurring();
    }
  }

  @override
  Future<RecurringSchedule> createRecurring({
    required String title,
    required String direction,
    required String amount,
    required String currency,
    required String cadence,
    required String nextDueDate,
    String? accountId,
    int? alertLeadHours,
  }) => gateway.createRecurring(
    title: title,
    direction: direction,
    amount: amount,
    currency: currency,
    cadence: cadence,
    nextDueDate: nextDueDate,
    anchorDate: nextDueDate,
    accountId: accountId,
    alertLeadHours: alertLeadHours,
  );

  @override
  Future<RecurringSchedule> updateRecurring(
    String id, {
    String? title,
    String? direction,
    String? amount,
    String? currency,
    String? cadence,
    String? nextDueDate,
    String? accountId,
    int? alertLeadHours,
    bool? active,
  }) => gateway.updateRecurring(
    id,
    title: title,
    direction: direction,
    amount: amount,
    currency: currency,
    cadence: cadence,
    nextDueDate: nextDueDate,
    accountId: accountId,
    alertLeadHours: alertLeadHours,
    active: active,
  );

  @override
  Future<void> deleteRecurring(String id) => gateway.deleteRecurring(id);

  @override
  Future<RecurringPayResult> payRecurring(
    String id, {
    String? accountId,
    String? amount,
  }) => gateway.payRecurring(
    id,
    accountId: accountId,
    amount: amount,
    occurredAt: DateTime.now().toUtc().toIso8601String(),
    idempotencyKey: _uniqueKey('billpay'),
  );

  @override
  Future<FinanceSummary?> loadSummary() async {
    try {
      return await gateway.fetchSummary();
    } on FinanceFailure {
      return null;
    }
  }

  @override
  Future<String> exportShortcutTemplateUrl(String type) =>
      host.exportShortcutTemplateUrl(type);

  @override
  Future<String> shareShortcutTemplate(String type) =>
      host.shareShortcutTemplate(type);

  @override
  Future<List<ShortcutTemplate>> listShortcutTemplates() async {
    try {
      final templates = await gateway.listShortcutTemplates();
      if (templates.isNotEmpty) {
        await cache.write(
          _templatesKey,
          jsonEncode([for (final template in templates) template.toJson()]),
        );
      }
      return List.unmodifiable(templates);
    } on FinanceFailure {
      final cached = await _readCachedTemplates();
      if (cached.isNotEmpty) return List.unmodifiable(cached);
      rethrow;
    }
  }

  @override
  Future<ShortcutEventsResult> syncPendingShortcutEvents() async {
    final outbox = await _readOutbox();
    final merged = <String, ShortcutEvent>{
      for (final event in outbox) event.clientEventId: event,
    };
    try {
      final nativeRecords = await host.fetchPendingShortcutEvents();
      for (final record in nativeRecords) {
        final event = ShortcutEvent.tryParseRecord(record);
        if (event != null) merged[event.clientEventId] = event;
      }
    } on Object {
      // No native host on this platform: still flush a persisted outbox.
    }
    final events = merged.values.toList(growable: false);
    if (events.isEmpty) {
      if (outbox.isNotEmpty) await cache.write(_outboxKey, '[]');
      return ShortcutEventsResult.empty;
    }
    // The native queue clears its events before returning them; persist the
    // merged outbox first so a failed POST never drops a review action.
    await cache.write(
      _outboxKey,
      jsonEncode([for (final event in events) event.toJson()]),
    );
    final result = await gateway.submitShortcutEvents(events);
    await cache.write(_outboxKey, '[]');
    return result;
  }

  Future<List<ShortcutTemplate>> _readCachedTemplates() async {
    final raw = await cache.read(_templatesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final templates = <ShortcutTemplate>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final parsed = ShortcutTemplate.tryFromJson(
          item.cast<String, Object?>(),
        );
        if (parsed != null) templates.add(parsed);
      }
      return templates;
    } on FormatException {
      return const [];
    }
  }

  Future<List<ShortcutEvent>> _readOutbox() async {
    final raw = await cache.read(_outboxKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final events = <ShortcutEvent>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final parsed = ShortcutEvent.tryFromJson(
          item.cast<String, Object?>(),
        );
        if (parsed != null) events.add(parsed);
      }
      return events;
    } on FormatException {
      return const [];
    }
  }

  @override
  Future<List<String>> drainPendingShortcutEvents() =>
      host.fetchPendingShortcutEvents();

  @override
  Future<int> forwardShortcutEvents(List<String> rawEvents) async {
    if (rawEvents.isEmpty) return 0;
    final events = <ShortcutEvent>[];
    for (final raw in rawEvents) {
      final event = ShortcutEvent.tryParseRecord(raw);
      if (event != null) events.add(event);
    }
    if (events.isEmpty) return 0;
    try {
      await gateway.submitShortcutEvents(events);
      return events.length;
    } on FinanceFailure {
      return 0;
    }
  }

  Future<Map<String, TriageConfirmation>> _readConfirmationsMap() async {
    final raw = await cache.read(_confirmationsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, TriageConfirmation>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map) {
          result['${entry.key}'] = TriageConfirmation.fromJson(
            value.cast<String, Object?>(),
          );
        }
      }
      return result;
    } on FormatException {
      return {};
    }
  }

  Future<void> _writeConfirmations(
    Map<String, TriageConfirmation> confirmations,
  ) => cache.write(
    _confirmationsKey,
    jsonEncode({
      for (final entry in confirmations.entries)
        entry.key: entry.value.toJson(),
    }),
  );

  Future<List<String>> _readSkips() async {
    final raw = await cache.read(_skipsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [
        for (final item in decoded)
          if (item is String) item,
      ];
    } on FormatException {
      return [];
    }
  }

  Future<void> _writeSkips(List<String> skips) =>
      cache.write(_skipsKey, jsonEncode(skips));

  Future<List<FinanceTransaction>> _applyLocalState(
    List<FinanceTransaction> transactions,
  ) async {
    final confirmations = await _readConfirmationsMap();
    final skips = (await _readSkips()).toSet();
    if (confirmations.isEmpty && skips.isEmpty) return transactions;
    return [
      for (final tx in transactions)
        if (confirmations[tx.id] case final confirmation?)
          tx.withConfirmation(confirmation.bucket, confirmation.note)
        else if (skips.contains(tx.id) &&
            tx.triageStatus == TriageStatus.pendingReview)
          tx.copyWith(triageStatus: TriageStatus.auto)
        else
          tx,
    ];
  }

  Future<void> _writeCache({
    required List<FinanceAccount> accounts,
    required List<FinanceTransaction> transactions,
    required List<RecurringBillAlert> alerts,
    required List<RecurringSchedule> recurring,
    required FinanceSummary? summary,
  }) async {
    await cache.write(
      _accountsKey,
      jsonEncode([for (final a in accounts) a.toJson()]),
    );
    await cache.write(
      _transactionsKey,
      jsonEncode([for (final t in transactions) t.toJson()]),
    );
    await cache.write(
      _alertsKey,
      jsonEncode([for (final a in alerts) a.toJson()]),
    );
    await cache.write(
      _recurringKey,
      jsonEncode([for (final s in recurring) s.toJson()]),
    );
    if (summary != null) {
      await cache.write(
        _summaryKey,
        jsonEncode({
          'currency': summary.currency,
          'total_balance': summary.totalBalance.toStorageString(),
          'balances_by_currency': [
            for (final entry in summary.balancesByCurrency.entries)
              {'currency': entry.key, 'balance': entry.value.toStorageString()},
          ],
          'month': {
            'income': summary.month.income.toStorageString(),
            'expense': summary.month.expense.toStorageString(),
          },
          'bucket_totals': [
            for (final bucket in summary.buckets)
              {
                'bucket': bucket.bucket.wireValue,
                'total': bucket.total.toStorageString(),
                'share_bps': bucket.shareTenths * 10,
              },
          ],
          'runway': {
            'months_tenths': summary.runway.monthsTenths,
            'liquid_reserves': summary.runway.liquidReserves.toStorageString(),
            'monthly_overhead': summary.runway.monthlyOverhead
                .toStorageString(),
            'window_months': summary.runway.windowMonths,
            'has_overhead': summary.runway.hasOverhead,
          },
          'pending_triage_count': summary.pendingTriageCount,
          'bills_due_count': summary.billsDueCount,
        }),
      );
    }
  }

  Future<List<FinanceAccount>> _readAccounts() async {
    final raw = await cache.read(_accountsKey);
    return _decodeList(raw, FinanceAccount.fromJson);
  }

  Future<List<FinanceTransaction>> _readTransactions() async {
    final raw = await cache.read(_transactionsKey);
    return _decodeList(raw, FinanceTransaction.fromJson);
  }

  Future<List<RecurringBillAlert>> _readAlerts() async {
    final raw = await cache.read(_alertsKey);
    return _decodeList(raw, RecurringBillAlert.fromJson);
  }

  Future<List<RecurringSchedule>> _readRecurring() async {
    final raw = await cache.read(_recurringKey);
    return _decodeList(raw, RecurringSchedule.fromJson);
  }

  List<T> _decodeList<T>(String? raw, T Function(Map<String, Object?>) map) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) map(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return const [];
    }
  }
}

/// Application-wide finance repository.
@Riverpod(keepAlive: true)
Future<FinanceRepository> financeRepository(Ref ref) async {
  final cache = await ref.watch(financeCacheStoreProvider.future);
  return CachedFinanceRepository(
    gateway: ref.watch(financeGatewayProvider),
    cache: cache,
    host: ref.watch(financeCaptureHostProvider),
  );
}
