/// Finance Deep View dashboard state (TASK-204B plan D2, D7, D8, D10).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9).
library;

import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_dashboard_controller.g.dart';

/// One of the dashboard's five mandated faces.
sealed class FinanceDashboardState {
  const FinanceDashboardState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class FinanceDashboardLoading extends FinanceDashboardState {
  /// Creates the loading face.
  const FinanceDashboardLoading();
}

/// No wallets exist yet — purposeful guidance plus one primary CTA.
final class FinanceDashboardEmpty extends FinanceDashboardState {
  /// Creates the empty face.
  const FinanceDashboardEmpty();
}

/// The ledger could not be loaded and nothing was cached.
final class FinanceDashboardError extends FinanceDashboardState {
  /// Creates the error face.
  const FinanceDashboardError();
}

/// Shared data fields for the populated and offline faces.
sealed class FinanceDashboardData extends FinanceDashboardState {
  /// Creates the data face.
  const FinanceDashboardData({
    required this.accounts,
    required this.transactions,
    required this.alerts,
    required this.query,
    required this.now,
  });

  /// Wallet rows.
  final List<FinanceAccount> accounts;

  /// Full ledger snapshot.
  final List<FinanceTransaction> transactions;

  /// Upcoming recurring alerts.
  final List<RecurringBillAlert> alerts;

  /// Active search query.
  final String query;

  /// Reference instant for cashflow month and runway window.
  final DateTime now;

  /// Ledger filtered by [query] (client-side, plan D10).
  List<FinanceTransaction> get visibleTransactions =>
      searchTransactions(transactions, query);

  /// Five-bucket net-spend breakdown (plan D7).
  List<BucketTotal> get buckets => bucketBreakdown(transactions);

  /// Current month's cashflow (plan D8).
  MonthlyCashflow get cashflow => monthlyCashflow(transactions, now);

  /// Business runway estimate (plan D8).
  RunwaySummary get runway => businessRunway(accounts, transactions, now);

  /// Returns a copy with the search query replaced.
  FinanceDashboardData withQuery(String nextQuery);
}

/// The designed, online state.
final class FinanceDashboardPopulated extends FinanceDashboardData {
  /// Creates the populated face.
  const FinanceDashboardPopulated({
    required super.accounts,
    required super.transactions,
    required super.alerts,
    super.query = '',
    required super.now,
  });

  @override
  FinanceDashboardPopulated withQuery(String nextQuery) =>
      FinanceDashboardPopulated(
        accounts: accounts,
        transactions: transactions,
        alerts: alerts,
        query: nextQuery,
        now: now,
      );
}

/// Cached data is serving while the network is unavailable.
final class FinanceDashboardOffline extends FinanceDashboardData {
  /// Creates the offline face.
  const FinanceDashboardOffline({
    required super.accounts,
    required super.transactions,
    required super.alerts,
    super.query = '',
    required super.now,
  });

  @override
  FinanceDashboardOffline withQuery(String nextQuery) =>
      FinanceDashboardOffline(
        accounts: accounts,
        transactions: transactions,
        alerts: alerts,
        query: nextQuery,
        now: now,
      );
}

/// Loads and mutates the Finance Deep View.
@Riverpod(keepAlive: true)
class FinanceDashboardController extends _$FinanceDashboardController {
  @override
  Future<FinanceDashboardState> build() => _load();

  Future<FinanceDashboardState> _load() async {
    final repository = await ref.watch(financeRepositoryProvider.future);
    final now = DateTime.now().toUtc();
    try {
      final ledger = await repository.loadLedger();
      return _fromLedger(ledger, now);
    } on FinanceFailure {
      return const FinanceDashboardError();
    }
  }

  FinanceDashboardState _fromLedger(FinanceLedger ledger, DateTime now) {
    if (ledger.accounts.isEmpty && ledger.transactions.isEmpty) {
      return const FinanceDashboardEmpty();
    }
    if (ledger.offline) {
      return FinanceDashboardOffline(
        accounts: ledger.accounts,
        transactions: ledger.transactions,
        alerts: ledger.alerts,
        now: now,
      );
    }
    return FinanceDashboardPopulated(
      accounts: ledger.accounts,
      transactions: ledger.transactions,
      alerts: ledger.alerts,
      now: now,
    );
  }

  /// Re-loads the ledger from the repository.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Updates the client-side search query.
  void setQuery(String query) {
    final current = state.value;
    if (current is FinanceDashboardData) {
      state = AsyncData(current.withQuery(query));
    }
  }

  /// Creates a wallet and refreshes the dashboard; false on failure.
  Future<bool> addWallet({
    required String name,
    required String accountType,
    required String currency,
  }) async {
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      await repository.createWallet(
        name: name,
        accountType: accountType,
        currency: currency,
      );
      await refresh();
      return true;
    } on FinanceFailure {
      return false;
    } on Object {
      return false;
    }
  }

  /// Quick-adds a natural-language expense and refreshes; false on failure.
  Future<bool> quickAdd(String text) async {
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      await repository.quickAdd(text);
      await refresh();
      return true;
    } on FinanceFailure {
      return false;
    } on Object {
      return false;
    }
  }
}
