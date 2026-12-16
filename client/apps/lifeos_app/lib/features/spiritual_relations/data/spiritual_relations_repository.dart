/// Deen & Relations repository: online snapshot with encrypted offline cache
/// fallback and mutation pass-throughs (TASK-401 plan D12).
library;

import 'dart:convert';

import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_cache_store.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'spiritual_relations_repository.g.dart';

/// A Deen & Relations snapshot, online or served from the encrypted cache.
class SpiritualSnapshot {
  /// Creates a snapshot.
  const SpiritualSnapshot({
    required this.analytics,
    required this.cadence,
    required this.tinyHabits,
    required this.offline,
  });

  /// Prayer analytics (heat-strip + non-judgmental correlation).
  final PrayerAnalyticsView analytics;

  /// Cadence board (breached first).
  final List<CadenceEntry> cadence;

  /// Quran/Adhkar tiny-habit presets.
  final List<TinyHabitPreset> tinyHabits;

  /// True when the snapshot came from the Offline/Cached face.
  final bool offline;

  /// True when there is nothing to show yet (no logs, no relatives).
  bool get isEmpty =>
      cadence.isEmpty &&
      analytics.fajrLoggedDays == 0 &&
      analytics.heatStrip.every((day) => day.performed == 0 && day.missed == 0);
}

/// The Deen & Relations repository contract consumed by the controller.
abstract interface class SpiritualRelationsRepository {
  /// Loads the snapshot: online first, then the encrypted cache when offline.
  ///
  /// Throws [SpiritualFailure] when neither the network nor a cache is
  /// available (the Error face).
  Future<SpiritualSnapshot> loadSnapshot();

  /// Logs one prayer (idempotent on [clientEventId]).
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  });

  /// Logs one 1-tap interaction.
  Future<void> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  });

  /// Creates one relative contact.
  Future<RelativeContact> addRelative({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  });

  /// Deletes one relative contact.
  Future<void> deleteRelative(String id);

  /// Computes the exact Zakat Lunar Hawl report.
  Future<ZakatHawlReport> calculateZakat({
    required String anchorDate,
    required String nisabEgp,
  });
}

/// Default repository implementation.
class CachedSpiritualRelationsRepository
    implements SpiritualRelationsRepository {
  /// Creates the repository.
  CachedSpiritualRelationsRepository({
    required this.gateway,
    required this.cache,
  });

  /// Spiritual relations API gateway.
  final SpiritualRelationsGateway gateway;

  /// Encrypted offline cache port.
  final SpiritualRelationsCache cache;

  static const _snapshotKey = 'snapshot';

  @override
  Future<SpiritualSnapshot> loadSnapshot() async {
    try {
      final results = await Future.wait<Object>([
        gateway.prayerAnalytics(),
        gateway.cadenceBoard(),
        gateway.listTinyHabits(),
      ]);
      final analytics = results[0] as PrayerAnalyticsView;
      final cadence = results[1] as List<CadenceEntry>;
      final tinyHabits = results[2] as List<TinyHabitPreset>;
      await cache.write(
        _snapshotKey,
        jsonEncode({
          'analytics': analytics.toJson(),
          'cadence': [for (final entry in cadence) entry.toJson()],
          'tiny_habits': [for (final preset in tinyHabits) preset.toJson()],
        }),
      );
      return SpiritualSnapshot(
        analytics: analytics,
        cadence: List.unmodifiable(cadence),
        tinyHabits: List.unmodifiable(tinyHabits),
        offline: false,
      );
    } on SpiritualFailure {
      return _cachedSnapshot();
    }
  }

  Future<SpiritualSnapshot> _cachedSnapshot() async {
    final raw = await cache.read(_snapshotKey);
    if (raw == null || raw.isEmpty) {
      throw const SpiritualFailure('no network and no cached snapshot');
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const SpiritualFailure('cached snapshot is unreadable');
      }
      final json = decoded.cast<String, Object?>();
      final analytics = PrayerAnalyticsView.fromJson(
        ((json['analytics'] as Map?) ?? const {}).cast<String, Object?>(),
      );
      final cadence = [
        for (final item in (json['cadence'] as List?) ?? const [])
          if (item is Map) CadenceEntry.fromJson(item.cast<String, Object?>()),
      ];
      final tinyHabits = [
        for (final item in (json['tiny_habits'] as List?) ?? const [])
          if (item is Map)
            TinyHabitPreset.fromJson(item.cast<String, Object?>()),
      ];
      return SpiritualSnapshot(
        analytics: analytics,
        cadence: List.unmodifiable(cadence),
        tinyHabits: List.unmodifiable(tinyHabits),
        offline: true,
      );
    } on FormatException {
      throw const SpiritualFailure('cached snapshot is unreadable');
    }
  }

  @override
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  }) => gateway.logPrayer(
    date: date,
    prayer: prayer,
    status: status,
    clientEventId: clientEventId,
  );

  @override
  Future<void> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  }) => gateway.logInteraction(
    relationshipId: relationshipId,
    type: type,
    occurredAt: occurredAt,
    summary: summary,
  );

  @override
  Future<RelativeContact> addRelative({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  }) => gateway.createRelationship(
    name: name,
    ring: ring,
    cadenceDays: cadenceDays,
    notes: notes,
    communicationStyle: communicationStyle,
  );

  @override
  Future<void> deleteRelative(String id) => gateway.deleteRelationship(id);

  @override
  Future<ZakatHawlReport> calculateZakat({
    required String anchorDate,
    required String nisabEgp,
  }) => gateway.zakatHawl(anchorDate: anchorDate, nisabEgp: nisabEgp);
}

/// Application-wide Deen & Relations repository.
@Riverpod(keepAlive: true)
Future<SpiritualRelationsRepository> spiritualRelationsRepository(
  Ref ref,
) async {
  final cache = await ref.watch(spiritualRelationsCacheStoreProvider.future);
  return CachedSpiritualRelationsRepository(
    gateway: ref.watch(spiritualRelationsGatewayProvider),
    cache: cache,
  );
}
