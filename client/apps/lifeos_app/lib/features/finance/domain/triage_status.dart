/// Transaction triage lifecycle on the wire (mirrors `triage_status` in
/// `backend/crates/interface/src/finance/dto.rs`, TASK-204B plan E5).
library;

/// One triage status value returned by the finance API.
enum TriageStatus {
  /// Labeled automatically (Laya auto route or deterministic hint).
  auto('auto'),

  /// Waiting for the user's confirmation in the triage sheet.
  pendingReview('pending_review'),

  /// Confirmed by the user.
  confirmed('confirmed');

  const TriageStatus(this.wireValue);

  /// Wire string used by the Rust API.
  final String wireValue;

  /// Decodes a wire value; unknown values fall back to [auto].
  static TriageStatus fromWire(String? value) {
    for (final status in values) {
      if (status.wireValue == value) return status;
    }
    return TriageStatus.auto;
  }
}
