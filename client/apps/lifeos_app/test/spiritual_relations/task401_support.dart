/// Shared fakes and fixtures for the TASK-401 Deen & Relations suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:async';

import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_cache_store.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_repository.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';

/// Fixed-state controller used by goldens and screen-state widget tests.
class FixedDeenRelationsController extends DeenRelationsController {
  /// Creates a controller always resolving to [value].
  FixedDeenRelationsController(this.value);

  /// The fixed state.
  final DeenRelationsState value;

  @override
  Future<DeenRelationsState> build() async => value;
}

/// In-memory [SpiritualRelationsCache].
class MemorySpiritualCache implements SpiritualRelationsCache {
  /// Stored payloads.
  final Map<String, String> values = {};

  @override
  Future<String?> read(String suffix) async => values[suffix];

  @override
  Future<void> write(String suffix, String payload) async {
    values[suffix] = payload;
  }
}

/// Sample analytics payload with a gentle correlation.
PrayerAnalyticsView sampleAnalytics({bool withCorrelation = true}) =>
    PrayerAnalyticsView(
      from: '2026-12-10',
      to: '2026-12-16',
      heatStrip: const [
        HeatDay(date: '2026-12-10', performed: 5, missed: 0),
        HeatDay(date: '2026-12-11', performed: 4, missed: 1),
        HeatDay(date: '2026-12-12', performed: 3, missed: 0),
        HeatDay(date: '2026-12-13', performed: 5, missed: 0),
        HeatDay(date: '2026-12-14', performed: 2, missed: 1),
        HeatDay(date: '2026-12-15', performed: 4, missed: 0),
        HeatDay(date: '2026-12-16', performed: 2, missed: 1),
      ],
      pairedDays: withCorrelation ? 4 : 0,
      lateBedtimeDays: withCorrelation ? 2 : 0,
      fajrMissedOnLateDays: withCorrelation ? 1 : 0,
      missedRateOnLateDays: withCorrelation ? '50' : null,
      fajrMissedOtherDays: 0,
      missedRateOtherDays: withCorrelation ? '0' : null,
      fajrLoggedDays: withCorrelation ? 4 : 0,
    );

/// Sample cadence board (breached first, matching the backend ordering).
List<CadenceEntry> sampleCadence() => const [
  CadenceEntry(
    contact: RelativeContact(
      id: 'rel-1',
      name: 'Uncle Tarek',
      ring: Ring.closeKin,
      cadenceDays: 7,
      lastContactAt: null,
      notes: 'Prefers morning calls',
      communicationStyle: 'Phone',
    ),
    status: CadenceStatus.breached,
    daysSinceContact: 10,
    daysOverdue: 3,
  ),
  CadenceEntry(
    contact: RelativeContact(
      id: 'rel-2',
      name: 'Cousin Huda',
      ring: Ring.extendedKin,
      cadenceDays: 14,
      lastContactAt: null,
      notes: null,
      communicationStyle: null,
    ),
    status: CadenceStatus.dueSoon,
    daysSinceContact: 13,
    daysOverdue: 0,
  ),
  CadenceEntry(
    contact: RelativeContact(
      id: 'rel-3',
      name: 'Mama',
      ring: Ring.household,
      cadenceDays: 1,
      lastContactAt: null,
      notes: null,
      communicationStyle: null,
    ),
    status: CadenceStatus.ok,
    daysSinceContact: 0,
    daysOverdue: 0,
  ),
];

/// Sample Quran/Adhkar presets from the contract.
List<TinyHabitPreset> sampleTinyHabits() => const [
  TinyHabitPreset(
    key: 'quran_after_fajr',
    titleEn: '1 page of Quran after Fajr',
    titleAr: 'صفحة من القرآن بعد الفجر',
    anchorEvent: 'after_fajr',
    seedAction: 'Read 1 page of Quran',
  ),
  TinyHabitPreset(
    key: 'morning_adhkar_after_breakfast',
    titleEn: 'Morning Adhkar after breakfast',
    titleAr: 'أذكار الصباح بعد الفطور',
    anchorEvent: 'after_breakfast',
    seedAction: 'Read morning Adhkar',
  ),
];

