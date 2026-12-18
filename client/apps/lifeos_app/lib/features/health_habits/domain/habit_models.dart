/// Domain records for the Gradual Habit Engine views (TASK-303B plan D6–D8).
///
/// The mapper isolates the generated wire DTOs (`api_client` `HabitDto`,
/// `ProgressionDto`, `UnlockCriteriaDto`) from the widgets, and tolerantly
/// reads the T-API-03 extended fields (`today`, structured `unlock`,
/// `history_14d`, `active`) without touching generated code.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';

/// Backend-provided unlock explanation for an incubated habit.
class UnlockCriteriaView {
  /// Creates the unlock criteria view.
  const UnlockCriteriaView({
    required this.activeBuilding,
    required this.criteria,
    required this.stabilityThresholdPct,
    this.code,
    this.continuousTargetDays = 0,
    this.blocking = const [],
  });

  /// Maps the wire DTO.
  factory UnlockCriteriaView.fromDto(UnlockCriteriaDto dto) =>
      UnlockCriteriaView(
        activeBuilding: dto.activeBuilding,
        criteria: dto.criteria,
        stabilityThresholdPct: dto.stabilityThresholdPct,
      );

  /// Tolerant parse of structured `unlock`/`unlock_explanation` JSON.
  static UnlockCriteriaView? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    int asInt(Object? value, int fallback) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value.trim()) ?? fallback;
      return fallback;
    }

    final blockingRaw = map['blocking'] ?? map['blocking_habits'];
    final blocking = <String>[];
    if (blockingRaw is List) {
      for (final item in blockingRaw) {
        if (item is String && item.trim().isNotEmpty) {
          blocking.add(item.trim());
        } else if (item is Map) {
          final title = item['title'] ?? item['name'] ?? item['habit_title'];
          if (title is String && title.trim().isNotEmpty) {
            blocking.add(title.trim());
          }
        }
      }
    }
    final criteria =
        (map['criteria'] ?? map['message'] ?? map['explanation'] ?? '')
            .toString();
    final hasStructuredFields =
        map.containsKey('code') ||
        map.containsKey('stability_threshold_pct') ||
        map.containsKey('active_building') ||
        map.containsKey('continuous_target_days');
    if (!hasStructuredFields && criteria.trim().isEmpty) return null;
    return UnlockCriteriaView(
      activeBuilding: asInt(map['active_building'], 0),
      criteria: criteria,
      stabilityThresholdPct: asInt(map['stability_threshold_pct'], 80),
      code: map['code'] as String?,
      continuousTargetDays: asInt(map['continuous_target_days'], 0),
      blocking: List.unmodifiable(blocking),
    );
  }

  /// Building habits currently occupying the Capacity Cap.
  final int activeBuilding;

  /// Human-readable unlocking explanation from the backend.
  final String criteria;

  /// Stability threshold (%) the criteria refer to.
  final int stabilityThresholdPct;

  /// Machine code of the structured unlock rule, when supplied.
  final String? code;

  /// Continuous target-volume days still needed to free a slot.
  final int continuousTargetDays;

  /// Habits currently blocking the slot (structured titles when supplied).
  final List<String> blocking;

  /// Serialises the wire shape (base `UnlockCriteriaDto` keys plus the
  /// structured extensions tolerated by older backends).
  Map<String, Object?> toJson() => {
    'active_building': activeBuilding,
    'criteria': criteria,
    'stability_threshold_pct': stabilityThresholdPct,
    if (code != null) 'code': code,
    if (continuousTargetDays > 0)
      'continuous_target_days': continuousTargetDays,
    if (blocking.isNotEmpty) 'blocking': blocking,
  };
}

/// Progression projection for the ladder and consistency readouts.
class ProgressionView {
  /// Creates the progression view.
  const ProgressionView({
    required this.consecutiveMisses,
    required this.consistency14dPct,
    required this.continuousTargetDays,
    required this.nextStage,
    required this.sproutVolumeIncreaseMinPct,
    required this.sproutVolumeIncreaseMaxPct,
  });

