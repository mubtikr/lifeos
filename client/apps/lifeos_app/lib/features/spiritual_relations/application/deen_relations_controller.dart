/// Deen & Relations Deep View state (TASK-401 plan D12).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9).
library;

import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_repository.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'deen_relations_controller.g.dart';

/// One of the deep view's five mandated faces.
sealed class DeenRelationsState {
  const DeenRelationsState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class DeenRelationsLoading extends DeenRelationsState {
  /// Creates the loading face.
  const DeenRelationsLoading();
}

/// No prayer logs and no relatives yet — purposeful guidance plus one CTA.
final class DeenRelationsEmpty extends DeenRelationsState {
  /// Creates the empty face.
  const DeenRelationsEmpty();
}

/// Nothing could be loaded and nothing was cached.
final class DeenRelationsError extends DeenRelationsState {
  /// Creates the error face.
  const DeenRelationsError();
}

/// Shared data fields for the populated and offline faces.
sealed class DeenRelationsData extends DeenRelationsState {
  /// Creates the data face.
  const DeenRelationsData({
    required this.analytics,
    required this.cadence,
    required this.tinyHabits,
    this.zakatReport,
  });

  /// Prayer analytics (heat-strip + gentle correlation).
  final PrayerAnalyticsView analytics;

  /// Cadence board (breached first).
  final List<CadenceEntry> cadence;

  /// Quran/Adhkar tiny-habit presets.
  final List<TinyHabitPreset> tinyHabits;

  /// Last computed Zakat Hawl report, when the user calculated one.
  final ZakatHawlReport? zakatReport;

  /// Returns a copy with the zakat report replaced.
  DeenRelationsData withZakatReport(ZakatHawlReport? report);
}

/// The designed, online state.
final class DeenRelationsPopulated extends DeenRelationsData {
  /// Creates the populated face.
  const DeenRelationsPopulated({
    required super.analytics,
    required super.cadence,
    required super.tinyHabits,
    super.zakatReport,
  });

  @override
  DeenRelationsPopulated withZakatReport(ZakatHawlReport? report) =>
      DeenRelationsPopulated(
        analytics: analytics,
        cadence: cadence,
        tinyHabits: tinyHabits,
        zakatReport: report,
      );
}

/// Cached data is serving while the network is unavailable.
final class DeenRelationsOffline extends DeenRelationsData {
  /// Creates the offline face.
  const DeenRelationsOffline({
    required super.analytics,
    required super.cadence,
    required super.tinyHabits,
    super.zakatReport,
  });

  @override
  DeenRelationsOffline withZakatReport(ZakatHawlReport? report) =>
      DeenRelationsOffline(
        analytics: analytics,
        cadence: cadence,
        tinyHabits: tinyHabits,
        zakatReport: report,
      );
}

/// Loads and mutates the Deen & Relations Deep View.
@Riverpod(keepAlive: true)
class DeenRelationsController extends _$DeenRelationsController {
  @override
  Future<DeenRelationsState> build() => _load();

  Future<DeenRelationsState> _load() async {
    final repository = await ref.watch(
      spiritualRelationsRepositoryProvider.future,
    );
    try {
      final snapshot = await repository.loadSnapshot();
      if (snapshot.isEmpty) {
        return const DeenRelationsEmpty();
      }
      if (snapshot.offline) {
        return DeenRelationsOffline(
          analytics: snapshot.analytics,
          cadence: snapshot.cadence,
          tinyHabits: snapshot.tinyHabits,
        );
      }
      return DeenRelationsPopulated(
        analytics: snapshot.analytics,
        cadence: snapshot.cadence,
        tinyHabits: snapshot.tinyHabits,
      );
    } on SpiritualFailure {
      return const DeenRelationsError();
    }
  }

  /// Re-loads the snapshot from the repository.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  DeenRelationsData? get _currentData {
    final value = state.value;
    return value is DeenRelationsData ? value : null;
  }

  /// Logs one prayer and refreshes; false on failure.
  Future<bool> logPrayer({
    required String date,
    required PrayerName prayer,
    required PrayerLogStatus status,
    required String clientEventId,
  }) async {
    try {
      final repository = await ref.read(
        spiritualRelationsRepositoryProvider.future,
      );
      await repository.logPrayer(
        date: date,
        prayer: prayer,
        status: status,
        clientEventId: clientEventId,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Logs one 1-tap interaction and refreshes; false on failure.
  Future<bool> logInteraction({
    required String relationshipId,
    required InteractionType type,
    required DateTime occurredAt,
    String? summary,
  }) async {
    try {
      final repository = await ref.read(
        spiritualRelationsRepositoryProvider.future,
      );
      await repository.logInteraction(
        relationshipId: relationshipId,
        type: type,
        occurredAt: occurredAt,
        summary: summary,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Creates one relative and refreshes; false on failure.
  Future<bool> addRelative({
    required String name,
    required Ring ring,
    int? cadenceDays,
    String? notes,
    String? communicationStyle,
  }) async {
    try {
      final repository = await ref.read(
        spiritualRelationsRepositoryProvider.future,
      );
      await repository.addRelative(
        name: name,
        ring: ring,
        cadenceDays: cadenceDays,
        notes: notes,
        communicationStyle: communicationStyle,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Computes the Zakat Hawl report and stores it on the current data face;
  /// returns false when the call fails (or the face is not a data face).
  Future<bool> calculateZakat({
    required String anchorDate,
    required String nisabEgp,
  }) async {
    final data = _currentData;
    if (data == null) return false;
    try {
      final repository = await ref.read(
        spiritualRelationsRepositoryProvider.future,
      );
      final report = await repository.calculateZakat(
        anchorDate: anchorDate,
        nisabEgp: nisabEgp,
      );
      state = AsyncData(data.withZakatReport(report));
      return true;
    } on Object {
      return false;
    }
  }
}
