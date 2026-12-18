/// War Room view models (TASK-405, T-W6-02, Doc 01 §6B).
///
/// Immutable values shared by the gateway, cache, repository, controller and
/// presentation layers. Durations are seconds; no monetary values appear.
library;

/// The rail sections of the Strategy War Room (Doc 01 §6B-24).
enum WarRoomSection {
  /// Today's day timeline.
  today,

  /// The 7-day weekly strategy timeline.
  weeklyWarRoom,

  /// Memory Timeline (facts and linked notes).
  memoryTimeline,

  /// ClickUp workspaces and external tasks.
  clickupWorkspaces,

  /// Opens the Finance deep view.
  financeLedger,

  /// Opens the Health & Habits deep view.
  healthHabits,

  /// Opens the Knowledge deep view.
  knowledgeLibrary,

  /// Opens Connectors & Settings (Grace Mode, Memory Inspector, export).
  connectorsSettings,
}

/// The module screens the rail can open outside the War Room canvas.
enum WarRoomModule {
  /// Today home (Highlight lock flow).
  today,

  /// Finance deep view.
  finance,

  /// Health & Habits deep view.
  health,

  /// Knowledge deep view.
  knowledge,

  /// Connectors & Settings.
  settings,

  /// Memory Inspector.
  memoryInspector,
}

/// Day/Week switch for the center comparison grid.
enum WarRoomViewMode {
  /// Single-day comparison.
  day,

  /// Seven-day comparison.
  week,
}

/// Inspector segments (Assistant / Proposals / Review).
enum WarRoomInspectorTab {
  /// Briefing, time breakdown and linked notes.
  assistant,

  /// AI Supervisor Schedule Queue.
  proposals,

  /// Weekly Strategy Review.
  review,
}

/// One planned Highlight on a day's timeline.
class WarRoomHighlight {
  /// Creates a planned Highlight anchor.
  const WarRoomHighlight({
    required this.title,
    this.category = '',
    this.status = 'locked',
    this.start,
    this.end,
  });

  /// Builds a Highlight from the telemetry summary payload.
  factory WarRoomHighlight.fromJson(Map<String, Object?> json) {
    return WarRoomHighlight(
      title: _stringOf(json, const ['title']) ?? '',
      category: _stringOf(json, const ['category']) ?? '',
      status: _stringOf(json, const ['status']) ?? 'locked',
      start: DateTime.tryParse(
        _stringOf(json, const [
              'scheduled_start',
              'scheduledStart',
              'start',
              'start_iso',
            ]) ??
            '',
      ),
      end: DateTime.tryParse(
        _stringOf(json, const [
              'scheduled_end',
              'scheduledEnd',
              'end',
              'end_iso',
            ]) ??
            '',
      ),
    );
  }

  /// The non-negotiable itself.
  final String title;

  /// `urgency`, `satisfaction` or `joy`.
  final String category;

  /// `locked` or `completed`.
  final String status;

  /// Optional scheduled window start (RFC 3339).
  final DateTime? start;

  /// Optional scheduled window end (RFC 3339).
  final DateTime? end;

  /// Serializes for the encrypted War Room cache.
  Map<String, Object?> toJson() => {
    'title': title,
    'category': category,
    'status': status,
    if (start != null) 'scheduled_start': start!.toIso8601String(),
    if (end != null) 'scheduled_end': end!.toIso8601String(),
  };
}

/// One prayer anchor logged on a day.
class WarRoomPrayerAnchor {
  /// Creates a prayer anchor marker.
  const WarRoomPrayerAnchor({required this.name, this.status = '', this.at});

  /// Parses a prayer log entry (`prayer_name`/`name`, `status`, optional time).
  factory WarRoomPrayerAnchor.fromJson(Map<String, Object?> json) {
    return WarRoomPrayerAnchor(
      name: _stringOf(json, const ['prayer_name', 'name']) ?? '',
      status: _stringOf(json, const ['status']) ?? '',
      at: DateTime.tryParse(
        _stringOf(json, const [
              'logged_at',
              'loggedAt',
              'prayed_at',
              'prayedAt',
              'time',
              'at',
            ]) ??
            '',
      ),
    );
  }

  /// fajr | dhuhr | asr | maghrib | isha.
  final String name;

  /// congregation | ontime | late | missed.
  final String status;

