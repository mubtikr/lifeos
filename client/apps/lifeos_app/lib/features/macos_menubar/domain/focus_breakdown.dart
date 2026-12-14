/// The Menu Bar Popover's domain models (TASK-106, Doc 01 §6A.23).
library;

/// Today's aggregated focus seconds per bucket (Doc 01 §6A.23-2).
class FocusBreakdown {
  /// Creates the breakdown.
  const FocusBreakdown({
    required this.deepWorkSec,
    required this.workMaintenanceSec,
    required this.driftSec,
    required this.otherSec,
    required this.totalSec,
  });

  /// Parses the summary endpoint's snake_case body.
  factory FocusBreakdown.fromJson(Map<String, Object?> json) {
    int seconds(String key) => (json[key] as num?)?.toInt() ?? 0;
    return FocusBreakdown(
      deepWorkSec: seconds('deep_work_sec'),
      workMaintenanceSec: seconds('work_maintenance_sec'),
      driftSec: seconds('drift_sec'),
      otherSec: seconds('other_sec'),
      totalSec: seconds('total_sec'),
    );
  }

  /// Deep Work seconds.
  final int deepWorkSec;

  /// Work Maintenance seconds.
  final int workMaintenanceSec;

  /// Drift seconds.
  final int driftSec;

  /// Unclassified seconds.
  final int otherSec;

  /// Total tracked seconds.
  final int totalSec;

  /// Whole minutes for a bucket, rounded to nearest.
  static int minutes(int seconds) => (seconds / 60).round();
}

/// Today's Highlight, as carried by the summary response.
class HighlightBrief {
  /// Creates the brief.
  const HighlightBrief({
    required this.title,
    required this.status,
    required this.category,
  });

  /// Parses the `highlight` object.
  factory HighlightBrief.fromJson(Map<String, Object?> json) => HighlightBrief(
    title: json['title'] as String? ?? '',
    status: json['status'] as String? ?? 'locked',
    category: json['category'] as String? ?? 'satisfaction',
  );

  /// The non-negotiable itself.
  final String title;

  /// `locked` or `completed`.
  final String status;

  /// `urgency`, `satisfaction` or `joy`.
  final String category;
}

/// The active Laser session, as carried by the summary response.
class LaserBrief {
  /// Creates the brief.
  const LaserBrief({required this.startedAt});

  /// Parses the `laser` object.
  factory LaserBrief.fromJson(Map<String, Object?> json) => LaserBrief(
    startedAt: DateTime.tryParse(json['started_at'] as String? ?? ''),
  );

  /// When the Laser session started (UTC), when parseable.
  final DateTime? startedAt;
}

/// One `GET /api/v1/telemetry/sessions/summary` payload.
class MenubarSummary {
  /// Creates the summary.
  const MenubarSummary({
    required this.breakdown,
    this.highlight,
    this.laser,
  });

  /// Parses the wire body.
  factory MenubarSummary.fromJson(Map<String, Object?> json) {
    final highlight = json['highlight'];
    final laser = json['laser'];
    return MenubarSummary(
      breakdown: FocusBreakdown.fromJson(json),
      highlight: highlight is Map
          ? HighlightBrief.fromJson(Map<String, Object?>.from(highlight))
          : null,
      laser: laser is Map
          ? LaserBrief.fromJson(Map<String, Object?>.from(laser))
          : null,
    );
  }

  /// Aggregated focus seconds per bucket.
  final FocusBreakdown breakdown;

  /// Today's Highlight, `null` when none is locked.
  final HighlightBrief? highlight;

  /// The active Laser session, `null` when none is running.
  final LaserBrief? laser;
}
