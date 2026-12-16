/// Sleep/HRV trend series derived from on-device HealthKit samples
/// (TASK-303B plan D4; Pigeon `BiometricHealthService.fetchRecentSamples`).
library;

import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';

/// One plotted biometric observation.
class TrendPoint {
  /// Creates a trend point.
  const TrendPoint({required this.at, required this.value});

  /// Observation timestamp.
  final DateTime at;

  /// Observation value (hours for sleep, milliseconds for HRV).
  final double value;
}

/// A chronological series of observations.
class TrendSeries {
  /// Creates a trend series.
  const TrendSeries({required this.points});

  /// Points sorted ascending by time.
  final List<TrendPoint> points;

  /// Whether at least one point exists.
  bool get isNotEmpty => points.isNotEmpty;

  /// Most recent value, when any.
  double? get latest => points.isEmpty ? null : points.last.value;

  /// First value, when any.
  double? get first => points.isEmpty ? null : points.first.value;

  /// Percent change between first and latest; null when fewer than two
  /// points exist or the baseline is zero (no delta to report).
  double? get changePct {
    if (points.length < 2) return null;
    final start = first;
    final end = latest;
    if (start == null || end == null || start == 0) return null;
    return ((end - start) / start) * 100;
  }
}

/// The two trend series rendered as sparklines (Doc 01 §5-34 sleep/HRV).
class HealthTrends {
  /// Creates the trend bundle.
  const HealthTrends({
    required this.sleepHours,
    required this.hrvMs,
    this.observedSource,
  });

  /// Sleep duration series (hours per night).
  final TrendSeries sleepHours;

  /// HRV series (milliseconds, RMSSD preferred then SDNN).
  final TrendSeries hrvMs;

  /// Data source identifier reported by the bridge (e.g. `apple_healthkit`).
  final String? observedSource;

  /// Whether any series has data to plot.
  bool get hasData => sleepHours.isNotEmpty || hrvMs.isNotEmpty;
}

/// Maps raw Pigeon sample maps into the sleep/HRV trend bundle.
///
/// Recognized wire metric types (backend `MetricType::as_str`):
/// `sleep_stage_core`, `sleep_stage_deep`, `sleep_stage_rem` (hours — awake
/// excluded) and `hrv_rmssd` / `hrv_sdnn` (milliseconds).
HealthTrends? mapSamplesToTrends(List<Map<String, Object?>> samples) {
  final sleepByNight = <DateTime, double>{};
  final hrvPoints = <TrendPoint>[];
  String? source;
  for (final sample in samples) {
    final metric = sample['metricType'];
    final recordedAtIso = sample['recordedAtIso'];
    final valueRaw = sample['value'];
    if (metric is! String || recordedAtIso is! String) continue;
    final at = DateTime.tryParse(recordedAtIso);
    if (at == null) continue;
    final parsed = _parseNumber(valueRaw);
    if (parsed == null) continue;
    if (sample['source'] case final String s when s.isNotEmpty) {
      source ??= s;
    }
    if (metric == 'hrv_rmssd' || metric == 'hrv_sdnn') {
      hrvPoints.add(TrendPoint(at: at.toUtc(), value: parsed));
    } else if (metric == 'sleep_stage_core' ||
        metric == 'sleep_stage_deep' ||
        metric == 'sleep_stage_rem') {
      // Awake stages are excluded (sleep = core + deep + rem only, matching
      // the backend readiness query); nights are grouped noon-to-noon in the
      // user's local time zone so a night is never split across dates.
      final local = at.toLocal();
      final noon = DateTime(local.year, local.month, local.day, 12);
      final night = local.isBefore(noon)
          ? noon.subtract(const Duration(days: 1))
          : noon;
      sleepByNight[night] = (sleepByNight[night] ?? 0) + parsed;
    }
  }
  if (sleepByNight.isEmpty && hrvPoints.isEmpty) return null;
  final sleepPoints =
      sleepByNight.entries
          .map((entry) => TrendPoint(at: entry.key, value: entry.value))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
  hrvPoints.sort((a, b) => a.at.compareTo(b.at));
  return HealthTrends(
    sleepHours: TrendSeries(points: sleepPoints),
    hrvMs: TrendSeries(points: hrvPoints),
    observedSource: source,
  );
}

double? _parseNumber(Object? raw) {
  if (raw is num) return raw.toDouble();
  if (raw is String) return ExactDecimal.tryParse(raw)?.toDouble();
  return null;
}
