/// Daily Energy Readiness view states (Doc 03 §3.2, TASK-303B plan D3/D20).
///
/// No readiness HTTP route exists today (plan evidence E6), so the truthful
/// production state is [ManualReadiness] — the Doc 03 §3.2-7 zero-hardware
/// mode. The [CalibratingReadiness] and [ComputedReadiness] faces are fully
/// implemented widgets driven by this sealed state once the backend route
/// lands (follow-up F1).
library;

/// One weighted component of the readiness breakdown (Doc 03 §3.2-1..5).
enum ReadinessComponentKind {
  /// Sleep duration contribution (full mode 35 %, calibration 70 %).
  sleepDuration,

  /// Sleep architecture & timing consistency (20 %).
  sleepArchitecture,

  /// HRV anomaly ratio (25 %).
  hrvAnomaly,

  /// Resting heart rate deviation (10 %).
  restingHeartRate,

  /// Subjective calibration input (full mode 10 %, calibration 30 %).
  subjectiveCalibration,
}

/// One weighted breakdown row.
class ReadinessComponent {
  /// Creates a breakdown row.
  const ReadinessComponent({required this.kind, required this.weightPct});

  /// Component identity.
  final ReadinessComponentKind kind;

  /// Weight in the readiness score.
  final int weightPct;
}

/// Tier-3 health anomaly flags (Doc 03 §3.2 "Urgent Health Anomaly Flagging").
enum ReadinessAnomaly {
  /// Multi-day sleep deprivation (under 5 hours consecutive nights).
  sleepDeprivation,

  /// Acute RHR elevation (+10 bpm above baseline).
  rhrSpike,

  /// Omitted essential medical regimen.
  missedCriticalRegimen,
}

/// The readiness ring's sealed state.
sealed class ReadinessState {
  const ReadinessState();

  /// Ring value 0–100, or null while calibrating (no score yet).
  double? get ringValue;
}

/// Zero-hardware manual mode: the 2-second 1–5 subjective morning slider plus
/// optional manual sleep hours (Doc 03 §3.2-7).
final class ManualReadiness extends ReadinessState {
  /// Creates the manual readiness state.
  const ManualReadiness({required this.subjective, this.manualSleepHours});

  /// Subjective energy rating 1–5 (clamped when displayed).
  final int subjective;

  /// Optional manual sleep hours.
  final double? manualSleepHours;

  /// Clamped rating.
  int get clampedSubjective =>
      subjective < 1 ? 1 : (subjective > 5 ? 5 : subjective);

  @override
  double get ringValue => clampedSubjective * 20.0;

  /// Cache JSON.
  Map<String, Object?> toJson() => {
    'subjective': clampedSubjective,
    if (manualSleepHours != null) 'sleep_hours': manualSleepHours,
  };

  /// Rehydrates cached manual state; null when malformed.
  static ManualReadiness? fromJson(Map<String, Object?> json) {
    final subjective = json['subjective'];
    if (subjective is! int) return null;
    final sleep = json['sleep_hours'];
    return ManualReadiness(
      subjective: subjective.clamp(1, 5),
      manualSleepHours: sleep is num ? sleep.toDouble() : null,
    );
  }
}

/// Days 1–6 baseline calibration face (Doc 03 §3.2-6): no score yet, calm
/// "Calibrating Baseline (Day X/7)" badge (weights sleep 70 % + check-in 30 %).
final class CalibratingReadiness extends ReadinessState {
  /// Creates the calibrating face.
  const CalibratingReadiness({required this.day});

  /// Calibration day 1–7.
  final int day;

  /// Baseline calibration window length (Doc 03 §3.2-6).
  static const int baselineDays = 7;

  /// Clamped day for display.
  int get clampedDay => day < 1 ? 1 : (day > baselineDays ? baselineDays : day);

  @override
  double? get ringValue => null;
}

/// Full readiness face computed from biometrics.
final class ComputedReadiness extends ReadinessState {
  /// Creates the computed readiness state.
  const ComputedReadiness({
    required this.score,
    required this.isCalibrating,
    required this.calibratingDay,
    required this.components,
    required this.anomalies,
  });

  /// Component weights for the full 7-day baseline mode (Doc 03 §3.2-1..5).
  static const List<ReadinessComponent> fullComponents = [
    ReadinessComponent(
      kind: ReadinessComponentKind.sleepDuration,
      weightPct: 35,
    ),
    ReadinessComponent(
      kind: ReadinessComponentKind.sleepArchitecture,
      weightPct: 20,
    ),
    ReadinessComponent(kind: ReadinessComponentKind.hrvAnomaly, weightPct: 25),
    ReadinessComponent(
      kind: ReadinessComponentKind.restingHeartRate,
      weightPct: 10,
    ),
    ReadinessComponent(
      kind: ReadinessComponentKind.subjectiveCalibration,
      weightPct: 10,
    ),
  ];

  /// Component weights while calibrating Days 1–6 (sleep 70 % + check-in 30 %).
  static const List<ReadinessComponent> calibrationComponents = [
    ReadinessComponent(
      kind: ReadinessComponentKind.sleepDuration,
      weightPct: 70,
    ),
    ReadinessComponent(
      kind: ReadinessComponentKind.subjectiveCalibration,
      weightPct: 30,
    ),
  ];

  /// Readiness score 0–100.
  final int score;

  /// Whether the score was computed during calibration Days 1–6.
  final bool isCalibrating;

  /// Calibration day when [isCalibrating].
  final int? calibratingDay;

  /// Weighted breakdown rows.
  final List<ReadinessComponent> components;

  /// Tier-3 anomaly flags.
  final List<ReadinessAnomaly> anomalies;

  @override
  double get ringValue => score.clamp(0, 100).toDouble();

  /// Clamped score for display.
  int get clampedScore => score.clamp(0, 100);
}
