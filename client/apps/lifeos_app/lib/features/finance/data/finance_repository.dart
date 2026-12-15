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
import 'package:lifeos_app/features/finance/domain/sandbox_idempotency_key.dart';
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

  /// Captures a pasted SMS through the real capture pipeline (plan D3).
  Future<CaptureOutcome> testParseSms(String rawText);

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

  /// Returns the bundled shortcut template URL for [type] (1-tap download).
  Future<String> exportShortcutTemplateUrl(String type);

  /// Drains queued native review actions (TASK-204A D10 consumer contract).
  Future<List<String>> drainPendingShortcutEvents();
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
  Future<CaptureOutcome> testParseSms(String rawText) {
    final key = sandboxIdempotencyKey(rawText);
    return gateway.captureSms(rawText: rawText, idempotencyKey: key);
  }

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
  Future<String> exportShortcutTemplateUrl(String type) =>
      host.exportShortcutTemplateUrl(type);

  @override
  Future<List<String>> drainPendingShortcutEvents() =>
      host.fetchPendingShortcutEvents();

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