  /// Optional logged timestamp when the backend provides one.
  final DateTime? at;

  /// Serializes for the encrypted War Room cache.
  Map<String, Object?> toJson() => {
    'prayer_name': name,
    'status': status,
    if (at != null) 'logged_at': at!.toIso8601String(),
  };
}

/// One block-level telemetry session from `GET /telemetry/sessions/timeline`.
class WarRoomTimeBlock {
  /// Creates a telemetry block.
  const WarRoomTimeBlock({
    required this.start,
    required this.end,
    this.focusClass = 'other',
    this.durationSec = 0,
    this.title = '',
    this.appBundleId,
    this.sanitizedDomain,
  });

  /// Parses a block from the timeline payload (snake or camel keys).
  factory WarRoomTimeBlock.fromJson(Map<String, Object?> json) {
    final start = DateTime.tryParse(
      _stringOf(json, const ['start', 'start_iso', 'started_at']) ?? '',
    );
    final end = DateTime.tryParse(
      _stringOf(json, const ['end', 'end_iso', 'ended_at']) ?? '',
    );
    final resolvedStart = start ?? DateTime.fromMillisecondsSinceEpoch(0);
    final resolvedEnd = end ?? resolvedStart;
    return WarRoomTimeBlock(
      start: resolvedStart,
      end: resolvedEnd,
      focusClass:
          _stringOf(json, const [
            'focus_class',
            'focusClass',
            'class',
            'kind',
          ]) ??
          'other',
      durationSec: _intOf(json['duration_sec'] ?? json['durationSec']),
      title: _stringOf(json, const ['title', 'app_title']) ?? '',
      appBundleId: _stringOf(json, const ['app_bundle_id', 'appBundleId']),
      sanitizedDomain: _stringOf(json, const [
        'sanitized_domain',
        'sanitizedDomain',
      ]),
    );
  }

  /// Block start instant.
  final DateTime start;

  /// Block end instant.
  final DateTime end;

  /// `deep_work`, `work_maintenance`, `drift` or `other`.
  final String focusClass;

  /// Backend-reported duration; falls back to `end - start`.
  final int durationSec;

  /// Optional sanitized title.
  final String title;

  /// Sanitized app bundle identifier when available.
  final String? appBundleId;

  /// Sanitized domain (no paths or query strings) when available.
  final String? sanitizedDomain;

  /// Effective duration in seconds.
  int get seconds {
    if (durationSec > 0) return durationSec;
    final diff = end.difference(start).inSeconds;
    return diff > 0 ? diff : 0;
  }

  /// Serializes for the encrypted War Room cache.
  Map<String, Object?> toJson() => {
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'focus_class': focusClass,
    'duration_sec': durationSec,
    if (title.isNotEmpty) 'title': title,
    if (appBundleId != null) 'app_bundle_id': appBundleId,
    if (sanitizedDomain != null) 'sanitized_domain': sanitizedDomain,
  };
}

/// One calendar day: actual passive telemetry vs planned anchors.
class WarRoomDay {
  /// Creates a day row.
  const WarRoomDay({
    required this.date,
    this.deepWorkSec = 0,
    this.workMaintenanceSec = 0,
    this.driftSec = 0,
    this.otherSec = 0,
    this.totalSec = 0,
    this.laserActive = false,
    this.laserStartedAt,
    this.highlight,
    this.prayers = const [],
    this.blocks = const [],
  });