  /// Maps the wire DTO.
  factory ProgressionView.fromDto(ProgressionDto dto) => ProgressionView(
    consecutiveMisses: dto.consecutiveMisses,
    consistency14dPct: ExactDecimal.tryParse(dto.consistency14dPct),
    continuousTargetDays: dto.continuousTargetDays,
    nextStage: dto.nextStage == null
        ? null
        : HabitStage.fromWire(dto.nextStage),
    sproutVolumeIncreaseMinPct: dto.sproutVolumeIncreaseMinPct,
    sproutVolumeIncreaseMaxPct: dto.sproutVolumeIncreaseMaxPct,
  );

  /// Consecutive missed days at the evaluation date.
  final int consecutiveMisses;

  /// Trailing 14-day execution consistency (exact decimal %).
  final ExactDecimal? consistency14dPct;

  /// Continuous target-volume days accumulated in Rooted.
  final int continuousTargetDays;

  /// Next lifecycle stage the ladder can reach.
  final HabitStage? nextStage;

  /// Advisory sprout volume expansion lower bound (+25 %).
  final int? sproutVolumeIncreaseMinPct;

  /// Advisory sprout volume expansion upper bound (+50 %).
  final int? sproutVolumeIncreaseMaxPct;

  /// Whether two consecutive misses occurred (friction audit prompt —
  /// Doc 03 §3.3 table).
  bool get needsFrictionAudit => consecutiveMisses >= 2;
}

/// A habit row in the Health & Habits Deep View.
class HabitCard {
  /// Creates a habit card.
  const HabitCard({
    required this.id,
    required this.title,
    required this.pillarId,
    required this.stage,
    required this.momentumScore,
    required this.progression,
    required this.anchorEvent,
    required this.seedAction,
    required this.targetAction,
    required this.unlockExplanation,
    required this.primaryCategoryId,
    this.todayStatus,
    this.todayDate,
    this.todayLoggedAt,
    this.active = true,
    this.history14d = const {},
  });

  /// Maps the generated `HabitDto`.
  factory HabitCard.fromDto(HabitDto dto) => HabitCard(
    id: dto.id,
    title: dto.title,
    pillarId: dto.pillarId,
    stage: HabitStage.fromWire(dto.stage),
    momentumScore:
        ExactDecimal.tryParse(dto.momentumScore) ?? ExactDecimal.fromInt(0),
    progression: ProgressionView.fromDto(dto.progression),
    anchorEvent: dto.anchorEvent,
    seedAction: dto.seedAction,
    targetAction: dto.targetAction,
    unlockExplanation: dto.unlockExplanation == null
        ? null
        : UnlockCriteriaView.fromDto(dto.unlockExplanation!),
    primaryCategoryId: dto.primaryCategoryId,
  );

