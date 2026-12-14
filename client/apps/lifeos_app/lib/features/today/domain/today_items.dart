/// Lightweight models cached for the four Today Home cards (TASK-103B).
///
/// These describe local snapshots only; the API contract lives in
/// `client/packages/api_client` (Doc 07 §1.10 — never hand-edited).
library;

import 'dart:convert';

import 'package:meta/meta.dart';

/// One pending-triage row surfaced by the collapsible banner
/// (Doc 01 §5-17.3). Items are written by the finance/connector tasks; the
/// banner is hidden while the list is empty.
@immutable
class TriageItem {
  /// Creates an item.
  const TriageItem({required this.title, this.detail});

  /// The short row title, e.g. "2 Finance items to confirm".
  final String title;

  /// Optional supporting line.
  final String? detail;

  /// JSON form persisted in the encrypted Drift cache.
  Map<String, Object?> toJson() => {'title': title, 'detail': detail};

  /// Parses a cached list, dropping malformed rows.
  static List<TriageItem> tryList(Object? raw) {
    if (raw is! String || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final row in decoded)
          if (row is Map<String, dynamic> && row['title'] is String)
            TriageItem(
              title: row['title'] as String,
              detail: row['detail'] as String?,
            ),
      ];
    } on FormatException {
      return const [];
    }
  }
}

/// One Next Up row (calendar/ClickUp block) shown inside card 4.
@immutable
class NextUpItem {
  /// Creates an item.
  const NextUpItem({required this.title, this.timeLabel});

  /// What is coming next.
  final String title;

  /// Optional clock label, rendered with tabular numerals.
  final String? timeLabel;

  /// Parses a cached list, dropping malformed rows.
  static List<NextUpItem> tryList(Object? raw) {
    if (raw is! String || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final row in decoded)
          if (row is Map<String, dynamic> && row['title'] is String)
            NextUpItem(
              title: row['title'] as String,
              timeLabel: row['time_label'] as String?,
            ),
      ];
    } on FormatException {
      return const [];
    }
  }

  /// JSON form persisted in the encrypted Drift cache.
  Map<String, Object?> toJson() => {
    'title': title,
    'time_label': timeLabel,
  };
}
