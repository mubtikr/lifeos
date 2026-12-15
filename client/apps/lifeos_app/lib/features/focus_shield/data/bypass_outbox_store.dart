/// Durable local outbox for Laser Mode bypass events (Doc 02 §2.3-3 offline
/// fault tolerance, TASK-105 AC2).
///
/// The allowed PR scope of TASK-105 has no backend write path (the only
/// laser route is `POST /api/v1/laser/sessions/toggle`; the
/// `laser_sessions.bypass_logs` column has no endpoint yet), so each bypass
/// event is recorded with an upload-ready schema and queued on-device until
/// the follow-up backend endpoint lands.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// One logged bypass event.
class BypassOutboxEntry {
  /// Creates an entry.
  const BypassOutboxEntry({
    required this.channel,
    required this.reason,
    required this.occurredAt,
  });

  /// The bypass channel (`thermal_delay`, `friction_audit`, `emergency_pass`).
  final String channel;

  /// The reason category wire code (Doc 02 §2.3 channel C).
  final String reason;

  /// When the bypass happened.
  final DateTime occurredAt;

  /// JSON-safe representation matching `laser_sessions.bypass_logs` entries.
  Map<String, Object?> toJson() => {
    'channel': channel,
    'reason': reason,
    'occurredAtIso': occurredAt.toUtc().toIso8601String(),
  };

  /// Tolerant decoder: an unreadable entry is skipped, never thrown
  /// (Doc 01 §8-3 calm failure).
  static BypassOutboxEntry? tryDecode(Object? raw) {
    if (raw is! Map) return null;
    final channel = raw['channel'];
    final reason = raw['reason'];
    final at = raw['occurredAtIso'];
    if (channel is! String || reason is! String || at is! String) return null;
    final parsed = DateTime.tryParse(at);
    if (parsed == null) return null;
    return BypassOutboxEntry(
      channel: channel,
      reason: reason,
      occurredAt: parsed.toUtc(),
    );
  }
}

/// The bypass event log queue used by the feature.
abstract interface class BypassOutbox {
  /// Reads every queued entry; malformed or missing storage yields an empty
  /// list.
  Future<List<BypassOutboxEntry>> read();

  /// Appends [entry] to the queue.
  Future<void> append(BypassOutboxEntry entry);

  /// Returns every queued entry and clears the queue.
  Future<List<BypassOutboxEntry>> drain();
}

/// File-backed queue of bypass events.
class BypassOutboxStore implements BypassOutbox {
  /// Creates a store over the given file path.
  BypassOutboxStore(this._file);

  /// Opens the production outbox in the app support directory.
  static Future<BypassOutboxStore> open({Directory? directory}) async {
    final dir = directory ?? await getApplicationSupportDirectory();
    return BypassOutboxStore(
      File('${dir.path}/focus_shield_bypass_outbox.json'),
    );
  }

  final File _file;

  @override
  Future<List<BypassOutboxEntry>> read() async {
    try {
      if (!_file.existsSync()) return const [];
      final raw = await _file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map(BypassOutboxEntry.tryDecode)
          .whereType<BypassOutboxEntry>()
          .toList(growable: false);
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> append(BypassOutboxEntry entry) async {
    final entries = [...await read(), entry];
    await _write(entries);
  }

  @override
  Future<List<BypassOutboxEntry>> drain() async {
    final entries = await read();
    if (entries.isNotEmpty) {
      await _write(const []);
    }
    return entries;
  }

  Future<void> _write(List<BypassOutboxEntry> entries) async {
    await _file.parent.create(recursive: true);
    await _file.writeAsString(
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }
}

/// The app's bypass outbox.
final bypassOutboxProvider = FutureProvider<BypassOutbox>(
  (ref) async => BypassOutboxStore.open(),
);

/// Number of bypass events still queued on this device (drives the subtle
/// Offline/Cached indicator, Doc 01 §8-3).
final bypassOutboxPendingProvider = FutureProvider<int>((ref) async {
  final store = await ref.watch(bypassOutboxProvider.future);
  final entries = await store.read();
  return entries.length;
});