  /// Builds a day from `GET /api/v1/telemetry/sessions/summary?date=`.
  factory WarRoomDay.fromSummaryJson(
    Map<String, Object?> json, {
    required DateTime fallbackDate,
    List<WarRoomPrayerAnchor> prayers = const [],
  }) {
    final parsedDate =
        DateTime.tryParse(_stringOf(json, const ['date']) ?? '') ??
        fallbackDate;
    final laser = json['laser'];
    final laserMap = laser is Map ? Map<String, Object?>.from(laser) : null;
    final highlight = json['highlight'];
    final rawPrayers = json['prayers'] ?? json['prayer_logs'];
    final resolvedPrayers = prayers.isNotEmpty
        ? prayers
        : rawPrayers is List
        ? [
            for (final entry in rawPrayers)
              if (entry is Map)
                WarRoomPrayerAnchor.fromJson(
                  Map<String, Object?>.from(entry),
                ),
          ]
        : const <WarRoomPrayerAnchor>[];
    final rawBlocks = json['blocks'];
    return WarRoomDay(
      date: parsedDate,
      deepWorkSec: _intOf(
        json['deep_work_sec'] ?? json['deepWorkSec'],
      ),
      workMaintenanceSec: _intOf(
        json['work_maintenance_sec'] ?? json['workMaintenanceSec'],
      ),
      driftSec: _intOf(json['drift_sec'] ?? json['driftSec']),
      otherSec: _intOf(json['other_sec'] ?? json['otherSec']),
      totalSec: _intOf(json['total_sec'] ?? json['totalSec']),
      laserActive: laserMap != null
          ? (laserMap['active'] as bool? ?? true)
          : laser == true,
      laserStartedAt: laserMap != null
          ? DateTime.tryParse(
              _stringOf(laserMap, const [
                    'started_at',
                    'startedAt',
                    'start',
                  ]) ??
                  '',
            )
          : null,
      highlight: highlight is Map
          ? WarRoomHighlight.fromJson(Map<String, Object?>.from(highlight))
          : null,
      prayers: resolvedPrayers,
      blocks: rawBlocks is List
          ? [
              for (final entry in rawBlocks)
                if (entry is Map)
                  WarRoomTimeBlock.fromJson(Map<String, Object?>.from(entry)),
            ]
          : const [],
    );
  }

