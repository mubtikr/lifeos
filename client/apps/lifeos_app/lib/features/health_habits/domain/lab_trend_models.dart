/// Lab biomarker trend models (TASK-304B plan D10, Doc 03 §3.4-3).
///
/// The backend returns flat rows ordered by `tested_at DESC`
/// (`GET /api/v1/health/labs/results`); the series, delta and reference-band
/// breach are derived here client-side with exact fixed-point math
/// (`NUMERIC(12,4)` arrives as decimal strings — never doubles, Doc 05 §4.3).
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:meta/meta.dart';

/// An exact fixed-point decimal scaled to ten-thousandths (10⁻⁴), matching
/// `health_lab_results.value` / `ref_low` / `ref_high` (`NUMERIC(12,4)`).
@immutable
class LabNumber implements Comparable<LabNumber> {
  const LabNumber._(this.scaled);

  /// Parses [raw] into ten-thousandths, throwing [FormatException] when
  /// malformed.
  factory LabNumber.parse(String raw) {
    final parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('Not a lab decimal: $raw');
    }
    return parsed;
  }

  /// Parses [raw] (optional sign, digits, optional fraction) or returns null.
  static LabNumber? tryParse(String? raw) {
    if (raw == null) return null;
    final text = raw.trim();
    if (text.isEmpty) return null;
    final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(text);
    if (match == null) return null;
    final sign = match.group(1) == '-' ? -1 : 1;
    final whole = BigInt.parse(match.group(2)!);
    final fraction = match.group(3) ?? '';
    final padded = '${fraction}0000'.substring(0, 4);
    final units = whole * BigInt.from(10000) + BigInt.parse(padded);
    return LabNumber._(units * BigInt.from(sign));
  }

  /// Zero.
  static final LabNumber zero = LabNumber._(BigInt.zero);

  /// Value in ten-thousandths.
  final BigInt scaled;

  /// Difference `this - other` as an exact decimal.
  LabNumber subtract(LabNumber other) => LabNumber._(scaled - other.scaled);

  /// Sign of the difference (negative, zero, positive).
  @override
  int compareTo(LabNumber other) => scaled.compareTo(other.scaled);

  /// Whether the value is negative.
  bool get isNegative => scaled.isNegative;

  /// Converts to double for painting geometry only (never for displayed
  /// precision math).
  double toDouble() => scaled.toDouble() / 10000;

  /// Renders the value with trailing fraction zeros trimmed (`3.2000` → `3.2`,
  /// `12.0000` → `12`), at most four fraction digits.
  String formatTrimmed() {
    final negative = scaled.isNegative;
    final abs = scaled.abs();
    final whole = abs ~/ BigInt.from(10000);
    final fraction = abs % BigInt.from(10000);
    if (fraction == BigInt.zero) {
      return '${negative ? '-' : ''}$whole';
    }
    var frac = fraction.toString().padLeft(4, '0');
    frac = frac.replaceFirst(RegExp(r'0+$'), '');
    return '${negative ? '-' : ''}$whole.$frac';
  }

  /// Formats with exactly four fractional digits (`3.2000`, wire shape).
  String formatFixed() {
    final negative = scaled.isNegative;
    final abs = scaled.abs();
    final whole = abs ~/ BigInt.from(10000);
    final fraction = (abs % BigInt.from(10000)).toString().padLeft(4, '0');
    return '${negative ? '-' : ''}$whole.$fraction';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is LabNumber && other.scaled == scaled;

  @override
  int get hashCode => scaled.hashCode;

  @override
  String toString() => formatTrimmed();
}

/// A lab result row mapped from the generated `LabResultDto`.
@immutable
class LabResultView {
  /// Creates a lab result view.
  const LabResultView({
    required this.id,
    required this.biomarkerKey,
    this.panelName,
    this.value,
    this.unit,
    this.refLow,
    this.refHigh,
    this.testedAt,
    this.nextDueDate,
    this.notes,
  });

  /// Maps a generated `LabResultDto`.
  factory LabResultView.fromDto(LabResultDto dto) => LabResultView(
    id: dto.id,
    biomarkerKey: dto.biomarkerKey,
    panelName: dto.panelName,
    value: LabNumber.tryParse(dto.value),
    unit: dto.unit,
    refLow: LabNumber.tryParse(dto.refLow),
    refHigh: LabNumber.tryParse(dto.refHigh),
    testedAt: parseInstant(dto.testedAt),
    nextDueDate: parseCivilDate(dto.nextDueDate),
    notes: dto.notes,
  );

