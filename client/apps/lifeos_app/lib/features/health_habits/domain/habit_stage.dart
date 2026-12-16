/// Lifecycle stages of the Gradual Habit Engine (Doc 03 §3.3, TASK-303A
/// backend `HabitStage` wire mirror).
library;

/// Habit lifecycle stage as the backend reports it.
enum HabitStage {
  /// Waiting for a free building slot (Capacity Cap guard).
  incubator,

  /// Weeks 1–2 micro-action phase.
  seed,

  /// Weeks 3–6 progressive expansion phase.
  sprout,

  /// Weeks 7–10 full operational volume phase.
  rooted,

  /// Target volume held; frees a Capacity Cap slot.
  maintenance;

  /// Parses the backend wire string; unknown values fall back to [incubator]
  /// so a forward-compatible stage never crashes the view.
  static HabitStage fromWire(String? wire) => switch (wire) {
    'seed' => HabitStage.seed,
    'sprout' => HabitStage.sprout,
    'rooted' => HabitStage.rooted,
    'maintenance' => HabitStage.maintenance,
    _ => HabitStage.incubator,
  };

  /// Backend wire value.
  String get wireValue => name;

  /// Whether this stage occupies a Capacity Cap building slot (seed, sprout
  /// or rooted — Doc 03 §3.3).
  bool get isBuilding =>
      this == HabitStage.seed ||
      this == HabitStage.sprout ||
      this == HabitStage.rooted;

  /// Whether the habit already lives in [maintenance] (slot freed).
  bool get isMaintenance => this == HabitStage.maintenance;
}