/// Sample Zakat Hawl report (exact decimals as strings).
ZakatHawlReport sampleZakatReport({bool complete = true, bool due = true}) =>
    ZakatHawlReport(
      anchorDate: '2025-11-01',
      asOf: '2026-12-16',
      completionDate: '2026-10-21',
      hawlComplete: complete,
      daysRemaining: complete ? 0 : 42,
      liquidCash: '350000.0000',
      semiLiquid: '120000.5000',
      netZakatable: '470000.5000',
      nisabEgp: '100000.0000',
      zakatDue: due ? '11750.0125' : null,
      zakatRate: '0.025',
    );

/// Sample populated face.
DeenRelationsPopulated samplePopulated({ZakatHawlReport? zakatReport}) =>
    DeenRelationsPopulated(
      analytics: sampleAnalytics(),
      cadence: sampleCadence(),
      tinyHabits: sampleTinyHabits(),
      zakatReport: zakatReport,
    );

/// Sample offline face.
DeenRelationsOffline sampleOffline({ZakatHawlReport? zakatReport}) =>
    DeenRelationsOffline(
      analytics: sampleAnalytics(),
      cadence: sampleCadence(),
      tinyHabits: sampleTinyHabits(),
      zakatReport: zakatReport,
    );

/// In-memory repository with recorded capture calls and optional gates.
class FakeSpiritualRepository implements SpiritualRelationsRepository {
  /// Creates the fake.
  FakeSpiritualRepository({
    SpiritualSnapshot? snapshot,
    this.loadFailure,
    this.loadCompleter,
    this.zakatFailure = false,
  }) : snapshot =
           snapshot ??
           SpiritualSnapshot(
             analytics: sampleAnalytics(),
             cadence: sampleCadence(),
             tinyHabits: sampleTinyHabits(),
             offline: false,
           );

  /// Snapshot returned by [loadSnapshot].
  SpiritualSnapshot snapshot;

  /// When set, [loadSnapshot] throws it.
  final SpiritualFailure? loadFailure;

  /// When set, [loadSnapshot] awaits it before returning.
  final Completer<void>? loadCompleter;

  /// When true, [calculateZakat] throws a [SpiritualFailure].
  final bool zakatFailure;

  /// Number of times [loadSnapshot] was called.
  int loadCount = 0;

  /// Recorded prayer log calls.
  final List<Map<String, Object?>> prayerCalls = [];

  /// Optional gate for the prayer log call (double-tap guard tests).
  Completer<bool>? prayerGate;

  /// When true, [logPrayer] throws a [SpiritualFailure].
  bool prayerFailure = false;

  /// Recorded interaction calls.
  final List<Map<String, Object?>> interactionCalls = [];

  /// Recorded add-relative calls.
  final List<Map<String, Object?>> addCalls = [];

  /// Recorded zakat calls.
  final List<Map<String, Object?>> zakatCalls = [];

  /// Optional gate for the interaction call (double-tap guard tests).
  Completer<void>? interactionGate;

  /// Optional gate for the add-relative call.
  Completer<void>? addGate;

  @override
  Future<SpiritualSnapshot> loadSnapshot() async {
    loadCount += 1;
    final gate = loadCompleter;
    if (gate != null) await gate.future;
    final failure = loadFailure;
    if (failure != null) throw failure;
    return snapshot;
  }

  @override
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  }) async {
    prayerCalls.add({
      'date': date,
      'prayer': prayer.wireValue,
      'status': status.wireValue,
      'client_event_id': clientEventId,
    });
    if (prayerFailure) {
      throw const SpiritualFailure('server rejected prayer log');
    }
    final gate = prayerGate;
    if (gate != null) return gate.future;
    return true;
  }

  @override
  Future<void> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  }) async {
    interactionCalls.add({
      'relationship_id': relationshipId,
      'type': type.wireValue,
      'occurred_at': occurredAt.toUtc().toIso8601String(),
      'summary': summary,
    });
    final gate = interactionGate;
    if (gate != null) await gate.future;
  }

  @override
  Future<RelativeContact> addRelative({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  }) async {
    addCalls.add({
      'name': name,
      'ring': ring.wireValue,
      'cadence_days': cadenceDays,
      'notes': notes,
      'communication_style': communicationStyle,
    });
    final gate = addGate;
    if (gate != null) await gate.future;
    return RelativeContact(
      id: 'rel-new',
      name: name,
      ring: ring,
      cadenceDays: cadenceDays,
      lastContactAt: null,
      notes: notes,
      communicationStyle: communicationStyle,
    );
  }

  @override
  Future<void> deleteRelative(String id) async {}

  @override
  Future<ZakatHawlReport> calculateZakat({
    required String anchorDate,
    required String nisabEgp,
  }) async {
    zakatCalls.add({'anchor_date': anchorDate, 'nisab_egp': nisabEgp});
    if (zakatFailure) {
      throw const SpiritualFailure('server rejected zakat');
    }
    return sampleZakatReport();
  }
}

