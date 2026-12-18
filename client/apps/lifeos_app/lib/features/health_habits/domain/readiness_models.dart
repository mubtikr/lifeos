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
  subjectiveCalibration;

  /// Parses a wire `kind` value, or null when unknown.
  static ReadinessComponentKind? tryFromWire(String? raw) {
    if (raw == null) return null;
    return switch (raw.trim().toLowerCase()) {
      'sleep_duration' || 'sleepduration' => sleepDuration,
      'sleep_architecture' || 'sleeparchitecture' => sleepArchitecture,
      'hrv_anomaly' || 'hrvanomaly' || 'hrv' => hrvAnomaly,
      'resting_heart_rate' ||
      'restingheartrate' ||
      'rhr' => restingHeartRate,
      'subjective_calibration' ||
      'subjectivecalibration' ||
      'subjective' => subjectiveCalibration,
      _ => null,
    };
  }
}

/// One weighted breakdown row.
class ReadinessComponent {
  /// Creates a breakdown row.
  const ReadinessComponent({
    required this.kind,
    required this.weightPct,
    this.score,
    this.contribution,
  });

  /// Tolerant parse of a wire breakdown row.
  static ReadinessComponent? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    final kind = ReadinessComponentKind.tryFromWire(
      (map['kind'] ?? map['code'] ?? map['type']) as String?,
    );
    if (kind == null) return null;
    final weight = _num(map['weight_pct'] ?? map['weight']);
    final score = _num(map['score'] ?? map['value']);
    final contribution = _num(map['contribution'] ?? map['contribution_pct']);
    return ReadinessComponent(
      kind: kind,
      weightPct: weight?.round() ?? 0,
      score: score?.round().clamp(0, 100),
      contribution: contribution?.round(),
    );
  }

  static num? _num(Object? value) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value.trim());
    return null;
  }

  /// Component identity.
  final ReadinessComponentKind kind;

  /// Weight in the readiness score.
  final int weightPct;

  /// Real component score 0–100 when returned by the backend.
  final int? score;

  /// Weighted contribution to the total score when returned.
  final int? contribution;

  /// Cache JSON.
  Map<String, Object?> toJson() => {
    'kind': switch (kind) {
      ReadinessComponentKind.sleepDuration => 'sleep_duration',
      ReadinessComponentKind.sleepArchitecture => 'sleep_architecture',
      ReadinessComponentKind.hrvAnomaly => 'hrv_anomaly',
      ReadinessComponentKind.restingHeartRate => 'resting_heart_rate',
      ReadinessComponentKind.subjectiveCalibration => 'subjective_calibration',
    },
    'weight_pct': weightPct,
    if (score != null) 'score': score,
    if (contribution != null) 'contribution': contribution,
  };
}

/// Tier-3 health anomaly flags (Doc 03 §3.2 "Urgent Health Anomaly Flagging").
enum ReadinessAnomaly {
  /// Multi-day sleep deprivation (under 5 hours consecutive nights).
  sleepDeprivation,

  /// Acute RHR elevation (+10 bpm above baseline).
  rhrSpike,

  /// Omitted essential medical regimen.
  missedCriticalRegimen;

  /// Parses a wire anomaly code, or null when unknown.
  static ReadinessAnomaly? tryFromWire(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    if (normalized.contains('sleep_deprivation') ||
        normalized.contains('sleep_deprived') ||
        normalized.contains('short_sleep')) {
      return sleepDeprivation;
    }
    if (normalized.contains('rhr_spike') ||
        normalized.contains('resting_heart') ||
        normalized.contains('rhr_elevat')) {
      return rhrSpike;
    }
    if (normalized.contains('missed_critical') ||
        normalized.contains('missed_medication') ||
        normalized.contains('missed_regimen')) {
      return missedCriticalRegimen;
    }
    return null;
  }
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
  const ManualReadiness({
    required this.subjective,
    this.manualSleepHours,
    this.date,
  });

  /// Subjective energy rating 1–5 (clamped when displayed).
  final int subjective;

  /// Optional manual sleep hours.
  final double? manualSleepHours;

  /// Civil date (`YYYY-MM-DD`) the rating belongs to when known.
  final String? date;

  /// Clamped rating.
  int get clampedSubjective =>
      subjective < 1 ? 1 : (subjective > 5 ? 5 : subjective);

  @override
  double get ringValue => clampedSubjective * 20.0;

  /// Cache JSON.
  Map<String, Object?> toJson() => {
    'subjective': clampedSubjective,
    if (manualSleepHours != null) 'sleep_hours': manualSleepHours,
    if (date != null) 'date': date,
  };

