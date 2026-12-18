/// Finance Deep View dashboard state (T-P5-02, T-W2-01, T-W2-02).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9).
library;

import 'dart:async';

import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';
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
    this.summary,
    this.recurring = const [],
    this.selectedAccountId,
    this.selectedBucket,
    this.onlyNeedsReview = false,
    this.fromDate,
    this.toDate,
    this.serverResults,
    this.nextCursor,
    this.searching = false,
    this.loadingMore = false,
    this.searchOffline = false,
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

  /// Server summary when available; null falls back to local exact analytics.
  final FinanceSummary? summary;

  /// Full recurring schedules when available.
  final List<RecurringSchedule> recurring;

  /// Selected account filter (null = all accounts).
  final String? selectedAccountId;

  /// Selected bucket filter (null = all buckets).
  final IntentBucket? selectedBucket;

  /// Whether only rows awaiting review are shown.
  final bool onlyNeedsReview;

  /// Inclusive lower date filter.
  final DateTime? fromDate;

  /// Inclusive upper date filter.
  final DateTime? toDate;

  /// Server cursor page results; null means local filtering is active.
  final List<FinanceTransaction>? serverResults;

  /// Cursor for the next server page.
  final String? nextCursor;

  /// True while a debounced server search is in flight.
  final bool searching;

  /// True while the next page loads.
  final bool loadingMore;

  /// True when the last server search failed and local filtering is serving.
  final bool searchOffline;

  /// Display currency used by analytics and amounts.
  String get activeCurrency {
    final fromSummary = summary?.currency;
    if (fromSummary != null && fromSummary.isNotEmpty) return fromSummary;
    if (accounts.any((a) => a.currency == 'EGP')) return 'EGP';
    if (accounts.isNotEmpty) return accounts.first.currency;
    return 'EGP';
  }

  /// Balances grouped per currency (never summed across currencies).
  Map<String, ExactDecimal> get balancesByCurrency {
    final fromSummary = summary?.balancesByCurrency;
    if (fromSummary != null && fromSummary.isNotEmpty) return fromSummary;
    final map = <String, ExactDecimal>{};
    for (final account in accounts) {
      map[account.currency] =
          (map[account.currency] ?? ExactDecimal.zero) + account.balance;
    }
    return map;
  }

  /// Total balance in [activeCurrency].
  ExactDecimal get totalBalance {
    if (summary != null) return summary!.totalBalance;
    return balancesByCurrency[activeCurrency] ?? ExactDecimal.zero;
  }

  /// Server-counted pending triage when available, else local count.
  int get pendingTriageCount =>
      summary?.pendingTriageCount ??
      transactions.where((tx) => tx.needsReview).length;

  /// True when any search/filter narrows the ledger.
  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      selectedAccountId != null ||
      selectedBucket != null ||
      onlyNeedsReview ||
      fromDate != null ||
      toDate != null;

  /// Ledger filtered by the active query and chips.
  List<FinanceTransaction> get visibleTransactions {
    final server = serverResults;
    if (server != null) return List.unmodifiable(server);
    var rows = searchTransactions(transactions, query);
    if (selectedAccountId != null) {
      rows = rows
          .where((tx) => tx.accountId == selectedAccountId)
          .toList(growable: false);
    }
    if (selectedBucket != null) {
      rows = rows
          .where((tx) => tx.effectiveBucket == selectedBucket)
          .toList(growable: false);
    }
    if (onlyNeedsReview) {
      rows = rows.where((tx) => tx.needsReview).toList(growable: false);
    }
    if (fromDate != null) {
      rows = rows
          .where((tx) => !tx.createdAt.isBefore(_startOfDay(fromDate!)))
          .toList(growable: false);
    }
    if (toDate != null) {
      rows = rows
          .where(
            (tx) => tx.createdAt.isBefore(
              _startOfDay(toDate!).add(const Duration(days: 1)),
            ),
          )
          .toList(growable: false);
    }
    return List.unmodifiable(rows);
  }

  /// Five-bucket net-spend breakdown (plan D7). Reflects the filtered ledger
  /// whenever search or chips are active.
  List<BucketTotal> get buckets {
    if (hasActiveFilters) {
      return bucketBreakdown(visibleTransactions, currency: activeCurrency);
    }
    return summary?.buckets ??
        bucketBreakdown(transactions, currency: activeCurrency);
  }

  /// Current month's cashflow (plan D8).
  MonthlyCashflow get cashflow =>
      summary?.month ??
      monthlyCashflow(transactions, now, currency: activeCurrency);

  /// Runway estimate (plan D8).
  RunwaySummary get runway =>
      summary?.runway ??
      businessRunway(
        accounts,
        transactions,
        now,
        currency: activeCurrency,
      );

  /// Returns a copy with the search query replaced.
  FinanceDashboardData withQuery(String nextQuery);

  /// Returns a copy with filters or server results replaced.
  FinanceDashboardData copyWithFilters({
    String? query,
    Object? selectedAccountId = _unset,
    Object? selectedBucket = _unset,
    bool? onlyNeedsReview,
    Object? fromDate = _unset,
    Object? toDate = _unset,
    Object? serverResults = _unset,
    Object? nextCursor = _unset,
    bool? searching,
    bool? loadingMore,
    bool? searchOffline,
  });
}

