/// Durable local outbox for Laser Mode bypass events (Doc 02 §2.3-3 offline
/// fault tolerance, TASK-105 AC2; T-W4-03 real `POST /laser/bypass-events`
/// drain with idempotent retry).
///
/// Every bypass event is recorded with an upload-ready schema and a stable
/// `clientEventId`. Events are queued on-device, drained to
/// `POST /api/v1/laser/bypass-events` (idempotent on the client event id),
/// and only removed once the server acknowledged them; a failed drain keeps
/// the queue intact for the next retry.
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
    this.clientEventId,
    this.statement,
  });

  /// The bypass channel (`thermal_delay`, `friction_audit`, `emergency_pass`).
  final String channel;

  /// The reason category wire code (Doc 02 §2.3 channel C) or
  /// `friction_audit` for Channel B.
  final String reason;

  /// When the bypass happened.
  final DateTime occurredAt;

  /// Stable idempotency key for `POST /laser/bypass-events`.
  final String? clientEventId;

  /// The typed Friction Audit sentence, when the bypass came from Channel B.
  final String? statement;

  /// The idempotency key sent to the server; legacy entries without one get
  /// a deterministic id so a replay never duplicates.
  String get eventId =>
      clientEventId ??
      'legacy-$channel-$reason-${occurredAt.toUtc().toIso8601String()}';

  /// Returns a copy with a minted [clientEventId] when one is missing.
  BypassOutboxEntry withEventId(String id) => BypassOutboxEntry(
    channel: channel,
    reason: reason,
    occurredAt: occurredAt,
    clientEventId: clientEventId ?? id,
    statement: statement,
  );

  /// JSON-safe representation matching `laser_sessions.bypass_logs` entries.
  Map<String, Object?> toJson() => {
    'channel': channel,
    'reason': reason,
    'occurredAtIso': occurredAt.toUtc().toIso8601String(),
    if (clientEventId != null) 'clientEventId': clientEventId,
    if (statement != null) 'statement': statement,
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
    final id = raw['clientEventId'];
    final statement = raw['statement'];
    return BypassOutboxEntry(
      channel: channel,
      reason: reason,
      occurredAt: parsed.toUtc(),
      clientEventId: id is String && id.isNotEmpty ? id : null,
      statement: statement is String && statement.isNotEmpty ? statement : null,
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

  /// Replaces the queue with [entries] (used after a partial drain).
  Future<void> writeAll(List<BypassOutboxEntry> entries);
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
    await writeAll(entries);
  }

  @override
  Future<List<BypassOutboxEntry>> drain() async {
    final entries = await read();
    if (entries.isNotEmpty) {
      await writeAll(const []);
    }
    return entries;
  }

  @override
  Future<void> writeAll(List<BypassOutboxEntry> entries) async {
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
