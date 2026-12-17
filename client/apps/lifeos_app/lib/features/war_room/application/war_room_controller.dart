/// Strategy War Room controller (TASK-405, Doc 01 §6B).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9):
/// Loading (AsyncLoading shimmer), Empty, Populated, Offline/Cached and Error.
library;

import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/war_room/data/war_room_gateway.dart';
import 'package:lifeos_app/features/war_room/data/war_room_repository.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'war_room_controller.g.dart';

/// The telemetry/context gateway over the JWT-bearing Dio transport.
@Riverpod(keepAlive: true)
WarRoomGateway warRoomGateway(Ref ref) =>
    WarRoomGateway(ref.watch(dioProvider));

/// The session-cached repository behind the gateway.
@Riverpod(keepAlive: true)
WarRoomRepository warRoomRepository(Ref ref) =>
    WarRoomRepository(ref.watch(warRoomGatewayProvider));

/// One of the War Room's mandated faces.
sealed class WarRoomState {
  const WarRoomState();

  /// The active rail section.
  WarRoomSection get section;
}

/// Calm obsidian shimmer skeletons matching the three-column geometry.
final class WarRoomLoading extends WarRoomState {
  /// Creates the loading face.
  const WarRoomLoading({this.section = WarRoomSection.weeklyWarRoom});

  @override
  final WarRoomSection section;
}

/// No Highlight, telemetry or context yet — purposeful guidance + 1 CTA.
final class WarRoomEmpty extends WarRoomState {
  /// Creates the empty face.
  const WarRoomEmpty({this.section = WarRoomSection.weeklyWarRoom});

  @override
  final WarRoomSection section;
}

/// The designed state: actual telemetry vs planned anchors + inspector.
final class WarRoomPopulated extends WarRoomState {
  /// Creates the populated face.
  const WarRoomPopulated({
    required this.day,
    required this.week,
    required this.inspector,
    this.section = WarRoomSection.weeklyWarRoom,
    this.offline = false,
    this.paletteOpen = false,
    this.reviewRunning = false,
    this.reviewFailed = false,
  });

  /// Today's day row.
  final WarRoomDay day;

  /// Seven-day timeline ending today.
  final List<WarRoomDay> week;

  /// System 2 context for the inspector.
  final WarRoomInspectorData inspector;

  @override
  final WarRoomSection section;

  /// True when the snapshot is served from the session cache.
  final bool offline;

  /// True while the Cmd+K command palette is open.
  final bool paletteOpen;

  /// True while the Manual Weekly Strategy Review run is in flight.
  final bool reviewRunning;

  /// True when the last Weekly Strategy Review run failed.
  final bool reviewFailed;

  /// Returns a copy with the given fields replaced.
  WarRoomPopulated copyWith({
    List<WarRoomDay>? week,
    WarRoomInspectorData? inspector,
    WarRoomSection? section,
    bool? offline,
    bool? paletteOpen,
    bool? reviewRunning,
    bool? reviewFailed,
  }) => WarRoomPopulated(
    day: week == null ? day : week.last,
    week: week ?? this.week,
    inspector: inspector ?? this.inspector,
    section: section ?? this.section,
    offline: offline ?? this.offline,
    paletteOpen: paletteOpen ?? this.paletteOpen,
    reviewRunning: reviewRunning ?? this.reviewRunning,
    reviewFailed: reviewFailed ?? this.reviewFailed,
  );
}

/// Nothing could be loaded — calm copy plus one-tap retry.
final class WarRoomError extends WarRoomState {
  /// Creates the error face.
  const WarRoomError({this.section = WarRoomSection.weeklyWarRoom});

  @override
  final WarRoomSection section;
}

/// Loads the dashboard, drives section selection, the palette and the review.
@Riverpod(keepAlive: true)
class WarRoomController extends _$WarRoomController {
  @override
  Future<WarRoomState> build() => _load();

  Future<WarRoomState> _load() async {
    final repository = ref.watch(warRoomRepositoryProvider);
    try {
      final snapshot = await repository.loadDashboard();
      final allEmpty =
          snapshot.week.every((day) => day.isEmpty) &&
          snapshot.inspector.isEmpty;
      if (allEmpty) return const WarRoomEmpty();
      return WarRoomPopulated(
        day: snapshot.day,
        week: snapshot.week,
        inspector: snapshot.inspector,
        offline: snapshot.offline,
      );
    } on Object {
      return const WarRoomError();
    }
  }

  /// Re-runs the dashboard load from the Loading face.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// Switches the active rail section inside the canvas.
  void selectSection(WarRoomSection section) {
    final current = state.value;
    if (current is WarRoomEmpty) {
      state = AsyncData(WarRoomEmpty(section: section));
    } else if (current is WarRoomError) {
      state = AsyncData(WarRoomError(section: section));
    } else if (current is WarRoomPopulated) {
      state = AsyncData(
        current.copyWith(section: section, paletteOpen: false),
      );
    }
  }

  /// Opens or closes the Cmd+K command palette.
  void setPaletteOpen({required bool open}) {
    final current = state.value;
    if (current is WarRoomPopulated) {
      state = AsyncData(current.copyWith(paletteOpen: open));
    }
  }

  /// Runs the Manual Weekly Strategy Review and refreshes the inspector.
  Future<void> runWeeklyReview() async {
    final current = state.value;
    if (current is! WarRoomPopulated || current.reviewRunning) return;
    state = AsyncData(
      current.copyWith(reviewRunning: true, reviewFailed: false),
    );
    final repository = ref.read(warRoomRepositoryProvider);
    try {
      final inspector = await repository.runWeeklyReview();
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        state = AsyncData(
          latest.copyWith(
            inspector: inspector,
            reviewRunning: false,
            reviewFailed: false,
          ),
        );
      }
    } on Object {
      final latest = state.value;
      if (latest is WarRoomPopulated) {
        state = AsyncData(
          latest.copyWith(reviewRunning: false, reviewFailed: true),
        );
      }
    }
  }
}