const Object _unset = Object();

DateTime _startOfDay(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

/// The designed, online state.
final class FinanceDashboardPopulated extends FinanceDashboardData {
  /// Creates the populated face.
  const FinanceDashboardPopulated({
    required super.accounts,
    required super.transactions,
    required super.alerts,
    super.query = '',
    required super.now,
    super.summary,
    super.recurring = const [],
    super.selectedAccountId,
    super.selectedBucket,
    super.onlyNeedsReview = false,
    super.fromDate,
    super.toDate,
    super.serverResults,
    super.nextCursor,
    super.searching = false,
    super.loadingMore = false,
    super.searchOffline = false,
  });

  @override
  FinanceDashboardPopulated withQuery(String nextQuery) => copyWithFilters(
    query: nextQuery,
    serverResults: null,
    nextCursor: null,
    searching: false,
    loadingMore: false,
  );

  @override
  FinanceDashboardPopulated copyWithFilters({
    String? query,
    Object? selectedAccountId = _unset,
    Object? selectedBucket = _unset,
    bool? onlyNeedsReview,
    Object? fromDate = _unset,
    Object? toDate = _unset,
    Object? serverResults = _unset,
    Object? nextCursor = _unset,
    bool? searching,
    bool? loadingMore,
    bool? searchOffline,
  }) => FinanceDashboardPopulated(
    accounts: accounts,
    transactions: transactions,
    alerts: alerts,
    query: query ?? this.query,
    now: now,
    summary: summary,
    recurring: recurring,
    selectedAccountId: identical(selectedAccountId, _unset)
        ? this.selectedAccountId
        : selectedAccountId as String?,
    selectedBucket: identical(selectedBucket, _unset)
        ? this.selectedBucket
        : selectedBucket as IntentBucket?,
    onlyNeedsReview: onlyNeedsReview ?? this.onlyNeedsReview,
    fromDate: identical(fromDate, _unset)
        ? this.fromDate
        : fromDate as DateTime?,
    toDate: identical(toDate, _unset) ? this.toDate : toDate as DateTime?,
    serverResults: identical(serverResults, _unset)
        ? this.serverResults
        : serverResults as List<FinanceTransaction>?,
    nextCursor: identical(nextCursor, _unset)
        ? this.nextCursor
        : nextCursor as String?,
    searching: searching ?? this.searching,
    loadingMore: loadingMore ?? this.loadingMore,
    searchOffline: searchOffline ?? this.searchOffline,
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
    super.summary,
    super.recurring = const [],
    super.selectedAccountId,
    super.selectedBucket,
    super.onlyNeedsReview = false,
    super.fromDate,
    super.toDate,
    super.serverResults,
    super.nextCursor,
    super.searching = false,
    super.loadingMore = false,
    super.searchOffline = false,
  });

  @override
  FinanceDashboardOffline withQuery(String nextQuery) => copyWithFilters(
    query: nextQuery,
    serverResults: null,
    nextCursor: null,
    searching: false,
    loadingMore: false,
  );

  @override
  FinanceDashboardOffline copyWithFilters({
    String? query,
    Object? selectedAccountId = _unset,
    Object? selectedBucket = _unset,
    bool? onlyNeedsReview,
    Object? fromDate = _unset,
    Object? toDate = _unset,
    Object? serverResults = _unset,
    Object? nextCursor = _unset,
    bool? searching,
    bool? loadingMore,
    bool? searchOffline,
  }) => FinanceDashboardOffline(
    accounts: accounts,
    transactions: transactions,
    alerts: alerts,
    query: query ?? this.query,
    now: now,
    summary: summary,
    recurring: recurring,
    selectedAccountId: identical(selectedAccountId, _unset)
        ? this.selectedAccountId
        : selectedAccountId as String?,
    selectedBucket: identical(selectedBucket, _unset)
        ? this.selectedBucket
        : selectedBucket as IntentBucket?,
    onlyNeedsReview: onlyNeedsReview ?? this.onlyNeedsReview,
    fromDate: identical(fromDate, _unset)
        ? this.fromDate
        : fromDate as DateTime?,
    toDate: identical(toDate, _unset) ? this.toDate : toDate as DateTime?,
    serverResults: identical(serverResults, _unset)
        ? this.serverResults
        : serverResults as List<FinanceTransaction>?,
    nextCursor: identical(nextCursor, _unset)
        ? this.nextCursor
        : nextCursor as String?,
    searching: searching ?? this.searching,
    loadingMore: loadingMore ?? this.loadingMore,
    searchOffline: searchOffline ?? this.searchOffline,
  );
}

