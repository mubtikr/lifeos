/// War Room layout constants (TASK-405, Doc 01 §6B-24).
///
/// Fixed desktop geometry lives here so widgets never carry magic numbers
/// (same convention as `menubar_layout.dart`).
library;

/// The three-column desktop geometry and golden viewport.
abstract final class WarRoomLayout {
  /// Minimum window width for the 3-column layout (Doc 01 §8-10).
  static const double minWidth = 1024;

  /// Left rail width in logical pixels.
  static const double leftRailWidth = 220;

  /// Right inspector width in logical pixels.
  static const double inspectorWidth = 320;

  /// Golden test surface width (AC2: 1440×900).
  static const double goldenWidth = 1440;

  /// Golden test surface height (AC2: 1440×900).
  static const double goldenHeight = 900;

  /// Command palette dialog width.
  static const double paletteWidth = 520;

  /// Command palette maximum list height: nine command rows at the 48dp
  /// touch target, so every command is visible on a 900px-tall window.
  static const double paletteListHeight = 432;

  /// Week timeline bar area height.
  static const double weekBarHeight = 96;

  /// Day timeline metric bar thickness.
  static const double metricBarHeight = 8;

  /// Sub-1024px notice max width.
  static const double noticeMaxWidth = 480;
}
