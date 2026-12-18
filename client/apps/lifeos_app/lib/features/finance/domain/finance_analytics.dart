/// Pure finance analytics shared by the dashboard controller and its tests.
///
/// Implements currency-aware exact-decimal analytics (Doc 03 §4.3/§4.4-10)
/// using the backend's net-spend semantics (`IntentBucket.isNetSpend`).
library;

import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';

/// Trailing months of operating overhead averaged for the runway estimate.
const int _runwayWindowMonths = 3;

ExactDecimal _decimalOf(Object? value) {
  if (value == null) return ExactDecimal.zero;
  if (value is String) return ExactDecimal.tryParse(value) ?? ExactDecimal.zero;
  if (value is num) return ExactDecimal.tryParse('$value') ?? ExactDecimal.zero;
  return ExactDecimal.zero;
}

/// One ring-chart slice: a spending bucket and its exact total.
class BucketTotal {
  /// Creates a bucket slice.
  const BucketTotal({
    required this.bucket,
    required this.total,
    required this.shareTenths,
  });

  /// The bucket.
  final IntentBucket bucket;

  /// Exact total spent in this bucket (in the active currency).
  final ExactDecimal total;

  /// Whole-percentage share of net spending, in tenths (0–1000).
  final int shareTenths;

  /// Whole percentage for direct labels, e.g. 42 for 42%.
  int get sharePercent => (shareTenths + 5) ~/ 10;
}

/// Net-spend totals for the five user-facing buckets in [currency].
///
/// Debits only; transfers, receivables and non-net-spend buckets are
/// excluded exactly like the backend `is_net_spend()` rule (E8). Every one of
/// the five buckets is always present (possibly zero) so the ring geometry is
/// stable. Rows in other currencies are excluded unless an explicit equivalent
/// exists for the requested currency.
List<BucketTotal> bucketBreakdown(
  List<FinanceTransaction> transactions, {
  String currency = 'EGP',
}) {
  final totals = <IntentBucket, ExactDecimal>{
    for (final bucket in IntentBucket.spending) bucket: ExactDecimal.zero,
  };
  for (final tx in transactions) {
    if (!tx.isDebit || tx.transferPairId != null) continue;
    final bucket = tx.effectiveBucket;
    if (bucket == null || !bucket.isNetSpend) continue;
    final value = tx.valueIn(currency);
    if (value == null) continue;
    totals[bucket] = totals[bucket]! + value;
  }
  var grand = ExactDecimal.zero;
  for (final total in totals.values) {
    grand = grand + total;
  }
  return [
    for (final bucket in IntentBucket.spending)
      BucketTotal(
        bucket: bucket,
        total: totals[bucket]!,
        shareTenths: grand.isPositive
            ? (totals[bucket]!.scaled * BigInt.from(1000) ~/ grand.scaled)
                  .toInt()
            : 0,
      ),
  ];
}

/// One calendar month's cashflow in a single currency.
class MonthlyCashflow {
  /// Creates the cashflow summary.
  const MonthlyCashflow({
    required this.income,
    required this.expense,
  });

  /// Total credits in the month.
  final ExactDecimal income;

  /// Total net-spend debits in the month.
  final ExactDecimal expense;

  /// Net cashflow for the month.
  ExactDecimal get net => income - expense;
}

/// Cashflow for the civil month containing [month] (UTC comparison), limited
/// to rows valued in [currency].
MonthlyCashflow monthlyCashflow(
  List<FinanceTransaction> transactions,
  DateTime month, {
  String currency = 'EGP',
}) {
  var income = ExactDecimal.zero;
  var expense = ExactDecimal.zero;
  for (final tx in transactions) {
    if (tx.transferPairId != null) continue;
    final created = tx.createdAt.toUtc();
    if (created.year != month.year || created.month != month.month) continue;
    final value = tx.valueIn(currency);
    if (value == null) continue;
    if (tx.isCredit) {
      income = income + value;
    } else if (tx.isDebit) {
      final bucket = tx.effectiveBucket;
      if (bucket != null && !bucket.isNetSpend) continue;
      expense = expense + value;
    }
  }
  return MonthlyCashflow(income: income, expense: expense);
}

/// Runway computed from liquid reserves and operating overhead.
class RunwaySummary {
  /// Creates the runway summary.
  const RunwaySummary({
    required this.liquidReserves,
    required this.monthlyOverhead,
    required this.monthsTenths,
    this.windowMonths = _runwayWindowMonths,
  });

  /// Total healthy liquid balances (cash, bank, wallet, business) in the
  /// active currency.
  final ExactDecimal liquidReserves;

  /// Trailing average operating overhead per month.
  final ExactDecimal monthlyOverhead;