/// Fake gateway recording every call (repository tests).
class FakeSpiritualGateway implements SpiritualRelationsGateway {
  /// Creates the fake gateway.
  FakeSpiritualGateway({
    this.analytics,
    this.cadence,
    this.tinyHabits,
    this.failure,
  });

  /// Analytics returned.
  PrayerAnalyticsView? analytics;

  /// Cadence board returned.
  List<CadenceEntry>? cadence;

  /// Tiny-habit presets returned.
  List<TinyHabitPreset>? tinyHabits;

  /// When set, every read throws it.
  SpiritualFailure? failure;

  /// Calls recorded as `(method, args)`.
  final List<String> calls = [];

  void _maybeFail() {
    final pending = failure;
    if (pending != null) throw pending;
  }

  @override
  Future<PrayerAnalyticsView> prayerAnalytics({int days = 7}) async {
    calls.add('analytics:$days');
    _maybeFail();
    return analytics ?? sampleAnalytics();
  }

  @override
  Future<List<CadenceEntry>> cadenceBoard() async {
    calls.add('cadence');
    _maybeFail();
    return cadence ?? sampleCadence();
  }

  @override
  Future<List<TinyHabitPreset>> listTinyHabits() async {
    calls.add('tiny_habits');
    _maybeFail();
    return tinyHabits ?? sampleTinyHabits();
  }

  @override
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  }) async {
    calls.add(
      'log_prayer:${prayer.wireValue}:${status.wireValue}:$clientEventId',
    );
    _maybeFail();
    return true;
  }

  @override
  Future<List<PrayerLogEntry>> listPrayerLogs({
    String? from,
    String? to,
  }) async {
    calls.add('list_logs');
    _maybeFail();
    return const [];
  }

  @override
  Future<List<RelativeContact>> listRelationships() async {
    calls.add('list_relationships');
    _maybeFail();
    return const [];
  }

  @override
  Future<RelativeContact> createRelationship({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  }) async {
    calls.add('create_relationship:$name:${ring.wireValue}');
    _maybeFail();
    return RelativeContact(
      id: 'rel-new',
      name: name,
      ring: ring,
      cadenceDays: cadenceDays,
      lastContactAt: null,
      notes: notes,
      communicationStyle: communicationStyle,
    );
  }

  @override
  Future<RelativeContact> updateRelationship(
    String id, {
    String? name,
    Ring? ring,
    int? cadenceDays,
    bool clearCadence = false,
    String? notes,
    String? communicationStyle,
  }) async {
    calls.add('update_relationship:$id:$clearCadence');
    _maybeFail();
    return RelativeContact(
      id: id,
      name: name ?? 'Uncle Tarek',
      ring: ring ?? Ring.closeKin,
      cadenceDays: clearCadence ? null : cadenceDays,
      lastContactAt: null,
      notes: notes,
      communicationStyle: communicationStyle,
    );
  }

  @override
  Future<void> deleteRelationship(String id) async {
    calls.add('delete_relationship:$id');
    _maybeFail();
  }

  @override
  Future<RelativeInteraction> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  }) async {
    calls.add('log_interaction:$relationshipId:${type.wireValue}');
    _maybeFail();
    return RelativeInteraction(
      id: 'int-1',
      relationshipId: relationshipId,
      type: type,
      occurredAt: occurredAt,
      summary: summary,
    );
  }

  @override
  Future<ZakatHawlReport> zakatHawl({
    required String anchorDate,
    required String nisabEgp,
  }) async {
    calls.add('zakat:$anchorDate:$nisabEgp');
    _maybeFail();
    return sampleZakatReport();
  }
}
