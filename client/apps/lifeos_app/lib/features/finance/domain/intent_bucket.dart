/// The five spending-intent buckets plus the two ledger-only buckets.
///
/// Mirrors `backend/crates/domain/src/finance/intent.rs` (TASK-204B plan E8):
/// the wire values are authoritative and `isNetSpend` matches the backend's
/// classification so the ring and the cashflow maths never count paired
/// transfers or receivables as spending (Doc 03 §4.3).
library;

/// One financial intent bucket (Doc 03 §4.3).
enum IntentBucket {
  /// Contractual obligations and essential sustenance.
  essentialNeed('essential_need'),

  /// Business / future-self investment.
  businessInvestment('business_investment'),

  /// Self-growth: education, books, mentorship.
  selfGrowth('self_growth'),

  /// Charity & family (Barakah / Giving).
  charityFamily('charity_family'),

  /// Discretionary lifestyle and wants.
  lifestyleWant('lifestyle_want'),

  /// Paired internal liquidity movement (never net spend).
  internalTransfer('internal_transfer'),

  /// Corporate advance / interpersonal loan (never net spend).
  debtReimbursable('debt_reimbursable');

  const IntentBucket(this.wireValue);

  /// Wire string used by the Rust API and Laya.
  final String wireValue;

  /// The five user-facing spending buckets, in ring order.
  static const List<IntentBucket> spending = [
    essentialNeed,
    businessInvestment,
    selfGrowth,
    charityFamily,
    lifestyleWant,
  ];

  /// Decodes a wire value; unknown or null yields null.
  static IntentBucket? fromWire(String? value) {
    if (value == null) return null;
    for (final bucket in values) {
      if (bucket.wireValue == value) return bucket;
    }
    return null;
  }

  /// True when the bucket counts towards net spending (backend parity).
  bool get isNetSpend =>
      this != IntentBucket.internalTransfer &&
      this != IntentBucket.debtReimbursable;
}
