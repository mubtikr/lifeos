/// Capacity Cap arithmetic (Doc 03 §3.3, TASK-303B plan D6).
///
/// The ceiling of 2 mirrors the backend domain constant
/// `MAX_ACTIVE_BUILDING_HABITS` (`backend/crates/domain/src/health_habits/
/// habits.rs`) — the API does not expose a cap field, so the UI mirrors the
/// authoritative domain value here in one documented place.
library;

import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';

/// Capacity Cap view: how many building habits occupy the cap.
class CapacityView {
  /// Creates the capacity view.
  const CapacityView({required this.activeBuilding});

  /// Counts habits whose stage occupies a building slot (seed/sprout/rooted).
  factory CapacityView.fromHabits(List<HabitCard> habits) => CapacityView(
    activeBuilding: habits.where((habit) => habit.stage.isBuilding).length,
  );

  /// Mirrors backend `MAX_ACTIVE_BUILDING_HABITS = 2` (Doc 03 §3.3: maximum
  /// 2 concurrent active "Building" habits).
  static const int maxActiveBuilding = 2;

  /// Building habits currently occupying the cap.
  final int activeBuilding;

  /// Whether both slots are occupied.
  bool get isFull => activeBuilding >= maxActiveBuilding;

  /// Clamped caption count (`0..maxActiveBuilding`).
  int get displayedCount => activeBuilding < 0
      ? 0
      : (activeBuilding > maxActiveBuilding
            ? maxActiveBuilding
            : activeBuilding);
}
