/// Aggregate "today" health snapshot + wearable status models (T-API-03).
///
/// `GET /api/v1/health/today` and `GET /api/v1/health/wearables/status` are
/// parsed tolerantly so the UI stays truthful when the backend is older.
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart'
    show parseInstant;

/// Compact regimen summary for the Today's Health Strip.
class RegimenTodaySummary {
  /// Creates a regimen summary.
  const RegimenTodaySummary({
    required this.dosesTaken,
    required this.dosesTotal,
    this.nextDoseName,
    this.nextDoseAt,
  });

  /// Doses already logged today.
  final int dosesTaken;

  /// Doses scheduled today.
  final int dosesTotal;

  /// Name of the next pending dose, when known.
  final String? nextDoseName;

  /// Time of the next pending dose.
  final DateTime? nextDoseAt;

  /// Whether there are doses today.
  bool get hasDoses => dosesTotal > 0;

  /// Whether every scheduled dose was taken.
  bool get allDone => dosesTotal > 0 && dosesTaken >= dosesTotal;
}

/// Parsed `GET /api/v1/health/today` aggregate.
class HealthTodayAggregate {
  /// Creates an aggregate.
  const HealthTodayAggregate({
    required this.date,
    this.regimen,
    this.habitsDone = 0,
    this.habitsTotal = 0,
    this.alertCount = 0,
    this.alertCodes = const [],
    this.stockDueCount = 0,
  });

  /// Tolerant parse of the aggregate body.
  static HealthTodayAggregate? tryParse(Object? raw, {String? date}) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    int asInt(Object? value) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value.trim()) ?? 0;
      return 0;
    }

    final actionsRaw = map['actions'];
    final actions = actionsRaw is Map
        ? actionsRaw.cast<String, Object?>()
        : const <String, Object?>{};
    final dosesRaw = map['doses'] ?? map['regimen'];
    final doses = dosesRaw is Map
        ? dosesRaw.cast<String, Object?>()
        : const <String, Object?>{};
    final habitsRaw = map['habits'];
    final habits = habitsRaw is Map
        ? habitsRaw.cast<String, Object?>()
        : const <String, Object?>{};

    final dosesTaken = asInt(
      actions['doses_taken'] ?? doses['taken'] ?? map['doses_taken'] ?? 0,
    );
    final dosesTotal = asInt(
      actions['doses_total'] ?? doses['total'] ?? map['doses_total'] ?? 0,
    );
    final nextDoseRaw = actions['next_dose'] ?? doses['next_dose'];
    String? nextDoseName;
    DateTime? nextDoseAt;
    if (nextDoseRaw is Map) {
      final next = nextDoseRaw.cast<String, Object?>();
      nextDoseName =
          (next['name'] ?? next['regimen_name'] ?? next['title'])?.toString();
      nextDoseAt = parseInstant(
        (next['scheduled_for'] ?? next['at'] ?? next['time'])?.toString(),
      );
    } else if (nextDoseRaw is String) {
      nextDoseName = nextDoseRaw;
    }

    var habitsDone = asInt(
      habits['done'] ?? habits['completed'] ?? map['habits_done'] ?? 0,
    );
    var habitsTotal = asInt(
      habits['total'] ?? map['habits_total'] ?? 0,
    );
    if (habitsRaw is List) {
      habitsTotal = habitsRaw.length;
      habitsDone = 0;
      for (final item in habitsRaw) {
        if (item is Map && item['done'] == true) habitsDone += 1;
      }
    }

    final alertsRaw = map['alerts'];
    final alertCodes = <String>[];
    if (alertsRaw is List) {
      for (final item in alertsRaw) {
        if (item is String) {
          alertCodes.add(item);
        } else if (item is Map) {
          final code =
              (item['code'] ?? item['type'] ?? item['message_code'])?.toString();
          if (code != null) alertCodes.add(code);
        }
      }
    }

    return HealthTodayAggregate(
      date: (map['date'] as String?) ?? date ?? '',
      regimen: dosesTotal > 0 || dosesTaken > 0
          ? RegimenTodaySummary(
              dosesTaken: dosesTaken,
              dosesTotal: dosesTotal,
              nextDoseName: nextDoseName,
              nextDoseAt: nextDoseAt,
            )
          : null,
      habitsDone: habitsDone,
      habitsTotal: habitsTotal,
      alertCount: alertCodes.isEmpty ? asInt(map['alerts_count'] ?? 0) : alertCodes.length,
      alertCodes: List.unmodifiable(alertCodes),
      stockDueCount: asInt(map['stock_due_count'] ?? 0),
    );
  }

  /// Evaluated local date.
  final String date;

  /// Regimen compact summary, when today has doses.
  final RegimenTodaySummary? regimen;

  /// Habits completed today.
  final int habitsDone;

  /// Active habits today.
  final int habitsTotal;

  /// Number of urgent alerts reported by the aggregate.
  final int alertCount;

  /// Alert codes (`sleep_deprivation`, `ABSORPTION_CONFLICT`, …).
  final List<String> alertCodes;

  /// Regimens flagged refill-due today.
  final int stockDueCount;

  /// Whether the aggregate carries any meaningful data.
  bool get hasAnything =>
      (regimen?.hasDoses ?? false) || habitsTotal > 0 || alertCount > 0;
}

/// Real wearable connection status from `GET /health/wearables/status`.
class WearableStatusView {
  /// Creates a wearable status.
  const WearableStatusView({
    required this.connected,
    this.provider,
    this.lastSyncedAt,
    this.available = true,
    this.ingestTokenActive = false,
  });

  /// Tolerant parse.
  static WearableStatusView? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    final connectedRaw = map['connected'] ?? map['is_connected'];
    final status = (map['status'] as String?)?.trim().toLowerCase();
    final connected =
        connectedRaw is bool
            ? connectedRaw
            : (status == 'connected' ||
                status == 'active' ||
                status == 'granted');
    return WearableStatusView(
      connected: connected,
      provider:
          (map['provider'] ?? map['source'] ?? map['connection_type'])
              ?.toString(),
      lastSyncedAt: parseInstant(
        (map['last_synced_at'] ??
                map['last_sync_at'] ??
                map['last_synced'])
            ?.toString(),
      ),
      available: map['available'] != false,
      ingestTokenActive:
          map['ingest_token_active'] == true ||
          map['has_ingest_token'] == true ||
          map['token_active'] == true,
    );
  }

  /// Whether a health data source is connected.
  final bool connected;

  /// Connected provider (`apple_healthkit`, …).
  final String? provider;

  /// Last sync instant.
  final DateTime? lastSyncedAt;

  /// Whether the status endpoint is available on this backend.
  final bool available;

  /// Whether a custom ingest token exists.
  final bool ingestTokenActive;
}

/// Newly created custom ingest token (shown once, then copied).
class WearableIngestToken {
  /// Creates an ingest token.
  const WearableIngestToken({required this.token, this.createdAt});

  /// Tolerant parse.
  static WearableIngestToken? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    final token = (map['token'] ?? map['ingest_token'] ?? map['value'])
        ?.toString();
    if (token == null || token.isEmpty) return null;
    return WearableIngestToken(
      token: token,
      createdAt: parseInstant(
        (map['created_at'] ?? map['issued_at'])?.toString(),
      ),
    );
  }

  /// Bearer token value.
  final String token;

  /// Issue instant.
  final DateTime? createdAt;
}