  /// Months of runway in tenths (truncated towards zero).
  final int monthsTenths;

  /// Number of months averaged for [monthlyOverhead].
  final int windowMonths;

  /// True when there is overhead to divide by.
  bool get hasOverhead => monthlyOverhead.isPositive;

  /// True when the runway can be charted.
  bool get hasRunway => hasOverhead && liquidReserves.isPositive;

  /// Display form, e.g. `9.5` months.
  String get monthsLabel => ExactDecimal.formatTenths(monthsTenths);
}

/// Runway: total liquid reserves divided by the trailing 3-month average
/// monthly operating overhead (essential needs + business investment
/// outflows, Doc 03 §4.4-10, plan D8), limited to [currency].
RunwaySummary businessRunway(
  List<FinanceAccount> accounts,
  List<FinanceTransaction> transactions,
  DateTime now, {
  String currency = 'EGP',
}) {
  var reserves = ExactDecimal.zero;
  for (final account in accounts) {
    if (!account.isLiquid || account.currency != currency) continue;
    reserves = reserves + account.balance;
  }
  var overhead = ExactDecimal.zero;
  for (final tx in transactions) {
    if (!tx.isDebit || tx.transferPairId != null) continue;
    final bucket = tx.effectiveBucket;
    if (bucket != IntentBucket.essentialNeed &&
        bucket != IntentBucket.businessInvestment) {
      continue;
    }
    final created = tx.createdAt.toUtc();
    final monthsAgo =
        (now.year - created.year) * 12 + now.month - created.month;
    if (monthsAgo < 0 || monthsAgo >= _runwayWindowMonths) continue;
    final value = tx.valueIn(currency);
    if (value == null) continue;
    overhead = overhead + value;
  }
  final average = overhead.divideInt(_runwayWindowMonths);
  final monthsTenths = average.isPositive
      ? reserves.quotientTenths(average)
      : 0;
  return RunwaySummary(
    liquidReserves: reserves,
    monthlyOverhead: average,
    monthsTenths: monthsTenths,
  );
}

/// Aggregated server summary (`GET /api/v1/finance/summary`).
class FinanceSummary {
  /// Creates a summary snapshot.
  const FinanceSummary({
    required this.currency,
    required this.totalBalance,
    required this.balancesByCurrency,
    required this.month,
    required this.buckets,
    required this.runway,
    required this.pendingTriageCount,
    required this.billsDueCount,
  });