  /// Restores a result from cached JSON (keeps raw decimal strings).
  factory LabResultView.fromJson(Map<String, Object?> json) => LabResultView(
    id: json['id']! as String,
    biomarkerKey: json['biomarker_key']! as String,
    panelName: json['panel_name'] as String?,
    value: LabNumber.tryParse(json['value'] as String?),
    unit: json['unit'] as String?,
    refLow: LabNumber.tryParse(json['ref_low'] as String?),
    refHigh: LabNumber.tryParse(json['ref_high'] as String?),
    testedAt: parseInstant(json['tested_at'] as String?),
    nextDueDate: parseCivilDate(json['next_due_date'] as String?),
    notes: json['notes'] as String?,
  );

  /// Result UUID.
  final String id;

  /// Biomarker key (e.g. `tsh`, `free_t4`, `vitamin_d`, `ferritin`).
  final String biomarkerKey;

  /// Panel name (e.g. "Thyroid Panel").
  final String? panelName;

  /// Measured value.
  final LabNumber? value;

  /// Unit label.
  final String? unit;

  /// Lower reference bound.
  final LabNumber? refLow;

  /// Upper reference bound.
  final LabNumber? refHigh;

  /// Tested instant.
  final DateTime? testedAt;

  /// Next due civil date.
  final DateTime? nextDueDate;

  /// Free-form notes.
  final String? notes;

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'biomarker_key': biomarkerKey,
    'panel_name': panelName,
    'value': value?.formatFixed(),
    'unit': unit,
    'ref_low': refLow?.formatFixed(),
    'ref_high': refHigh?.formatFixed(),
    'tested_at': testedAt?.toUtc().toIso8601String(),
    'next_due_date': nextDueDate == null
        ? null
        : formatIsoCivilDate(nextDueDate!),
    'notes': notes,
  };

  /// Returns a copy with selected fields replaced.
  LabResultView copyWith({
    String? biomarkerKey,
    String? panelName,
    bool clearPanelName = false,
    LabNumber? value,
    String? unit,
    bool clearUnit = false,
    LabNumber? refLow,
    bool clearRefLow = false,
    LabNumber? refHigh,
    bool clearRefHigh = false,
    DateTime? testedAt,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    String? notes,
    bool clearNotes = false,
  }) => LabResultView(
    id: id,
    biomarkerKey: biomarkerKey ?? this.biomarkerKey,
    panelName: clearPanelName ? null : (panelName ?? this.panelName),
    value: value ?? this.value,
    unit: clearUnit ? null : (unit ?? this.unit),
    refLow: clearRefLow ? null : (refLow ?? this.refLow),
    refHigh: clearRefHigh ? null : (refHigh ?? this.refHigh),
    testedAt: testedAt ?? this.testedAt,
    nextDueDate: clearNextDueDate
        ? null
        : (nextDueDate ?? this.nextDueDate),
    notes: clearNotes ? null : (notes ?? this.notes),
  );
}

/// One point on a biomarker's trend line.
@immutable
class LabPoint {
  /// Creates a trend point.
  const LabPoint({required this.testedAt, required this.value});

  /// Tested instant.
  final DateTime testedAt;

  /// Measured value.
  final LabNumber value;
}

/// Direction of the latest delta.
enum TrendDirection {
  /// Latest value is above the previous test.
  up,

  /// Latest value is below the previous test.
  down,

  /// Latest value equals the previous test (or there is no delta).
  flat,
}

/// A biomarker's full trend: ordered points, latest delta and reference band.
@immutable
class LabSeries {
  /// Creates a series.
  const LabSeries({
    required this.biomarkerKey,
    required this.points,
    this.panelName,
    this.unit,
    this.refLow,
    this.refHigh,
    this.nextDueDate,
  });

  /// Biomarker key.
  final String biomarkerKey;

  /// Points ordered oldest → newest.
  final List<LabPoint> points;

  /// Panel name (latest non-null).
  final String? panelName;

  /// Unit label (latest non-null).
  final String? unit;

  /// Lower reference bound (latest non-null).
  final LabNumber? refLow;

  /// Upper reference bound (latest non-null).
  final LabNumber? refHigh;

  /// Next due civil date (latest non-null).
  final DateTime? nextDueDate;

  /// Latest measured point, if any.
  LabPoint? get latest => points.isEmpty ? null : points.last;

  /// Previous measured point, if any.
  LabPoint? get previous =>
      points.length < 2 ? null : points[points.length - 2];

  /// Exact delta between the latest and previous tests, if both exist.
  LabNumber? get delta {
    final last = latest;
    final prev = previous;
    if (last == null || prev == null) return null;
    return last.value.subtract(prev.value);
  }

