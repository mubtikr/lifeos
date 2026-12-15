/// Typed `laser.sync` envelope pushed over `/api/v1/ws` (TASK-107 AC1).
library;

/// One server-originated `laser.sync` transition.
class LaserSyncEvent {
  /// Creates an event.
  const LaserSyncEvent({
    required this.sessionId,
    required this.active,
    required this.mode,
    this.pauseKind,
  });

  /// Stored `laser_sessions` id.
  final String sessionId;

  /// True when the session is now active.
  final bool active;

  /// `standard`, `deep_lock` or `research`.
  final String mode;

  /// `user`, `prayer` or `system` when the session paused; null on start.
  final String? pauseKind;

  /// True when the pause is a clean Adhan auto-pause.
  bool get isPrayerPause => pauseKind == 'prayer';

  /// Parses a raw WS envelope; returns `null` for any other or malformed
  /// message so unknown envelopes are ignored (Doc 07 §3.1-4 extensible set).
  static LaserSyncEvent? tryParse(Map<String, dynamic> envelope) {
    if (envelope['type'] != 'laser.sync') return null;
    final payload = envelope['payload'];
    if (payload is! Map) return null;
    final active = payload['active'];
    if (active is! bool) return null;
    return LaserSyncEvent(
      sessionId: payload['session_id'] as String? ?? '',
      active: active,
      mode: payload['mode'] as String? ?? 'standard',
      pauseKind: payload['pause_kind'] as String?,
    );
  }
}