  /// Parses the summary envelope tolerantly (new backend contract).
  factory FinanceSummary.fromJson(Map<String, Object?> json) {
    final rawCurrency = json['currency'];
    final currency = rawCurrency is String && rawCurrency.trim().isNotEmpty
        ? rawCurrency.trim()
        : 'EGP';
    final balances = <String, ExactDecimal>{};
    final rawBalances = json['balances_by_currency'];
    if (rawBalances is List) {
      for (final entry in rawBalances) {
        if (entry is! Map) continue;
        final code = entry['currency'];
        if (code is! String || code.isEmpty) continue;
        balances[code] = _decimalOf(entry['balance']);
      }
    }
    final month = json['month'];
    final monthMap = month is Map
        ? month.cast<String, Object?>()
        : const <String, Object?>{};
    final rawBuckets = json['bucket_totals'];
    final totalsByBucket = <IntentBucket, ExactDecimal>{};
    final sharesByBucket = <IntentBucket, int>{};
    if (rawBuckets is List) {
      for (final entry in rawBuckets) {
        if (entry is! Map) continue;
        final bucket = IntentBucket.fromWire(entry['bucket'] as String?);
        if (bucket == null) continue;
        totalsByBucket[bucket] = _decimalOf(entry['total']);
        final bps = (entry['share_bps'] as num?)?.toInt() ?? 0;
        sharesByBucket[bucket] = (bps / 10).round();
      }
    }
    final buckets = [
      for (final bucket in IntentBucket.spending)
        BucketTotal(
          bucket: bucket,
          total: totalsByBucket[bucket] ?? ExactDecimal.zero,
          shareTenths: sharesByBucket[bucket] ?? 0,
        ),
    ];
    final runway = json['runway'];
    final runwayMap = runway is Map
        ? runway.cast<String, Object?>()
        : const <String, Object?>{};
    final hasOverhead = runwayMap['has_overhead'] as bool? ?? true;
    final monthlyOverhead = hasOverhead
        ? _decimalOf(runwayMap['monthly_overhead'])
        : ExactDecimal.zero;
    return FinanceSummary(
      currency: currency,
      totalBalance: _decimalOf(json['total_balance']),
      balancesByCurrency: Map.unmodifiable(balances),
      month: MonthlyCashflow(
        income: _decimalOf(monthMap['income']),
        expense: _decimalOf(monthMap['expense']),
      ),
      buckets: buckets,
      runway: RunwaySummary(
        liquidReserves: _decimalOf(runwayMap['liquid_reserves']),
        monthlyOverhead: monthlyOverhead,
        monthsTenths: (runwayMap['months_tenths'] as num?)?.toInt() ?? 0,
        windowMonths: (runwayMap['window_months'] as num?)?.toInt() ?? 3,
      ),
      pendingTriageCount: (json['pending_triage_count'] as num?)?.toInt() ?? 0,
      billsDueCount: (json['bills_due_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Builds a summary locally from the cached ledger when the backend summary
  /// route is unavailable (tolerant rollout) or offline.
  factory FinanceSummary.fromLocal({
    required List<FinanceAccount> accounts,
    required List<FinanceTransaction> transactions,
    required List<RecurringBillAlert> alerts,
    required DateTime now,
    String? currency,
  }) {
    final activeCurrency =
        currency ??
        (accounts.any((a) => a.currency == 'EGP')
            ? 'EGP'
            : (accounts.isNotEmpty ? accounts.first.currency : 'EGP'));
    final balances = <String, ExactDecimal>{};
    for (final account in accounts) {
      balances[account.currency] =
          (balances[account.currency] ?? ExactDecimal.zero) + account.balance;
    }
    final total = balances[activeCurrency] ?? ExactDecimal.zero;
    final cashflow = monthlyCashflow(
      transactions,
      now,
      currency: activeCurrency,
    );
    return FinanceSummary(
      currency: activeCurrency,
      totalBalance: total,
      balancesByCurrency: Map.unmodifiable(balances),
      month: cashflow,
      buckets: bucketBreakdown(transactions, currency: activeCurrency),
      runway: businessRunway(
        accounts,
        transactions,
        now,
        currency: activeCurrency,
      ),
      pendingTriageCount: transactions.where((tx) => tx.needsReview).length,
      billsDueCount: alerts.length,
    );
  }

  /// Active display currency (ISO-4217).
  final String currency;

  /// Total balance in [currency].
  final ExactDecimal totalBalance;

  /// Balances per currency (never summed across currencies).
  final Map<String, ExactDecimal> balancesByCurrency;

  /// Current month's cashflow in [currency].
  final MonthlyCashflow month;

  /// Bucket breakdown in [currency].
  final List<BucketTotal> buckets;

  /// Runway estimate in [currency].
  final RunwaySummary runway;

  /// Server-counted transactions waiting for review.
  final int pendingTriageCount;

  /// Server-counted bills due within the alert window.
  final int billsDueCount;

  /// Returns a copy using different local analytics fields.
  FinanceSummary copyWithLocal({
    required List<BucketTotal> buckets,
    required MonthlyCashflow month,
    required RunwaySummary runway,
  }) => FinanceSummary(
    currency: currency,
    totalBalance: totalBalance,
    balancesByCurrency: balancesByCurrency,
    month: month,
    buckets: buckets,
    runway: runway,
    pendingTriageCount: pendingTriageCount,
    billsDueCount: billsDueCount,
  );
}

/// Case-, diacritic- and Arabic-variant-insensitive ledger search (plan D10).
///
/// The backend list route now supports `q`; this local matcher remains the
/// offline / instant-filter fallback over the fetched ledger.
List<FinanceTransaction> searchTransactions(
  List<FinanceTransaction> transactions,
  String query,
) {
  final needle = _fold(query);
  if (needle.isEmpty) return List.unmodifiable(transactions);
  return List.unmodifiable(
    transactions.where((tx) {
      final haystack = [
        tx.displayParty ?? '',
        tx.currency,
        tx.amount.format(),
        if (tx.note != null) tx.note!,
      ].map(_fold).join(' ');
      return haystack.contains(needle);
    }),
  );
}

String _fold(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    // Drop Arabic diacritics (harakat) and tatweel so "قهوة" finds "قَهْوَة".
    if ((rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        rune == 0x0640) {
      continue;
    }
    if (rune == 0x0622 || rune == 0x0623 || rune == 0x0625) {
      // Normalize alef variants to bare alef.
      buffer.writeCharCode(0x0627);
    } else if (rune == 0x0649 || rune == 0x06CC) {
      // Alef maksura and Persian yeh → yeh.
      buffer.writeCharCode(0x064A);
    } else if (rune == 0x0629) {
      // Teh marbuta → heh so "قهوة" and "قهوه" match.
      buffer.writeCharCode(0x0647);
    } else if (rune == 0x06A9) {
      // Persian kaf → Arabic kaf.
      buffer.writeCharCode(0x0643);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString().trim();
}
