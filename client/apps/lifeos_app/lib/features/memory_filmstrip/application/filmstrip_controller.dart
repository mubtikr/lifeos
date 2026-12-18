/// The Memory Filmstrip controller (TASK-103B, D12; T-W5-02 range toggle).
///
/// Reads `GET /api/v1/memory-anchors?range=week|month`, caches the last good
/// range payload, and serves the cache with the offline banner when the
/// network is gone (Doc 01 §8-3).
library;

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/memory_filmstrip/data/filmstrip_cache_store.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'filmstrip_controller.g.dart';

/// The strip's five mandated faces.
sealed class FilmstripState {
  const FilmstripState();
}

/// Loading: shimmer slot blocks.
final class FilmstripLoading extends FilmstripState {
  /// Creates the loading face.
  const FilmstripLoading();
}

/// The week has no memories yet.
final class FilmstripEmpty extends FilmstripState {
  /// Creates the empty face.
  const FilmstripEmpty();
}

/// Seven ordered day slots.
final class FilmstripPopulated extends FilmstripState {
  /// Creates the populated face.
  const FilmstripPopulated({required this.slots, this.offline = false});

  /// The week's slots, oldest first.
  final List<FilmstripSlotDto> slots;

  /// True when the cached week is being served.
  final bool offline;
}

/// The week could not be loaded and nothing is cached.
final class FilmstripError extends FilmstripState {
  /// Creates the error face.
  const FilmstripError();
}

/// The visible Filmstrip span.
enum FilmstripRange {
  /// Seven day slots starting at the current civil week's start.
  week,

  /// Every day slot of the current civil month.
  month,
}

/// Holds the selected Filmstrip range; switching it rebuilds [Filmstrip].
class FilmstripRangeController extends Notifier<FilmstripRange> {
  @override
  FilmstripRange build() => FilmstripRange.week;

  /// Selects [range] when it differs from the current one.
  void select(FilmstripRange range) {
    if (state != range) state = range;
  }
}

/// Provider for the selected [FilmstripRange].
final filmstripRangeProvider =
    NotifierProvider<FilmstripRangeController, FilmstripRange>(
      FilmstripRangeController.new,
    );

/// Builds the strip from the network with a cached-range fallback.
@Riverpod(keepAlive: true)
class Filmstrip extends _$Filmstrip {
  @override
  Future<FilmstripState> build() async {
    final range = ref.watch(filmstripRangeProvider);
    final store = await ref.watch(filmstripCacheStoreProvider.future);
    final now = DateTime.now();
    final start = range == FilmstripRange.week
        ? weekStart(now)
        : DateTime(now.year, now.month);
    final rangeKey = range == FilmstripRange.week ? 'week' : 'month';
    final cached = await store.readRange(range: rangeKey, start: start);
    try {
      final gateway = ref.read(timeFocusGatewayProvider);
      final response = range == FilmstripRange.week
          ? await gateway.weeklyFilmstrip()
          : await gateway.monthlyFilmstrip(date: start);
      await store.writeRange(range: rangeKey, start: start, response: response);
      return _fromResponse(response);
    } on GatewayNetwork {
      if (cached != null) return _fromResponse(cached, offline: true);
      return const FilmstripError();
    } on GatewayFailure {
      if (cached != null) return _fromResponse(cached, offline: true);
      return const FilmstripError();
    }
  }

  FilmstripState _fromResponse(
    FilmstripResponse response, {
    bool offline = false,
  }) {
    final slots = [...response.slots]..sort((a, b) => a.date.compareTo(b.date));
    final hasAnchor = slots.any((slot) => slot.anchor != null);
    if (!hasAnchor) return const FilmstripEmpty();
    return FilmstripPopulated(slots: slots, offline: offline);
  }

  /// Re-runs the fetch (retry tap).
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}
