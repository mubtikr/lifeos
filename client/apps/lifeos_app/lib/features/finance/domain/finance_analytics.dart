/// Pure finance analytics shared by the dashboard controller and its tests.
///
/// Implements TASK-204B plan D7/D8 over exact decimals (Doc 03 §4.3/§4.4-10)
/// using the backend's net-spend semantics (`IntentBucket.isNetSpend`).
library;

import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';

/// Trailing months of operating overhead averaged for the runway estimate.
const int _runwayWindowMonths = 3;

/// One ring-chart slice: a spending bucket and its exact EGP total.
class BucketTotal {
  /// Creates a bucket slice.
  const BucketTotal({
    required this.bucket,
    required this.total,
    required this.shareTenths,
  });

  /// The bucket.
  final IntentBucket bucket;

  /// Exact EGP total spent in this bucket.
  final ExactDecimal total;

  /// Whole-percentage share of net spending, in tenths (0–1000).
  final int shareTenths;

  /// Whole percentage for direct labels, e.g. 42 for 42%.
  int get sharePercent => (shareTenths + 5) ~/ 10;
}

/// Net-spend totals for the five user-facing buckets.
///
/// Debits only; transfers, receivables and non-net-spend buckets are
/// excluded exactly like the backend `is_net_spend()` rule (E8). Every one of
/// the five buckets is always present (possibly zero) so the ring geometry is
/// stable.
List<BucketTotal> bucketBreakdown(List<FinanceTransaction> transactions) {
  final totals = <IntentBucket, ExactDecimal>{
    for (final bucket in IntentBucket.spending) bucket: ExactDecimal.zero,
  };
  for (final tx in transactions) {
    if (!tx.isDebit || tx.transferPairId != null) continue;
    final bucket = tx.effectiveBucket;
    if (bucket == null || !bucket.isNetSpend) continue;
    totals[bucket] = totals[bucket]! + tx.egpValue;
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

/// One calendar month's cashflow in EGP.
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

/// Cashflow for the civil month containing [month] (UTC comparison).
MonthlyCashflow monthlyCashflow(
  List<FinanceTransaction> transactions,
  DateTime month,
) {
  var income = ExactDecimal.zero;
  var expense = ExactDecimal.zero;
  for (final tx in transactions) {
    if (tx.transferPairId != null) continue;
    final created = tx.createdAt.toUtc();
    if (created.year != month.year || created.month != month.month) continue;
    if (tx.isCredit) {
      income = income + tx.egpValue;
    } else if (tx.isDebit) {
      final bucket = tx.effectiveBucket;
      if (bucket != null && !bucket.isNetSpend) continue;
      expense = expense + tx.egpValue;
    }
  }
  return MonthlyCashflow(income: income, expense: expense);
}

/// Business runway computed from liquid reserves and operating overhead.
class RunwaySummary {
  /// Creates the runway summary.
  const RunwaySummary({
    required this.liquidReserves,
    required this.monthlyOverhead,
    required this.monthsTenths,
  });

  /// Total healthy liquid balances (cash, bank, wallet, business) in EGP.
  final ExactDecimal liquidReserves;

  /// Trailing 3-month average operating overhead per month.
  final ExactDecimal monthlyOverhead;

  /// Months of runway in tenths (truncated towards zero).
  final int monthsTenths;

  /// True when there is overhead to divide by.
  bool get hasOverhead => monthlyOverhead.isPositive;

  /// True when the runway can be charted.
  bool get hasRunway => hasOverhead && liquidReserves.isPositive;

  /// Display form, e.g. `9.5` months.
  String get monthsLabel => ExactDecimal.formatTenths(monthsTenths);
}

/// Business runway: total liquid reserves divided by the trailing 3-month
/// average monthly operating overhead (essential needs + business
/// investment outflows, Doc 03 §4.4-10, plan D8).
RunwaySummary businessRunway(
  List<FinanceAccount> accounts,
  List<FinanceTransaction> transactions,
  DateTime now,
) {
  var reserves = ExactDecimal.zero;
  for (final account in accounts) {
    if (!account.isLiquid) continue;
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
    overhead = overhead + tx.egpValue;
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

/// Case- and diacritic-insensitive ledger search (plan D10).
///
/// The backend list route has no search parameter today (E7), so filtering
/// happens over the fetched ledger on the domain records.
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
    // Normalize alef variants to bare alef.
    if (rune == 0x0622 || rune == 0x0623 || rune == 0x0625) {
      buffer.writeCharCode(0x0627);
    } else if (rune == 0x0649) {
      buffer.writeCharCode(0x064A);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString().trim();
}