  /// Rehydrates cached manual state; null when malformed.
  static ManualReadiness? fromJson(Map<String, Object?> json) {
    final subjective = json['subjective'];
    if (subjective is! num) return null;
    final sleep = json['sleep_hours'];
    final date = json['date'];
    return ManualReadiness(
      subjective: subjective.toInt().clamp(1, 5),
      manualSleepHours: sleep is num ? sleep.toDouble() : null,
      date: date is String ? date : null,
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

/// Tolerant parser for `GET /api/v1/health/readiness?date=` — accepts both
/// the structured T-API-03 payload and older/simpler shapes, returning null
/// when the body carries no actionable readiness state.
ReadinessState? parseReadinessApi(Map<String, Object?> json) {
  num? asNum(Object? value) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value.trim());
    return null;
  }

  final date = json['date'] is String ? json['date']! as String : null;
  final mode = (json['mode'] as String?)?.trim().toLowerCase();
  final scoreNum = asNum(json['score']);
  final subjectiveNum = asNum(
    json['subjective_score'] ?? json['subjective'] ?? json['check_in'],
  );
  final sleepNum = asNum(json['sleep_hours'] ?? json['sleep_hours_total']);
  final isCalibrating = json['is_calibrating'] == true;
  final calibratingDayNum = asNum(
    json['calibrating_day'] ?? json['calibration_day'],
  );

  final looksCalibrating = mode == 'calibrating' || isCalibrating;
  if (looksCalibrating && scoreNum == null) {
    return CalibratingReadiness(
      day: calibratingDayNum?.round() ?? 1,
    );
  }

  final looksManual =
      mode == 'manual' ||
      mode == 'subjective' ||
      (scoreNum == null && subjectiveNum != null);
  if (looksManual) {
    if (subjectiveNum == null) return null;
    return ManualReadiness(
      subjective: subjectiveNum.round().clamp(1, 5),
      manualSleepHours: sleepNum?.toDouble(),
      date: date,
    );
  }

  if (scoreNum == null) return null;

  final components = <ReadinessComponent>[];
  final rawComponents = json['components'];
  if (rawComponents is List) {
    for (final item in rawComponents) {
      final parsed = ReadinessComponent.tryFromJson(item);
      if (parsed != null) components.add(parsed);
    }
  }

  final anomalies = <ReadinessAnomaly>[];
  final rawAnomalies = json['anomalies'] ?? json['flags'];
  if (rawAnomalies is List) {
    for (final item in rawAnomalies) {
      String? code;
      if (item is Map) {
        code =
            (item['code'] ?? item['type'] ?? item['message_code']) as String?;
      } else if (item is String) {
        code = item;
      }
      final anomaly = ReadinessAnomaly.tryFromWire(code);
      if (anomaly != null && !anomalies.contains(anomaly)) {
        anomalies.add(anomaly);
      }
    }
  }

  final calibrating = looksCalibrating || calibratingDayNum != null;
  final fallbackComponents = calibrating
      ? ComputedReadiness.calibrationComponents
      : ComputedReadiness.fullComponents;
  return ComputedReadiness(
    score: scoreNum.round().clamp(0, 100),
    isCalibrating: calibrating,
    calibratingDay: calibratingDayNum?.round(),
    components: components.isEmpty ? fallbackComponents : components,
    anomalies: anomalies,
  );
}

/// Serialises a [ReadinessState] for the encrypted offline cache.
Map<String, Object?> readinessToJson(ReadinessState state) => switch (state) {
  final ManualReadiness manual => {'type': 'manual', ...manual.toJson()},
  final CalibratingReadiness calibrating => {
    'type': 'calibrating',
    'day': calibrating.day,
  },
  final ComputedReadiness computed => {
    'type': 'computed',
    'score': computed.score,
    'is_calibrating': computed.isCalibrating,
    'calibrating_day': computed.calibratingDay,
    'components': [for (final c in computed.components) c.toJson()],
    'anomalies': [
      for (final a in computed.anomalies)
        switch (a) {
          ReadinessAnomaly.sleepDeprivation => 'sleep_deprivation',
          ReadinessAnomaly.rhrSpike => 'rhr_spike',
          ReadinessAnomaly.missedCriticalRegimen => 'missed_critical_regimen',
        },
    ],
  },
};

/// Restores a cached readability state from [readinessToJson].
ReadinessState? readinessFromJson(Map<String, Object?> json) {
  // Legacy manual cache rows carried no `type` key.
  final type = (json['type'] as String?)?.trim().toLowerCase() ?? 'manual';
  switch (type) {
    case 'manual':
      return ManualReadiness.fromJson(json);
    case 'calibrating':
      final day = json['day'];
      return CalibratingReadiness(day: day is num ? day.toInt() : 1);
    case 'computed':
      return parseReadinessApi(json);
    default:
      return parseReadinessApi(json);
  }
}
