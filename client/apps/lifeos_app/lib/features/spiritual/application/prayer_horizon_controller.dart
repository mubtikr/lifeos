/// Prayer horizon controller (TASK-102, D11).
///
/// Wires the chosen city to the offline engine and exposes the card's data
/// state. Sealed states + exhaustive switch (Doc 06 §3.2); failures are typed
/// and never thrown into the widget tree.
library;

import 'dart:async';

import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_location_store.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_preferences.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_times.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'prayer_horizon_controller.g.dart';

/// The source of prayer snapshots; overridable in tests and goldens.
@Riverpod(keepAlive: true)
OfflinePrayerTimesSource prayerTimesSource(Ref ref) =>
    const OfflinePrayerTimesSource();

/// The card's data state.
sealed class PrayerHorizonState {
  const PrayerHorizonState();
}

/// No city chosen yet — purposeful guidance plus the city-picker CTA.
class PrayerHorizonEmpty extends PrayerHorizonState {
  /// Creates the empty state.
  const PrayerHorizonEmpty();
}

/// A computed day for the chosen city.
class PrayerHorizonPopulated extends PrayerHorizonState {
  /// Creates the populated state.
  const PrayerHorizonPopulated(this.snapshot);

  /// The computed day.
  final PrayerHorizonSnapshot snapshot;
}

/// The day could not be computed (polar latitude or unexpected failure).
class PrayerHorizonFailureState extends PrayerHorizonState {
  /// Creates the failure state.
  const PrayerHorizonFailureState(this.failure);

  /// Why the computation failed.
  final PrayerHorizonFailure failure;
}

/// Typed failure mapping for the card's error state.
enum PrayerHorizonFailure {
  /// The sun never reaches the method's twilight angle that day.
  polarDayNight,

  /// Any other computation failure.
  unknown,
}

/// Computes the prayer horizon for the selected city.
@Riverpod(keepAlive: true)
class PrayerHorizon extends _$PrayerHorizon {
  Timer? _midnightRollover;
  PrayerMethod _method = PrayerMethod.egyptian;

  @override
  Future<PrayerHorizonState> build() async {
    ref.onDispose(() => _midnightRollover?.cancel());
    final city = await ref.watch(selectedPrayerCityProvider.future);
    final prefs = await ref.watch(prayerPreferencesProvider.future);
    _method = prefs.method;
    final state = computeFor(city);
    _scheduleMidnightRollover();
    return state;
  }

  /// Recomputes at the next local midnight so a kept-open app never shows
  /// yesterday's anchors (plan D11).
  void _scheduleMidnightRollover() {
    _midnightRollover?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightRollover = Timer(nextMidnight.difference(now), () {
      unawaited(refresh());
    });
  }

  /// Computes the state for [city] at [now] (defaults to the wall clock).
  PrayerHorizonState computeFor(
    LifeOsCity? city, {
    DateTime? now,
    PrayerMethod? method,
  }) {
    if (city == null) return const PrayerHorizonEmpty();
    try {
      final snapshot = ref
          .read(prayerTimesSourceProvider)
          .build(
            city: city,
            now: now ?? DateTime.now(),
            method: method ?? _method,
          );
      return PrayerHorizonPopulated(snapshot);
    } on PrayerException catch (error) {
      final failure = switch (error.kind) {
        PrayerExceptionKind.polarDayNight => PrayerHorizonFailure.polarDayNight,
        PrayerExceptionKind.invalidCoordinates => PrayerHorizonFailure.unknown,
      };
      return PrayerHorizonFailureState(failure);
    } on Object {
      return const PrayerHorizonFailureState(PrayerHorizonFailure.unknown);
    }
  }

  /// Persists the chosen calculation [method] and recomputes immediately.
  Future<void> selectMethod(PrayerMethod method) async {
    _method = method;
    try {
      await ref.read(prayerPreferencesProvider.notifier).setMethod(method);
    } on Object {
      // The recomputation below still uses the selected method in memory.
    }
    await refresh();
  }

  /// Persists the chosen [city] and recomputes immediately.
  ///
  /// Failures surface as state, never as exceptions (Doc 06 §3.2).
  Future<void> selectCity(LifeOsCity city) async {
    state = const AsyncLoading();
    try {
      await ref.read(selectedPrayerCityProvider.notifier).select(city);
      state = AsyncData(computeFor(city));
    } on Object {
      state = const AsyncData(
        PrayerHorizonFailureState(PrayerHorizonFailure.unknown),
      );
    }
  }

  /// Recomputes for the current city (used by the error state's retry and on
  /// the app returning to the foreground).
  Future<void> refresh() async {
    try {
      final city = await ref.read(selectedPrayerCityProvider.future);
      state = AsyncData(computeFor(city));
    } on Object {
      state = const AsyncData(
        PrayerHorizonFailureState(PrayerHorizonFailure.unknown),
      );
    }
  }

  /// Clears the city, returning to the empty state.
  Future<void> clearCity() async {
    try {
      await ref.read(selectedPrayerCityProvider.notifier).clear();
    } on Object {
      state = const AsyncData(
        PrayerHorizonFailureState(PrayerHorizonFailure.unknown),
      );
      return;
    }
    state = const AsyncData(PrayerHorizonEmpty());
  }
}
