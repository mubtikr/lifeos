/// Daily Highlight domain types shared by Today Home and the rituals
/// (TASK-103B; Doc 02 §2.2).
///
/// Wire values match the backend `daily_highlights.category` CHECK and the
/// free-text `blocker_tag` used by the Evening Shutdown (TASK-103A).
library;

/// The three motivational primitives a Highlight can belong to
/// (Doc 02 §2.2: Urgency, Satisfaction/Mission, Joy).
enum HighlightCategory {
  /// High-consequence operational debt requiring immediate mitigation.
  urgency('urgency'),

  /// Active-season mission work that compounds over time.
  satisfaction('satisfaction'),

  /// Deliberately planned rest, people, or restoration.
  joy('joy');

  const HighlightCategory(this.wire);

  /// The exact string the API stores.
  final String wire;

  /// Maps an API value back to the enum; unknown values fall back to
  /// [satisfaction] so a future server value never crashes the UI.
  static HighlightCategory fromWire(String? wire) => values.firstWhere(
    (category) => category.wire == wire,
    orElse: () => HighlightCategory.satisfaction,
  );
}

/// The one-tap blocker tags offered when the Highlight did not fully happen
/// (Doc 01 §5-20.1: Low Energy, Unplanned Work, Distraction).
enum BlockerTag {
  /// Ran out of steam.
  lowEnergy('low_energy'),

  /// Something unplanned took the day.
  unplannedWork('unplanned_work'),

  /// Attention drifted away from the Highlight.
  distraction('distraction');

  const BlockerTag(this.wire);

  /// The exact string the API stores.
  final String wire;

  /// Maps an API value back to the enum; unknown values map to null.
  static BlockerTag? fromWire(String? wire) {
    for (final tag in values) {
      if (tag.wire == wire) return tag;
    }
    return null;
  }
}