  /// Tolerant parse of a habit wire map including T-API-03 extensions
  /// (`today`, structured `unlock`, `history_14d`, `active`).
  static HabitCard? fromApiJson(Map<String, Object?> json) {
    try {
      final dto = HabitDto.fromJson(_normalizeHabitJson(json));
      if (dto == null) return null;
      final base = HabitCard.fromDto(dto);

      HabitCheckInStatus? todayStatus;
      String? todayDate;
      String? todayLoggedAt;
      final todayRaw = json['today'];
      if (todayRaw is Map) {
        final today = todayRaw.cast<String, Object?>();
        todayStatus = _statusFromWire(today['status']);
        todayDate = today['date'] as String?;
        todayLoggedAt = (today['logged_at'] ?? today['loggedAt']) as String?;
      } else if (todayRaw is String) {
        todayStatus = _statusFromWire(todayRaw);
      }
      todayStatus ??= _statusFromWire(json['today_status']);
      todayDate ??= json['today_date'] as String?;
      todayLoggedAt ??= json['today_logged_at'] as String?;

      var unlock = base.unlockExplanation;
      final unlockRaw = json['unlock'] ?? json['unlock_explanation'];
      if (unlockRaw is Map) {
        final parsedUnlock = UnlockCriteriaView.tryFromJson(unlockRaw);
        if (parsedUnlock != null) unlock = parsedUnlock;
      }

      final history = <String, HabitCheckInStatus>{};
      final historyRaw = json['history_14d'] ?? json['history'];
      if (historyRaw is List) {
        for (final item in historyRaw) {
          if (item is Map) {
            final date = item['date'];
            final status = _statusFromWire(item['status']);
            if (date is String && status != null) {
              history[date] = status;
            }
          }
        }
      } else if (historyRaw is Map) {
        for (final entry in historyRaw.entries) {
          final status = _statusFromWire(entry.value);
          if (status != null) history[entry.key.toString()] = status;
        }
      }

      final activeRaw = json['active'];
      final archivedRaw = json['archived'];
      final active = activeRaw is bool
          ? activeRaw
          : (archivedRaw is! bool || !archivedRaw);

      return base.copyWith(
        unlockExplanation: unlock,
        clearUnlock: unlock == null,
        todayStatus: todayStatus,
        clearTodayStatus: todayStatus == null,
        todayDate: todayDate,
        todayLoggedAt: todayLoggedAt,
        active: active,
        history14d: Map.unmodifiable(history),
      );
    } on Object {
      return null;
    }
  }

  /// Backfills fields that became required in the generated DTO so cached
  /// rows written by older builds still rehydrate.
  static Map<String, Object?> _normalizeHabitJson(
    Map<String, Object?> json,
  ) {
    final normalized = Map<String, Object?>.of(json);
    final active = normalized['active'];
    final archived = normalized['archived'];
    if (active == null) {
      normalized['active'] = archived is! bool || !archived;
    }
    normalized['archived'] ??= false;
    final todayRaw = normalized['today'];
    final fallbackDateRaw = normalized['today_date'];
    final fallbackDate = fallbackDateRaw is String && fallbackDateRaw.isNotEmpty
        ? fallbackDateRaw
        : '1970-01-01';
    if (todayRaw is Map) {
      final today = Map<String, Object?>.of(todayRaw.cast<String, Object?>());
      final date = today['date'];
      if (date is! String || date.isEmpty) today['date'] = fallbackDate;
      normalized['today'] = today;
    } else if (todayRaw is String) {
      normalized['today'] = <String, Object?>{
        'date': fallbackDate,
        'status': todayRaw,
      };
    } else {
      normalized['today'] = <String, Object?>{'date': fallbackDate};
    }
    final unlockRaw = normalized['unlock_explanation'];
    if (unlockRaw is Map) {
      final unlock = Map<String, Object?>.of(unlockRaw.cast<String, Object?>());
      unlock['blocking'] ??= const <Object?>[];
      unlock['code'] ??= '';
      unlock['continuous_target_days'] ??= 0;
      normalized['unlock_explanation'] = unlock;
    }
    return normalized;
  }

  static HabitCheckInStatus? _statusFromWire(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase();
    for (final status in HabitCheckInStatus.values) {
      if (status.wireValue == normalized) return status;
    }
    return null;
  }

  /// Rehydrates a cached wire JSON map.
  static HabitCard? fromJson(Map<String, Object?> json) =>
      HabitCard.fromApiJson(json);

  /// Habit primary key.
  final String id;

  /// Habit name.
  final String title;

  /// Owning life pillar UUID.
  final String pillarId;

  /// Lifecycle stage.
  final HabitStage stage;

  /// 21-day Exponential Momentum Score (exact, 0–100).
  final ExactDecimal momentumScore;

  /// Progression projection.
  final ProgressionView progression;

  /// BJ Fogg anchor event.
  final String? anchorEvent;

  /// Under-two-minute micro action (Seed phase).
  final String? seedAction;

  /// Full operational volume (Rooted / Maintenance).
  final String? targetAction;

  /// Present when the habit waits in the incubator.
  final UnlockCriteriaView? unlockExplanation;

  /// Optional cross-module category tag.
  final String? primaryCategoryId;