/// Loads and mutates the Finance Deep View.
@Riverpod(keepAlive: true)
class FinanceDashboardController extends _$FinanceDashboardController {
  Timer? _searchDebounce;

  /// Last mutation failure (for field-level error mapping in sheets).
  FinanceFailure? lastFailure;

  /// Most recent created transaction (used for Undo after manual entry).
  FinanceTransaction? lastCreatedTransaction;

  @override
  Future<FinanceDashboardState> build() {
    ref.onDispose(() => _searchDebounce?.cancel());
    return _load();
  }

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
    final summary =
        ledger.summary ??
        FinanceSummary.fromLocal(
          accounts: ledger.accounts,
          transactions: ledger.transactions,
          alerts: ledger.alerts,
          now: now,
        );
    if (ledger.offline) {
      return FinanceDashboardOffline(
        accounts: ledger.accounts,
        transactions: ledger.transactions,
        alerts: ledger.alerts,
        now: now,
        summary: summary,
        recurring: ledger.recurring,
      );
    }
    return FinanceDashboardPopulated(
      accounts: ledger.accounts,
      transactions: ledger.transactions,
      alerts: ledger.alerts,
      now: now,
      summary: summary,
      recurring: ledger.recurring,
    );
  }

  /// Re-loads the ledger from the repository.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// Updates the search query; local filtering is instant and the server
  /// cursor search follows after a short debounce.
  void setQuery(String query) {
    final current = state.value;
    if (current is! FinanceDashboardData) return;
    state = AsyncData(current.withQuery(query));
    _scheduleSearch();
  }

  /// Selects an account filter chip (null clears it).
  void setAccountFilter(String? accountId) {
    _updateFilters(selectedAccountId: accountId);
  }

  /// Selects a bucket filter chip (null clears it).
  void setBucketFilter(IntentBucket? bucket) {
    _updateFilters(selectedBucket: bucket);
  }

  /// Toggles the "needs review" filter chip.
  void setNeedsReview(bool value) {
    _updateFilters(onlyNeedsReview: value);
  }

  /// Selects a date range filter (null clears it).
  void setDateRange(DateTime? from, DateTime? to) {
    _updateFilters(fromDate: from, toDate: to);
  }

  /// Clears every search/filter and runs the unfiltered query.
  void clearFilters() {
    final current = state.value;
    if (current is! FinanceDashboardData) return;
    state = AsyncData(
      current.copyWithFilters(
        query: '',
        selectedAccountId: null,
        selectedBucket: null,
        onlyNeedsReview: false,
        fromDate: null,
        toDate: null,
        serverResults: null,
        nextCursor: null,
        searchOffline: false,
      ),
    );
    _scheduleSearch();
  }

  void _updateFilters({
    Object? selectedAccountId = _unset,
    Object? selectedBucket = _unset,
    bool? onlyNeedsReview,
    Object? fromDate = _unset,
    Object? toDate = _unset,
  }) {
    final current = state.value;
    if (current is! FinanceDashboardData) return;
    state = AsyncData(
      current.copyWithFilters(
        selectedAccountId: selectedAccountId,
        selectedBucket: selectedBucket,
        onlyNeedsReview: onlyNeedsReview,
        fromDate: fromDate,
        toDate: toDate,
        serverResults: null,
        nextCursor: null,
        searchOffline: false,
      ),
    );
    _scheduleSearch();
  }

  void _scheduleSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_runSearch());
    });
  }

  TransactionQuery _queryFrom(FinanceDashboardData data, {String? cursor}) =>
      TransactionQuery(
        q: data.query.trim(),
        cursor: cursor,
        limit: 50,
        accountId: data.selectedAccountId,
        intentBucket: data.selectedBucket?.wireValue,
        triageStatus: data.onlyNeedsReview
            ? TriageStatus.pendingReview.wireValue
            : null,
        from: data.fromDate == null ? null : _isoDate(data.fromDate!),
        to: data.toDate == null ? null : _isoDate(data.toDate!),
      );

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<void> _runSearch({bool append = false, String? cursor}) async {
    final current = state.value;
    if (current is! FinanceDashboardData) return;
    if (!current.hasActiveFilters) {
      state = AsyncData(
        current.copyWithFilters(
          serverResults: null,
          nextCursor: null,
          searching: false,
          loadingMore: false,
          searchOffline: false,
        ),
      );
      return;
    }
    state = AsyncData(
      current.copyWithFilters(
        searching: !append,
        loadingMore: append,
      ),
    );
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final page = await repository.searchTransactions(
        _queryFrom(current, cursor: cursor),
      );
      final latest = state.value;
      if (latest is! FinanceDashboardData) return;
      final merged = append
          ? [...?latest.serverResults, ...page.items]
          : page.items;
      state = AsyncData(
        latest.copyWithFilters(
          serverResults: merged,
          nextCursor: page.nextCursor,
          searching: false,
          loadingMore: false,
          searchOffline: false,
        ),
      );
    } on FinanceFailure catch (failure) {
      final latest = state.value;
      if (latest is! FinanceDashboardData) return;
      state = AsyncData(
        latest.copyWithFilters(
          serverResults: null,
          nextCursor: null,
          searching: false,
          loadingMore: false,
          searchOffline: failure.kind == FinanceFailureKind.offline,
        ),
      );
    }
  }

  /// Loads the next server page for the active filters.
  Future<void> loadMore() async {
    final current = state.value;
    if (current is! FinanceDashboardData) return;
    final cursor = current.nextCursor;
    if (cursor == null || current.loadingMore || current.searching) return;
    await _runSearch(append: true, cursor: cursor);
  }

  Future<bool> _mutate(
    Future<void> Function(FinanceRepository repository) action, {
    bool refreshAfter = true,
  }) async {
    lastFailure = null;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      await action(repository);
      if (refreshAfter) await refresh();
      return true;
    } on FinanceFailure catch (failure) {
      lastFailure = failure;
      return false;
    } on Object {
      lastFailure = const FinanceFailure('unexpected mutation failure');
      return false;
    }
  }

  /// Creates a wallet and refreshes the dashboard; false on failure.
  Future<bool> addWallet({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  }) => _mutate(
    (repository) => repository.createWallet(
      name: name,
      accountType: accountType,
      currency: currency,
      openingBalance: openingBalance,
    ),
  );

  /// Renames / retypes / (when allowed) changes currency of a wallet.
  Future<bool> updateWallet({
    required String id,
    String? name,
    String? accountType,
    String? currency,
  }) => _mutate(
    (repository) => repository.updateWallet(
      id: id,
      name: name,
      accountType: accountType,
      currency: currency,
    ),
  );

  /// Deletes a wallet (409 conflicts surface via [lastFailure]).
  Future<bool> deleteWallet(String id) =>
      _mutate((repository) => repository.deleteWallet(id));

  /// Reconciles a wallet to its real balance.
  Future<bool> reconcileWallet({
    required String id,
    required String actualBalance,
    String? note,
  }) => _mutate(
    (repository) => repository.reconcileWallet(
      id: id,
      actualBalance: actualBalance,
      note: note,
    ),
  );

  /// Creates a structured manual transaction and refreshes.
  Future<bool> createManualTransaction({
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
  }) async {
    lastCreatedTransaction = null;
    lastFailure = null;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      final created = await repository.createManualTransaction(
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
      );
      lastCreatedTransaction = created;
      await refresh();
      return true;
    } on FinanceFailure catch (failure) {
      lastFailure = failure;
      return false;
    } on Object {
      lastFailure = const FinanceFailure('unexpected manual entry failure');
      return false;
    }
  }

  /// Updates a ledger row and refreshes.
  Future<bool> updateTransaction(
    String id, {
    String? intentBucket,
    String? primaryCategoryId,
    String? merchant,
    String? counterparty,
    String? note,
    String? triageStatus,
  }) => _mutate(
    (repository) => repository.updateTransaction(
      id,
      intentBucket: intentBucket,
      primaryCategoryId: primaryCategoryId,
      merchant: merchant,
      counterparty: counterparty,
      note: note,
      triageStatus: triageStatus,
    ),
  );

  /// Deletes a ledger row and refreshes.
  Future<bool> deleteTransaction(String id) =>
      _mutate((repository) => repository.deleteTransaction(id));

  /// Creates a paired transfer and refreshes.
  Future<bool> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String amount,
    required String currency,
    String? note,
    String? occurredAt,
  }) => _mutate(
    (repository) => repository.createTransfer(
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      amount: amount,
      currency: currency,
      note: note,
      occurredAt: occurredAt,
    ),
  );

  /// Quick-adds a natural-language expense and refreshes; false on failure.
  Future<bool> quickAdd(String text) async {
    lastFailure = null;
    try {
      final repository = await ref.read(financeRepositoryProvider.future);
      await repository.quickAdd(text);
      await refresh();
      return true;
    } on FinanceFailure catch (failure) {
      lastFailure = failure;
      return false;
    } on Object {
      lastFailure = const FinanceFailure('unexpected quick add failure');
      return false;
    }
  }

  /// Marks a recurring bill paid and refreshes.
  Future<bool> payBill(
    String recurringId, {
    String? accountId,
    String? amount,
  }) => _mutate(
    (repository) => repository.payRecurring(
      recurringId,
      accountId: accountId,
      amount: amount,
    ),
  );

  /// Pushes a recurring bill's next due date forward (snooze).
  Future<bool> snoozeBill(
    String recurringId,
    String currentNextDueDate, {
    int days = 1,
  }) {
    final parsed = DateTime.tryParse(currentNextDueDate);
    if (parsed == null) return Future.value(false);
    final next = DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day,
    ).add(Duration(days: days));
    return _mutate(
      (repository) => repository.updateRecurring(
        recurringId,
        nextDueDate: _isoDate(next),
      ),
    );
  }

  /// Creates or updates a recurring schedule and refreshes.
  Future<bool> saveBill({
    required String title,
    required String direction,
    required String amount,
    required String currency,
    required String cadence,
    required String nextDueDate,
    String? id,
    String? accountId,
    int? alertLeadHours,
  }) => _mutate((repository) async {
    if (id == null || id.isEmpty) {
      await repository.createRecurring(
        title: title,
        direction: direction,
        amount: amount,
        currency: currency,
        cadence: cadence,
        nextDueDate: nextDueDate,
        accountId: accountId,
        alertLeadHours: alertLeadHours,
      );
    } else {
      await repository.updateRecurring(
        id,
        title: title,
        direction: direction,
        amount: amount,
        currency: currency,
        cadence: cadence,
        nextDueDate: nextDueDate,
        accountId: accountId,
        alertLeadHours: alertLeadHours,
      );
    }
  });

  /// Deletes a recurring schedule and refreshes.
  Future<bool> deleteBill(String recurringId) =>
      _mutate((repository) => repository.deleteRecurring(recurringId));
}