  /// Restores a day from the War Room cache.
  factory WarRoomDay.fromJson(Map<String, Object?> json) =>
      WarRoomDay.fromSummaryJson(
        {
          ...json,
          'prayers': json['prayers'],
          'blocks': json['blocks'],
          'laser': json['laser_active'] == true
              ? {'active': true, 'started_at': json['laser_started_at']}
              : json['laser'],
        },
        fallbackDate:
            DateTime.tryParse(json['date'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  /// A day row with no data yet.
  factory WarRoomDay.empty(DateTime date) => WarRoomDay(date: date);

  /// Calendar day.
  final DateTime date;

  /// Deep Work seconds.
  final int deepWorkSec;

  /// Work Maintenance seconds.
  final int workMaintenanceSec;

  /// Drift / distraction seconds.
  final int driftSec;

  /// Unclassified seconds.
  final int otherSec;

  /// Total tracked seconds.
  final int totalSec;

  /// True while a Laser session is active.
  final bool laserActive;

  /// Start instant of the active Laser session, when one exists.
  final DateTime? laserStartedAt;

  /// The day's locked Highlight (planned), when one exists.
  final WarRoomHighlight? highlight;

  /// Prayer anchors logged on the day.
  final List<WarRoomPrayerAnchor> prayers;

  /// Block-level telemetry sessions for the time grid.
  final List<WarRoomTimeBlock> blocks;

  /// Focused work seconds (deep work + work maintenance).
  int get focusedSec => deepWorkSec + workMaintenanceSec;

  /// Tracked seconds, falling back to the component sum.
  int get trackedSec => totalSec > 0
      ? totalSec
      : deepWorkSec + workMaintenanceSec + driftSec + otherSec;

  /// True when the daemon reported any telemetry for the day.
  bool get hasActual => trackedSec > 0 || blocks.isNotEmpty;

  /// True when a Highlight or prayer anchor is planned for the day.
  bool get hasPlanned => highlight != null || prayers.isNotEmpty;

  /// True when neither actual telemetry nor planned anchors exist.
  bool get isEmpty => !hasActual && !hasPlanned;

  /// Share of tracked time that went to focused work (0..1).
  double get focusShare => trackedSec > 0 ? focusedSec / trackedSec : 0;

  /// Number of planned anchors (Highlight + prayer logs).
  int get anchorCount => (highlight == null ? 0 : 1) + prayers.length;

  /// Returns a copy with block-level telemetry attached.
  WarRoomDay withBlocks(List<WarRoomTimeBlock> value) => WarRoomDay(
    date: date,
    deepWorkSec: deepWorkSec,
    workMaintenanceSec: workMaintenanceSec,
    driftSec: driftSec,
    otherSec: otherSec,
    totalSec: totalSec,
    laserActive: laserActive,
    laserStartedAt: laserStartedAt,
    highlight: highlight,
    prayers: prayers,
    blocks: value,
  );

  /// Serializes for the encrypted War Room cache.
  Map<String, Object?> toJson() => {
    'date': _dateKey(date),
    'deep_work_sec': deepWorkSec,
    'work_maintenance_sec': workMaintenanceSec,
    'drift_sec': driftSec,
    'other_sec': otherSec,
    'total_sec': totalSec,
    'laser_active': laserActive,
    if (laserStartedAt != null)
      'laser_started_at': laserStartedAt!.toIso8601String(),
    if (highlight != null) 'highlight': highlight!.toJson(),
    'prayers': [
      for (final prayer in prayers) prayer.toJson(),
    ],
    'blocks': [
      for (final block in blocks) block.toJson(),
    ],
  };
}

/// One row inside a rendered Weekly Review insight card.
class WarRoomReviewCardRow {
  /// Creates a review card row.
  const WarRoomReviewCardRow({
    required this.label,
    required this.value,
    this.fraction,
  });

  /// Restores a row from JSON.
  factory WarRoomReviewCardRow.fromJson(Map<String, Object?> json) {
    final rawFraction =
        json['fraction'] ?? json['ratio'] ?? json['progress'] ?? json['score'];
    double? fraction;
    if (rawFraction is num) {
      fraction = rawFraction > 1
          ? (rawFraction / 100).clamp(0.0, 1.0)
          : rawFraction.toDouble();
    } else if (rawFraction is String) {
      final parsed = num.tryParse(rawFraction);
      if (parsed != null) {
        fraction = parsed > 1
            ? (parsed / 100).clamp(0.0, 1.0)
            : parsed.toDouble();
      }
    }
    return WarRoomReviewCardRow(
      label: _stringOf(json, const ['label', 'name', 'title', 'key']) ?? '',
      value:
          _stringOf(json, const [
            'value',
            'display',
            'text',
            'score',
            'current',
          ]) ??
          '',
      fraction: fraction,
    );
  }

  /// Row label.
  final String label;

  /// Row value (already human readable or a raw number).
  final String value;

  /// Optional 0..1 momentum/score fraction for a bar.
  final double? fraction;

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'label': label,
    'value': value,
    if (fraction != null) 'fraction': fraction,
  };
}

/// One structured insight card attached to a briefing or weekly review.
class WarRoomReviewCard {
  /// Creates an insight card.
  const WarRoomReviewCard({
    required this.kind,
    this.title = '',
    this.body = '',
    this.rows = const [],
  });

  /// Tolerant parser: accepts `type`/`kind`, title/headline, prose and rows
  /// from `items`/`pillars`/`metrics`/`rows` or nested `data`/`payload`.
  factory WarRoomReviewCard.fromJson(Map<String, Object?> json) {
    final kind =
        _stringOf(json, const ['type', 'kind', 'card_type', 'cardType']) ??
        'insight';
    final title = _stringOf(json, const ['title', 'headline', 'heading']) ?? '';
    final body =
        _stringOf(json, const [
          'message',
          'body',
          'summary',
          'text',
          'detail',
          'content',
        ]) ??
        '';
    final rows = <WarRoomReviewCardRow>[];
    const rowKeys = [
      'rows',
      'items',
      'pillars',
      'metrics',
      'entries',
      'data_points',
      'dataPoints',
    ];
    for (final key in rowKeys) {
      final value = json[key];
      if (value is List) {
        for (final entry in value) {
          if (entry is Map) {
            final row = WarRoomReviewCardRow.fromJson(
              Map<String, Object?>.from(entry),
            );
            if (row.label.isNotEmpty || row.value.isNotEmpty) rows.add(row);
          }
        }
      }
    }
    final payload = json['data'] ?? json['payload'];
    if (payload is Map) {
      for (final entry in payload.entries) {
        final value = entry.value;
        if (value is String || value is num || value is bool) {
          rows.add(
            WarRoomReviewCardRow(
              label: entry.key.toString(),
              value: value.toString(),
              fraction: value is num
                  ? (value > 1
                        ? (value / 100).clamp(0.0, 1.0)
                        : value.toDouble())
                  : null,
            ),
          );
        }
      }
    }
    const reserved = {
      'type',
      'kind',
      'card_type',
      'cardType',
      'title',
      'headline',
      'heading',
      'message',
      'body',
      'summary',
      'text',
      'detail',
      'content',
      'data',
      'payload',
      ...rowKeys,
    };
    if (rows.isEmpty) {
      for (final entry in json.entries) {
        if (reserved.contains(entry.key)) continue;
        final value = entry.value;
        if (value is String || value is num || value is bool) {
          rows.add(
            WarRoomReviewCardRow(
              label: entry.key,
              value: value.toString(),
            ),
          );
        }
      }
    }
    return WarRoomReviewCard(kind: kind, title: title, body: body, rows: rows);
  }

  /// Card discriminator (`weekly_scorecard`, `supervisor_proposal`,
  /// `mcp_approval`, `acquisition_roi`, …).
  final String kind;

  /// Optional backend title.
  final String title;

  /// Optional prose body.
  final String body;

  /// Structured rows/bars.
  final List<WarRoomReviewCardRow> rows;

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'type': kind,
    if (title.isNotEmpty) 'title': title,
    if (body.isNotEmpty) 'body': body,
    'rows': [
      for (final row in rows) row.toJson(),
    ],
  };
}

/// The latest System 2 Weekly Strategy Review.
class WarRoomStrategyReview {
  /// Creates a strategy review view model.
  const WarRoomStrategyReview({
    required this.weekStart,
    required this.message,
    int cardCount = 0,
    this.cards = const [],
    this.generatedAt,
  }) : _cardCount = cardCount < 0 ? 0 : cardCount;

