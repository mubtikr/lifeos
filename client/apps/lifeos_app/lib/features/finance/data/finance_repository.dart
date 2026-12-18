/// Finance repository: online ledger with offline cache fallback, the
/// capture-backed Test SMS Sandbox, quick manual entry and the local triage
/// confirm seam (TASK-204B plan D2–D4, D12).
library;

import 'dart:convert';
import 'dart:math';

import 'package:lifeos_app/features/finance/data/finance_cache_store.dart';
import 'package:lifeos_app/features/finance/data/finance_capture_host.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_repository.g.dart';

/// A ledger snapshot, online or served from the encrypted cache.
class FinanceLedger {
  /// Creates a ledger snapshot.
  const FinanceLedger({
    required this.accounts,
    required this.transactions,
    required this.alerts,
    required this.offline,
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
}

/// A locally confirmed label waiting for the backend feedback route (F1).
class TriageConfirmation {
  /// Creates a confirmation record.
  const TriageConfirmation({required this.bucket, this.note});

  /// Rehydrates a cached confirmation.
  factory TriageConfirmation.fromJson(Map<String, Object?> json) {
    final bucket = IntentBucket.fromWire(json['bucket'] as String?);
    return TriageConfirmation(
      bucket: bucket ?? IntentBucket.essentialNeed,
      note: json['note'] as String?,
    );
  }

  /// Confirmed bucket.
  final IntentBucket bucket;

  /// Optional one-line note.
  final String? note;

  /// Cache form.
  Map<String, Object?> toJson() => {
    'bucket': bucket.wireValue,
    'note': note,
  };
}

/// The Finance repository contract consumed by the feature controllers.
abstract interface class FinanceRepository {
  /// Loads the ledger: online first, then the encrypted cache when offline.
  ///
  /// Throws [FinanceFailure] when neither the network nor a cache is
  /// available (the Error face).
  Future<FinanceLedger> loadLedger();

  /// Previews a pasted SMS through the no-write dry-run endpoint
  /// (`POST /finance/capture/dry-run`, T-P5-05 §4 / T-P5-07).
  Future<CaptureDryRunPreview> previewCapture(String rawText);

  /// Captures a natural-language quick-add expense (Doc 03 §4.2-8).
  Future<CaptureOutcome> quickAdd(String text);

  /// Persists a locally confirmed triage label (plan D4).
  Future<void> confirmIntent({
    required String transactionId,
    required IntentBucket bucket,
    String? note,
  });

  /// Whether a pending transaction id was confirmed locally.
  Future<Map<String, TriageConfirmation>> readConfirmations();

  /// Lists wallets (used to resolve the sandbox's parsed source wallet).
  Future<List<FinanceAccount>> listAccounts();

  /// Saves a new wallet through the contract API.
  Future<FinanceAccount> createWallet({
    required String name,
    required String accountType,
    required String currency,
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

  @override
  Future<FinanceLedger> loadLedger() async {
    try {
      final results = await Future.wait<Object>([
        gateway.listAccounts(),
        gateway.listTransactions(),
        gateway.listRecurringAlerts(),
      ]);
      final accounts = results[0] as List<FinanceAccount>;
      final transactions = results[1] as List<FinanceTransaction>;
      final alerts = results[2] as List<RecurringBillAlert>;
      await _writeCache(
        accountsKey: accounts,
        transactions: transactions,
        alerts: alerts,
      );
      return FinanceLedger(
        accounts: List.unmodifiable(accounts),
        transactions: await _applyConfirmations(transactions),
        alerts: List.unmodifiable(alerts),
        offline: false,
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
    return FinanceLedger(
      accounts: List.unmodifiable(accounts),
      transactions: await _applyConfirmations(transactions),
      alerts: List.unmodifiable(alerts),
      offline: true,
    );
  }

  @override
  Future<CaptureDryRunPreview> previewCapture(String rawText) =>
      gateway.dryRunCapture(sourceKind: 'sms', text: rawText);

  @override
  Future<CaptureOutcome> quickAdd(String text) {
    final unique = Random.secure().nextInt(1 << 32).toRadixString(16);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return gateway.captureQuickAdd(
      text: text,
      idempotencyKey: 'quickadd-$stamp-$unique',
    );
  }

  @override
  Future<void> confirmIntent({
    required String transactionId,
    required IntentBucket bucket,
    String? note,
  }) async {
    final confirmations = await _readConfirmationsMap();
    confirmations[transactionId] = TriageConfirmation(
      bucket: bucket,
      note: (note == null || note.trim().isEmpty) ? null : note.trim(),
    );
    await cache.write(
      _confirmationsKey,
      jsonEncode({
        for (final entry in confirmations.entries)
          entry.key: entry.value.toJson(),
      }),
    );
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
  }) => gateway.createAccount(
    name: name,
    accountType: accountType,
    currency: currency,
  );

  @override
  Future<String> registerAppIntents() => host.registerAppIntents();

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

  Future<List<FinanceTransaction>> _applyConfirmations(
    List<FinanceTransaction> transactions,
  ) async {
    final confirmations = await _readConfirmationsMap();
    if (confirmations.isEmpty) return transactions;
    return [
      for (final tx in transactions)
        if (confirmations[tx.id] case final confirmation?)
          tx.withConfirmation(confirmation.bucket, confirmation.note)
        else
          tx,
    ];
  }

  Future<void> _writeCache({
    required List<FinanceAccount> accountsKey,
    required List<FinanceTransaction> transactions,
    required List<RecurringBillAlert> alerts,
  }) async {
    await cache.write(
      _accountsKey,
      jsonEncode([for (final a in accountsKey) a.toJson()]),
    );
    await cache.write(
      _transactionsKey,
      jsonEncode([for (final t in transactions) t.toJson()]),
    );
    await cache.write(
      _alertsKey,
      jsonEncode([for (final a in alerts) a.toJson()]),
    );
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