  /// Direction of [delta].
  TrendDirection get direction {
    final change = delta;
    if (change == null || change.scaled == BigInt.zero) {
      return TrendDirection.flat;
    }
    return change.isNegative ? TrendDirection.down : TrendDirection.up;
  }

  /// True when the latest value falls outside the reference band; false when
  /// in range; null when there is no latest value or no reference bounds.
  bool? get outOfRange {
    final value = latest?.value;
    if (value == null) return null;
    final low = refLow;
    final high = refHigh;
    if (low == null && high == null) return null;
    if (low != null && value.compareTo(low) < 0) return true;
    if (high != null && value.compareTo(high) > 0) return true;
    return false;
  }

  /// True when at least one bound exists to draw a reference band.
  bool get hasReferenceBand => refLow != null || refHigh != null;
}

/// Groups flat lab rows by `biomarker_key` into ordered series (most recently
/// tested biomarker first) and fills each series' metadata from its newest row.
List<LabSeries> buildLabSeries(List<LabResultView> rows) {
  final grouped = <String, List<LabResultView>>{};
  for (final row in rows) {
    grouped.putIfAbsent(row.biomarkerKey, () => []).add(row);
  }
  final series = <LabSeries>[];
  for (final entry in grouped.entries) {
    final sortedRows = [...entry.value]
      ..sort((a, b) {
        final left = a.testedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = b.testedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return left.compareTo(right);
      });
    final points = <LabPoint>[];
    for (final row in sortedRows) {
      final value = row.value;
      if (value == null) continue;
      points.add(
        LabPoint(
          testedAt: row.testedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
          value: value,
        ),
      );
    }
    String? panelName;
    String? unit;
    LabNumber? refLow;
    LabNumber? refHigh;
    DateTime? nextDueDate;
    for (final row in sortedRows.reversed) {
      panelName ??= row.panelName;
      unit ??= row.unit;
      nextDueDate ??= row.nextDueDate;
      refLow ??= row.refLow;
      refHigh ??= row.refHigh;
    }
    series.add(
      LabSeries(
        biomarkerKey: entry.key,
        points: List.unmodifiable(points),
        panelName: panelName,
        unit: unit,
        refLow: refLow,
        refHigh: refHigh,
        nextDueDate: nextDueDate,
      ),
    );
  }
  series.sort((a, b) {
    final left = a.latest?.testedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final right = b.latest?.testedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return right.compareTo(left);
  });
  return series;
}

/// One structured biomarker row inside the Doctor Summary.
@immutable
class LabSummaryRow {
  /// Creates a structured summary row.
  const LabSummaryRow({
    required this.biomarkerKey,
    this.label,
    this.panelName,
    this.value,
    this.unit,
    this.refLow,
    this.refHigh,
    this.testedAt,
    this.flag,
  });

  /// Tolerant parse of a structured biomarker row.
  static LabSummaryRow? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    final key =
        (map['biomarker_key'] ?? map['key'] ?? map['code'])?.toString();
    final label = (map['label'] ?? map['name'] ?? map['biomarker_label'])
        ?.toString();
    if ((key == null || key.trim().isEmpty) &&
        (label == null || label.trim().isEmpty)) {
      return null;
    }
    return LabSummaryRow(
      biomarkerKey: (key ?? label!).trim(),
      label: label,
      panelName: (map['panel_name'] ?? map['panel'])?.toString(),
      value: map['value']?.toString(),
      unit: map['unit']?.toString(),
      refLow: (map['ref_low'] ?? map['reference_low'])?.toString(),
      refHigh: (map['ref_high'] ?? map['reference_high'])?.toString(),
      testedAt: (map['tested_at'] ?? map['tested'])?.toString(),
      flag: (map['flag'] ?? map['status'] ?? map['range_state'])?.toString(),
    );
  }

  /// Biomarker key.
  final String biomarkerKey;

  /// Server-localized label when present.
  final String? label;

  /// Panel name.
  final String? panelName;

  /// Measured value (decimal string).
  final String? value;

  /// Unit.
  final String? unit;

  /// Reference low.
  final String? refLow;

  /// Reference high.
  final String? refHigh;

  /// Tested date/instant.
  final String? testedAt;

  /// Server range flag (`in_range` / `out_of_range` / `high` / `low`).
  final String? flag;

  /// Whether the row is flagged outside the reference range.
  bool get isOutOfRange =>
      flag == 'out_of_range' || flag == 'high' || flag == 'low';

  /// Cache JSON.
  Map<String, Object?> toJson() => {
    'biomarker_key': biomarkerKey,
    if (label != null) 'label': label,
    if (panelName != null) 'panel_name': panelName,
    if (value != null) 'value': value,
    if (unit != null) 'unit': unit,
    if (refLow != null) 'ref_low': refLow,
    if (refHigh != null) 'ref_high': refHigh,
    if (testedAt != null) 'tested_at': testedAt,
    if (flag != null) 'flag': flag,
  };
}