  /// Parses a review from the latest/run payload.
  factory WarRoomStrategyReview.fromJson(Map<String, Object?> json) {
    final rawCards = json['cards'];
    final cards = rawCards is List
        ? [
            for (final entry in rawCards)
              if (entry is Map)
                WarRoomReviewCard.fromJson(
                  Map<String, Object?>.from(entry),
                ),
          ]
        : const <WarRoomReviewCard>[];
    return WarRoomStrategyReview(
      weekStart: _stringOf(json, const ['week_start', 'weekStart']) ?? '',
      message: _stringOf(json, const ['message', 'summary']) ?? '',
      cardCount: cards.length,
      cards: cards,
      generatedAt: DateTime.tryParse(
        _stringOf(json, const ['generated_at', 'generatedAt']) ?? '',
      ),
    );
  }

  /// Monday of the reviewed week (`YYYY-MM-DD`).
  final String weekStart;

  /// Heavy-tier summary prose.
  final String message;

  final int _cardCount;

  /// Structured inline insight cards attached to the review.
  final List<WarRoomReviewCard> cards;

  /// Generation instant when the backend reports one.
  final DateTime? generatedAt;

  /// Number of structured inline cards attached to the review.
  int get cardCount => cards.isNotEmpty ? cards.length : _cardCount;

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'week_start': weekStart,
    'message': message,
    'cards': [
      for (final card in cards) card.toJson(),
    ],
    if (generatedAt != null) 'generated_at': generatedAt!.toIso8601String(),
  };
}

/// Outcome of `POST /api/v1/ai/weekly-review/run` (200 or 202 deferred).
class WarRoomReviewRun {
  /// Creates a review run outcome.
  const WarRoomReviewRun({
    required this.status,
    this.review,
    this.reason,
    this.quotaUsedPct,
    this.retryAfterSeconds,
    this.resetsAt,
  });

  /// Parses the 200 completed / 202 deferred payload tolerantly.
  factory WarRoomReviewRun.fromJson(Map<String, Object?> json) {
    final status = _stringOf(json, const ['status']) ?? 'completed';
    final rawReview = json['review'];
    return WarRoomReviewRun(
      status: status,
      review: rawReview is Map
          ? WarRoomStrategyReview.fromJson(
              Map<String, Object?>.from(rawReview),
            )
          : null,
      reason: _stringOf(json, const ['reason']),
      quotaUsedPct: _intOrNull(json['quota_used_pct'] ?? json['quotaUsedPct']),
      retryAfterSeconds: _intOrNull(
        json['retry_after_seconds'] ?? json['retryAfterSeconds'],
      ),
      resetsAt: DateTime.tryParse(
        _stringOf(json, const ['resets_at', 'resetsAt']) ?? '',
      ),
    );
  }

  /// `completed`, `deferred` or another backend status.
  final String status;

  /// Review produced inline on a 200 completed run.
  final WarRoomStrategyReview? review;

  /// Deferred reason when quota is exhausted.
  final String? reason;

  /// Percentage of the daily LLM quota already used.
  final int? quotaUsedPct;