  /// Today's single check-in status when the backend reports it.
  final HabitCheckInStatus? todayStatus;

  /// Civil date (`YYYY-MM-DD`) that [todayStatus] belongs to.
  final String? todayDate;

  /// Instant today's check-in was logged.
  final String? todayLoggedAt;

  /// Whether the habit is active (false once paused/archived).
  final bool active;

  /// Trailing 14-day check-in statuses keyed by civil date.
  final Map<String, HabitCheckInStatus> history14d;

  /// True when the habit was paused/archived server-side.
  bool get isArchived => !active;

  /// History status for a specific civil date, preferring [history14d] and
  /// falling back to today's status.
  HabitCheckInStatus? statusForDate(String dateIso) {
    final fromHistory = history14d[dateIso];
    if (fromHistory != null) return fromHistory;
    if (todayDate == null || todayDate == dateIso) return todayStatus;
    return null;
  }

  /// Returns a copy with selected fields replaced.
  HabitCard copyWith({
    String? title,
    String? anchorEvent,
    String? seedAction,
    String? targetAction,
    HabitStage? stage,
    UnlockCriteriaView? unlockExplanation,
    bool clearUnlock = false,
    HabitCheckInStatus? todayStatus,
    bool clearTodayStatus = false,
    String? todayDate,
    bool clearTodayDate = false,
    String? todayLoggedAt,
    bool clearTodayLoggedAt = false,
    bool? active,
    Map<String, HabitCheckInStatus>? history14d,
    ExactDecimal? momentumScore,
    ProgressionView? progression,
  }) => HabitCard(
    id: id,
    title: title ?? this.title,
    pillarId: pillarId,
    stage: stage ?? this.stage,
    momentumScore: momentumScore ?? this.momentumScore,
    progression: progression ?? this.progression,
    anchorEvent: anchorEvent ?? this.anchorEvent,
    seedAction: seedAction ?? this.seedAction,
    targetAction: targetAction ?? this.targetAction,
    unlockExplanation: clearUnlock
        ? null
        : (unlockExplanation ?? this.unlockExplanation),
    primaryCategoryId: primaryCategoryId,
    todayStatus: clearTodayStatus ? null : (todayStatus ?? this.todayStatus),
    todayDate: clearTodayDate ? null : (todayDate ?? this.todayDate),
    todayLoggedAt: clearTodayLoggedAt
        ? null
        : (todayLoggedAt ?? this.todayLoggedAt),
    active: active ?? this.active,
    history14d: history14d ?? this.history14d,
  );

  /// Serializes the wire shape (pure JSON maps; round-trips through
  /// `HabitDto.fromJson`, extended keys are tolerated by older backends).
  Map<String, Object?> toJson() => {
    'anchor_event': anchorEvent,
    'id': id,
    'momentum_score': momentumScore.format(),
    'pillar_id': pillarId,
    'primary_category_id': primaryCategoryId,
    'progression': ProgressionDto(
      consecutiveMisses: progression.consecutiveMisses,
      consistency14dPct: progression.consistency14dPct?.format(),
      continuousTargetDays: progression.continuousTargetDays,
      nextStage: progression.nextStage?.wireValue,
      sproutVolumeIncreaseMaxPct: progression.sproutVolumeIncreaseMaxPct,
      sproutVolumeIncreaseMinPct: progression.sproutVolumeIncreaseMinPct,
    ).toJson(),
    'seed_action': seedAction,
    'stage': stage.wireValue,
    'target_action': targetAction,
    'title': title,
    'active': active,
    'unlock_explanation': unlockExplanation?.toJson(),
    if (unlockExplanation != null) 'unlock': unlockExplanation!.toJson(),
    if (todayStatus != null || todayDate != null)
      'today': {
        'date': todayDate,
        'status': todayStatus?.wireValue,
        'logged_at': todayLoggedAt,
      },
    if (history14d.isNotEmpty)
      'history_14d': [
        for (final entry in history14d.entries)
          {'date': entry.key, 'status': entry.value.wireValue},
      ],
  };
}
