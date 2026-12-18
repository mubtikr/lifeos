/// Drains the durable bypass outbox to `POST /laser/bypass-events`
/// (T-W4-03; T-API-04 offline replay/bypass summary).
///
/// Entries keep their stable `clientEventId` across retries, so a partial
/// drain followed by a retry can never duplicate a logged bypass. Sent
/// entries are removed; the first failure stops the drain and leaves the
/// remaining queue intact for the next retry.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';

/// Result of one drain attempt.
class BypassOutboxDrainResult {
  /// Creates the result.
  const BypassOutboxDrainResult({
    required this.sent,
    required this.remaining,
  });

  /// How many events the server acknowledged.
  final int sent;

  /// How many events remain queued for a later retry.
  final int remaining;

  /// True when the queue is empty afterwards.
  bool get complete => remaining == 0;
}

/// Drains the bypass outbox to the backend.
class BypassOutboxSyncer {
  /// Creates the syncer.
  const BypassOutboxSyncer({
    required this.outbox,
    required this.gateway,
  });

  /// Loads the durable outbox.
  final Future<BypassOutbox> Function() outbox;

  /// Uploads one entry.
  final BypassEventsGateway gateway;

  /// Attempts to send every queued event; returns what was sent/remaining.
  Future<BypassOutboxDrainResult> drain() async {
    final store = await outbox();
    final entries = await store.read();
    if (entries.isEmpty) {
      return const BypassOutboxDrainResult(sent: 0, remaining: 0);
    }
    var sent = 0;
    for (final entry in entries) {
      try {
        await gateway.send(entry);
        sent += 1;
      } on Object {
        break;
      }
    }
    if (sent > 0) {
      await store.writeAll(entries.sublist(sent));
    }
    return BypassOutboxDrainResult(
      sent: sent,
      remaining: entries.length - sent,
    );
  }
}

/// Application-wide bypass outbox syncer.
final bypassOutboxSyncerProvider = Provider<BypassOutboxSyncer>(
  (ref) => BypassOutboxSyncer(
    outbox: () => ref.read(bypassOutboxProvider.future),
    gateway: ref.read(bypassEventsGatewayProvider),
  ),
);