  /// Seconds until the next attempt is allowed.
  final int? retryAfterSeconds;

  /// Quota reset instant when provided.
  final DateTime? resetsAt;

  /// True when the run was deferred (HTTP 202).
  bool get isDeferred => status == 'deferred';

  /// True when the run completed synchronously.
  bool get isCompleted => status == 'completed';
}

/// One linked book/note shown in the inspector and Memory Timeline.
class WarRoomLinkedNote {
  /// Creates a linked note reference.
  const WarRoomLinkedNote({
    required this.title,
    this.subtitle = '',
    this.source = 'knowledge',
    this.at,
  });

  /// Parses a cached note.
  factory WarRoomLinkedNote.fromJson(Map<String, Object?> json) {
    final subtitle = _stringOf(json, const [
      'subtitle',
      'item_type',
      'itemType',
      'pillar_key',
      'pillarKey',
    ]);
    return WarRoomLinkedNote(
      title: _stringOf(json, const ['title', 'fact_text']) ?? '',
      subtitle: subtitle ?? '',
      source: _stringOf(json, const ['source', 'source_type']) ?? 'knowledge',
      at: DateTime.tryParse(
        _stringOf(json, const [
              'at',
              'created_at',
              'createdAt',
              'updated_at',
              'logged_at',
            ]) ??
            '',
      ),
    );
  }

  /// Note or book title.
  final String title;

  /// Secondary line (type, pillar or provenance key).
  final String subtitle;

  /// `knowledge` or `memory`.
  final String source;

  /// Optional chronological marker for the timeline.
  final DateTime? at;

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'title': title,
    'subtitle': subtitle,
    'source': source,
    if (at != null) 'at': at!.toIso8601String(),
  };
}

/// One ClickUp workspace/task row for the ClickUp Workspaces section.
class WarRoomClickUpTask {
  /// Creates an external task row.
  const WarRoomClickUpTask({
    required this.title,
    required this.workspaceTag,
    required this.status,
    this.dueAt,
    this.id,
    this.priority,
    this.url,
  });

  /// Parses a task from the connector payload.
  factory WarRoomClickUpTask.fromJson(Map<String, Object?> json) {
    return WarRoomClickUpTask(
      id: _stringOf(json, const ['id', 'task_id', 'taskId']),
      title: _stringOf(json, const ['title', 'name']) ?? '',
      workspaceTag:
          _stringOf(json, const [
            'workspace_tag',
            'workspaceTag',
            'workspace',
          ]) ??
          '',
      status: _stringOf(json, const ['status']) ?? 'open',
      dueAt: DateTime.tryParse(
        _stringOf(json, const ['due_at', 'dueAt', 'due_date']) ?? '',
      ),
      priority: _stringOf(json, const ['priority']),
      url: _stringOf(json, const ['url', 'task_url']),
    );
  }

  /// Task title.
  final String title;

  /// Isolated workspace tag (Work vs Private).
  final String workspaceTag;

  /// Lifecycle status.
  final String status;

  /// Optional deadline.
  final DateTime? dueAt;

  /// External task id when present.
  final String? id;

  /// Optional priority key.
  final String? priority;

  /// Optional task URL.
  final String? url;

  /// True when the task is finished.
  bool get isDone =>
      status == 'done' || status == 'completed' || status == 'closed';

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'title': title,
    'workspace_tag': workspaceTag,
    'status': status,
    if (dueAt != null) 'due_at': dueAt!.toIso8601String(),
    if (id != null) 'id': id,
    if (priority != null) 'priority': priority,
    if (url != null) 'url': url,
  };
}

