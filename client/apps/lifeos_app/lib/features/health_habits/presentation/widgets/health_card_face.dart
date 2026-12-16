/// The five mandatory visual faces every health card implements (Doc 01 §8-9).
library;

/// One of the deep view's card faces.
enum HealthCardFace {
  /// Calm obsidian shimmer skeleton matching the card geometry.
  loading,

  /// Purposeful guidance with at most one clear action.
  empty,

  /// Designed primary content state.
  populated,

  /// Cached content serving while the network is unavailable.
  offline,

  /// Calm human-readable failure with one-tap retry.
  error,
}