/// The server Doctor Summary export
/// (`GET /api/v1/health/labs/summary?format=json&lang=`).
///
/// Supports the T-API-03 structured payload (biomarkers, patient, language,
/// generated_at) and falls back to the legacy Markdown-only body.
@immutable
class LabSummaryView {
  /// Creates a summary view.
  const LabSummaryView({
    required this.markdown,
    required this.disclaimer,
    this.rows = const [],
    this.patientName,
    this.generatedAt,
    this.language,
    this.title,
  });

  /// Maps a generated `LabSummaryResponse`.
  factory LabSummaryView.fromDto(LabSummaryResponse dto) =>
      LabSummaryView(markdown: dto.markdown, disclaimer: dto.disclaimer);

  /// Tolerant parse of `GET /api/v1/health/labs/summary` JSON or Markdown.
  static LabSummaryView? tryParseApi(Object? data, {String? language}) {
    if (data is Map) {
      final map = data.cast<String, Object?>();
      final markdown = (map['markdown'] ?? '') as String;
      final disclaimer = (map['disclaimer'] ?? '') as String;
      final rows = <LabSummaryRow>[];
      final rawRows = map['biomarkers'] ?? map['results'] ?? map['rows'];
      if (rawRows is List) {
        for (final item in rawRows) {
          final row = LabSummaryRow.tryParse(item);
          if (row != null) rows.add(row);
        }
      }
      String? patientName;
      final patient = map['patient'];
      if (patient is Map) {
        final p = patient.cast<String, Object?>();
        patientName =
            (p['name'] ?? p['full_name'] ?? p['display_name'])?.toString();
      } else if (patient is String) {
        patientName = patient;
      }
      if (rows.isEmpty && markdown.isEmpty && disclaimer.isEmpty) {
        return null;
      }
      return LabSummaryView(
        markdown: markdown,
        disclaimer: disclaimer,
        rows: List.unmodifiable(rows),
        patientName: patientName,
        generatedAt: (map['generated_at'] ?? map['computed_at'])?.toString(),
        language: (map['language'] ?? map['lang'] ?? language)?.toString(),
        title: map['title']?.toString(),
      );
    }
    if (data is String && data.trim().isNotEmpty) {
      return LabSummaryView(markdown: data, disclaimer: '');
    }
    return null;
  }

  /// Restores a summary from cached JSON.
  factory LabSummaryView.fromJson(Map<String, Object?> json) => LabSummaryView(
    markdown: (json['markdown'] as String?) ?? '',
    disclaimer: (json['disclaimer'] as String?) ?? '',
    rows: [
      for (final item in (json['biomarkers'] as List?) ?? const [])
        if (LabSummaryRow.tryParse(item) case final row?) row,
    ],
    patientName: json['patient_name'] as String?,
    generatedAt: json['generated_at'] as String?,
    language: json['language'] as String?,
    title: json['title'] as String?,
  );

  /// Clinician-ready Markdown table (legacy / fallback body).
  final String markdown;

  /// Server disclaimer footer.
  final String disclaimer;

  /// Structured biomarker rows when the backend returns JSON format.
  final List<LabSummaryRow> rows;

  /// Patient display name when provided.
  final String? patientName;

  /// Server generation instant.
  final String? generatedAt;

  /// Language of the server copy (`ar` / `en`).
  final String? language;

  /// Optional summary title.
  final String? title;

  /// True when structured rows are available.
  bool get hasStructured => rows.isNotEmpty;

  /// Markdown body with any duplicate disclaimer sentence stripped.
  String get bodyMarkdown {
    final trimmed = markdown.trim();
    final dis = disclaimer.trim();
    if (trimmed.isEmpty || dis.isEmpty) return trimmed;
    if (trimmed.endsWith(dis)) {
      return trimmed.substring(0, trimmed.length - dis.length).trim();
    }
    return trimmed.replaceAll(dis, '').trim();
  }

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'markdown': markdown,
    'disclaimer': disclaimer,
    'biomarkers': [for (final row in rows) row.toJson()],
    if (patientName != null) 'patient_name': patientName,
    if (generatedAt != null) 'generated_at': generatedAt,
    if (language != null) 'language': language,
    if (title != null) 'title': title,
  };
}

/// Formats a civil date as `YYYY-MM-DD`.
String formatIsoCivilDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = date.year.toString().padLeft(4, '0');
  return '$year-${two(date.month)}-${two(date.day)}';
}