/// One calendar timeline entry (`owned|external|busy|proposal`).
class WarRoomTimelineEntry {
  /// Creates a calendar timeline entry.
  const WarRoomTimelineEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.location,
    this.editable = false,
  });

  /// Tolerant parser for `/calendar/timeline` entries.
  factory WarRoomTimelineEntry.fromJson(Map<String, Object?> json) {
    final start = DateTime.tryParse(
      _stringOf(json, const ['start', 'start_iso', 'startIso']) ?? '',
    );
    final end = DateTime.tryParse(
      _stringOf(json, const ['end', 'end_iso', 'endIso']) ?? '',
    );
    final resolvedStart = start ?? DateTime.fromMillisecondsSinceEpoch(0);
    return WarRoomTimelineEntry(
      id: _stringOf(json, const ['id']) ?? '',
      kind: _stringOf(json, const ['kind', 'type']) ?? 'busy',
      title: _stringOf(json, const ['title', 'summary']) ?? '',
      start: resolvedStart,
      end: end ?? resolvedStart,
      allDay: json['all_day'] as bool? ?? json['allDay'] as bool? ?? false,
      location: _stringOf(json, const ['location']),
      editable: json['editable'] as bool? ?? false,
    );
  }

  /// Stable entry id.
  final String id;

  /// `owned`, `external`, `busy` or `proposal`.
  final String kind;

  /// Entry title.
  final String title;

  /// Start instant.
  final DateTime start;

  /// End instant.
  final DateTime end;

  /// True for all-day entries.
  final bool allDay;

  /// Optional location.
  final String? location;

  /// Whether LifeOS owns and may edit the entry.
  final bool editable;

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind,
    'title': title,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'all_day': allDay,
    if (location != null) 'location': location,
    'editable': editable,
  };
}

/// One aggregate dashboard payload (`GET /api/v1/war-room/dashboard`).
class WarRoomDashboardData {
  /// Creates a dashboard payload.
  const WarRoomDashboardData({
    required this.days,
    required this.inspector,
    this.timeline = const [],
  });

  /// Seven days ending on the requested `week_end`.
  final List<WarRoomDay> days;

  /// Inspector (briefing, review, notes, tasks).
  final WarRoomInspectorData inspector;

  /// Optional calendar timeline entries for the week.
  final List<WarRoomTimelineEntry> timeline;
}

/// A single day's System 2 briefing (cached by the backend where supported).
class WarRoomBriefingData {
  /// Creates briefing data.
  const WarRoomBriefingData({
    this.message,
    this.date,
    this.generatedAt,
    this.cached = false,
    this.cards = const [],
  });

  /// Tolerant parser for `GET/POST /ai/briefing*` payloads.
  factory WarRoomBriefingData.fromJson(Map<String, Object?> json) {
    final rawCards = json['cards'];
    final message = _stringOf(json, const ['message', 'summary']);
    return WarRoomBriefingData(
      message: message?.trim().isEmpty ?? true ? null : message,
      date: _stringOf(json, const ['date']),
      generatedAt: DateTime.tryParse(
        _stringOf(json, const ['generated_at', 'generatedAt']) ?? '',
      ),
      cached: json['cached'] as bool? ?? false,
      cards: rawCards is List
          ? [
              for (final entry in rawCards)
                if (entry is Map)
                  WarRoomReviewCard.fromJson(
                    Map<String, Object?>.from(entry),
                  ),
            ]
          : const [],
    );
  }

  /// Briefing prose, when generated.
  final String? message;

  /// Civil day the briefing belongs to (`YYYY-MM-DD`).
  final String? date;

  /// Generation instant when reported.
  final DateTime? generatedAt;

  /// True when the backend served the cached briefing.
  final bool cached;

  /// Structured cards attached to the briefing.
  final List<WarRoomReviewCard> cards;
}

/// Everything the right inspector renders (System 2 context).
class WarRoomInspectorData {
  /// Creates inspector data.
  const WarRoomInspectorData({
    this.briefingMessage,
    this.briefingDate,
    this.briefingGeneratedAt,
    this.briefingCached = false,
    this.briefingCards = const [],
    this.linkedNotes = const [],
    this.latestReview,
    this.clickupTasks = const [],
  });

