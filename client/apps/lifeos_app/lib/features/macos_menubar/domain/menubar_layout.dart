/// Fixed geometry from the spec: the click popover is 380×520px
/// (Doc 01 §6A.23, TASK-106 context).
library;

/// Popover geometry constants (Doc 01 §6A.23).
abstract final class MenubarLayout {
  /// Popover width in logical pixels.
  static const double popoverWidth = 380;

  /// Popover height in logical pixels.
  static const double popoverHeight = 520;

  /// Shimmer skeleton height matching the Highlight card.
  static const double highlightCardHeight = 140;

  /// Shimmer skeleton height matching the Focus Breakdown card.
  static const double breakdownCardHeight = 104;

  /// Shimmer skeleton height matching the Quick Capture card.
  static const double quickCaptureCardHeight = 124;
}
