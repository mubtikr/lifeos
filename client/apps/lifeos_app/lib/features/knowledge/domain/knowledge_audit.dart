/// 5-Day Pre-Renewal Unused Subscription Audit rule and exact annual-savings
/// math (Doc 03 §5.2-14/15; TASK-402B plan D3).
///
/// Pure Dart mirror of the merged backend rule in
/// `backend/crates/domain/src/knowledge/audit.rs` and `subscription.rs`
/// (TASK-402A): renewal inside `[today, today + 5 days]` and usage below the
/// 30-minute near-zero band (missing usage counts as zero).
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';

/// Days before renewal that open the audit window (Doc 03 §5.2-15).
const int renewalWindowDays = 5;

/// Usage below this many minutes over 30 days counts as near-zero.
const int nearZeroUsageMinutes = 30;

DateTime _dateOnly(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

/// True when [nextRenewalDate] falls inside `[today, today + 5 days]` and
/// [usageMinutes30d] is below [nearZeroUsageMinutes] (null counts as zero).
bool isRenewalAuditDue({
  required DateTime today,
  DateTime? nextRenewalDate,
  String? usageMinutes30d,
}) {
  if (nextRenewalDate == null) return false;
  final start = _dateOnly(today);
  final deadline = start.add(const Duration(days: renewalWindowDays));
  final renewal = _dateOnly(nextRenewalDate);
  if (renewal.isBefore(start) || renewal.isAfter(deadline)) return false;
  final usage =
      KnowledgeAmount.tryParse(usageMinutes30d) ?? KnowledgeAmount.zero;
  return usage.compareTo(KnowledgeAmount.fromInt(nearZeroUsageMinutes)) < 0;
}

/// Whole days from [today] to [nextRenewalDate], or null when unknown.
int? daysUntilRenewal(DateTime today, DateTime? nextRenewalDate) {
  if (nextRenewalDate == null) return null;
  return _dateOnly(nextRenewalDate).difference(_dateOnly(today)).inDays;
}

/// Parses a backend `YYYY-MM-DD` date into a UTC date-only [DateTime].
DateTime? parseDateOnly(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return null;
  return _dateOnly(parsed);
}

/// Exact annual cost of [cost] at [cycle]: weekly ×52, monthly ×12,
/// quarterly ×4, yearly ×1 (backend D12; never floats).
KnowledgeAmount? annualSubscriptionCost(String cost, BillingCycle cycle) {
  final amount = KnowledgeAmount.tryParse(cost);
  if (amount == null || amount.isNegative) return null;
  return amount.multiplyInt(cycle.renewalsPerYear);
}