  /// Restores inspector data from the cache.
  factory WarRoomInspectorData.fromJson(Map<String, Object?> json) {
    final rawNotes = json['linked_notes'];
    final rawTasks = json['clickup_tasks'];
    final rawBriefing = json['briefing'];
    final rawReview = json['latest_review'];
    final briefingMap = rawBriefing is Map
        ? Map<String, Object?>.from(rawBriefing)
        : null;
    final rawBriefingCards = briefingMap?['cards'];
    return WarRoomInspectorData(
      briefingMessage: briefingMap != null
          ? _stringOf(briefingMap, const ['message'])
          : _stringOf(json, const ['briefing_message']),
      briefingDate: briefingMap != null
          ? _stringOf(briefingMap, const ['date'])
          : _stringOf(json, const ['briefing_date']),
      briefingGeneratedAt: briefingMap != null
          ? DateTime.tryParse(
              _stringOf(briefingMap, const ['generated_at', 'generatedAt']) ??
                  '',
            )
          : DateTime.tryParse(
              _stringOf(json, const [
                    'briefing_generated_at',
                    'briefingGeneratedAt',
                  ]) ??
                  '',
            ),
      briefingCached:
          briefingMap?['cached'] as bool? ?? json['briefing_cached'] == true,
      briefingCards: rawBriefingCards is List
          ? [
              for (final entry in rawBriefingCards)
                if (entry is Map)
                  WarRoomReviewCard.fromJson(
                    Map<String, Object?>.from(entry),
                  ),
            ]
          : const [],
      linkedNotes: rawNotes is List
          ? [
              for (final entry in rawNotes)
                if (entry is Map)
                  WarRoomLinkedNote.fromJson(
                    Map<String, Object?>.from(entry),
                  ),
            ]
          : const [],
      latestReview: rawReview is Map
          ? WarRoomStrategyReview.fromJson(
              Map<String, Object?>.from(rawReview),
            )
          : null,
      clickupTasks: rawTasks is List
          ? [
              for (final entry in rawTasks)
                if (entry is Map)
                  WarRoomClickUpTask.fromJson(
                    Map<String, Object?>.from(entry),
                  ),
            ]
          : const [],
    );
  }

  /// Empty inspector data.
  static const empty = WarRoomInspectorData();

  /// Latest System 2 morning briefing prose, when available.
  final String? briefingMessage;

  /// Civil date the briefing belongs to (`YYYY-MM-DD`).
  final String? briefingDate;

  /// Generation instant of the briefing when reported.
  final DateTime? briefingGeneratedAt;

  /// True when the backend served the briefing from its cache.
  final bool briefingCached;

  /// Structured insight cards attached to the briefing.
  final List<WarRoomReviewCard> briefingCards;

  /// Linked books/notes and memory facts.
  final List<WarRoomLinkedNote> linkedNotes;

  /// Latest Weekly Strategy Review, when one exists.
  final WarRoomStrategyReview? latestReview;

  /// ClickUp external tasks (ClickUp Workspaces section).
  final List<WarRoomClickUpTask> clickupTasks;

  /// True when nothing is available for the inspector yet.
  bool get isEmpty =>
      briefingMessage == null &&
      linkedNotes.isEmpty &&
      latestReview == null &&
      clickupTasks.isEmpty &&
      briefingCards.isEmpty;

  /// Returns a copy with the briefing context replaced.
  WarRoomInspectorData withBriefing(WarRoomBriefingData briefing) =>
      WarRoomInspectorData(
        briefingMessage: briefing.message,
        briefingDate: briefing.date,
        briefingGeneratedAt: briefing.generatedAt,
        briefingCached: briefing.cached,
        briefingCards: briefing.cards,
        linkedNotes: linkedNotes,
        latestReview: latestReview,
        clickupTasks: clickupTasks,
      );

  /// Returns a copy with ClickUp tasks replaced.
  WarRoomInspectorData withClickupTasks(List<WarRoomClickUpTask> tasks) =>
      WarRoomInspectorData(
        briefingMessage: briefingMessage,
        briefingDate: briefingDate,
        briefingGeneratedAt: briefingGeneratedAt,
        briefingCached: briefingCached,
        briefingCards: briefingCards,
        linkedNotes: linkedNotes,
        latestReview: latestReview,
        clickupTasks: tasks,
      );

  /// Serializes for the cache.
  Map<String, Object?> toJson() => {
    if (briefingMessage != null || briefingCards.isNotEmpty)
      'briefing': {
        if (briefingMessage != null) 'message': briefingMessage,
        if (briefingDate != null) 'date': briefingDate,
        if (briefingGeneratedAt != null)
          'generated_at': briefingGeneratedAt!.toIso8601String(),
        'cached': briefingCached,
        'cards': [
          for (final card in briefingCards) card.toJson(),
        ],
      },
    'linked_notes': [
      for (final note in linkedNotes) note.toJson(),
    ],
    if (latestReview != null) 'latest_review': latestReview!.toJson(),
    'clickup_tasks': [
      for (final task in clickupTasks) task.toJson(),
    ],
  };
}

String _dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

int _intOf(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

int? _intOrNull(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

String? _stringOf(Map<String, Object?> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
  }
  return null;
}
