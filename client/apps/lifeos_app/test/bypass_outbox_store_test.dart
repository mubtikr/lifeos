import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';

void main() {
  test('append and read round-trip every field', () async {
    final dir = Directory.systemTemp.createTempSync('lifeos_t105_store_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = BypassOutboxStore(File('${dir.path}/outbox.json'));
    final at = DateTime.utc(2026, 12, 15, 8, 14);

    await store.append(
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'financial',
        occurredAt: at,
      ),
    );

    final entries = await store.read();
    expect(entries, hasLength(1));
    expect(entries.single.channel, 'emergency_pass');
    expect(entries.single.reason, 'financial');
    expect(entries.single.occurredAt, at);
    expect(entries.single.toJson()['occurredAtIso'], at.toIso8601String());
  });

  test('missing file and malformed entries decode tolerantly', () async {
    final dir = Directory.systemTemp.createTempSync('lifeos_t105_store_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/outbox.json');
    final store = BypassOutboxStore(file);
    expect(await store.read(), isEmpty);

    file.writeAsStringSync('{ not json');
    expect(await store.read(), isEmpty);

    file.writeAsStringSync(
      '[{"channel":"emergency_pass","reason":"family",'
      '"occurredAtIso":"2026-12-15T08:14:00.000Z"},{"broken":true}]',
    );
    final entries = await store.read();
    expect(entries, hasLength(1));
    expect(entries.single.reason, 'family');
  });

  test('drain returns every queued entry and clears the queue', () async {
    final dir = Directory.systemTemp.createTempSync('lifeos_t105_store_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = BypassOutboxStore(File('${dir.path}/outbox.json'));
    await store.append(
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'family',
        occurredAt: DateTime.utc(2026, 12, 15, 8, 14),
      ),
    );
    await store.append(
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'urgent_work',
        occurredAt: DateTime.utc(2026, 12, 15, 9, 30),
      ),
    );

    final drained = await store.drain();
    expect(drained.map((e) => e.reason), ['family', 'urgent_work']);
    expect(await store.read(), isEmpty);
    expect(await store.drain(), isEmpty);
  });

  test('statement, clientEventId and writeAll round-trip for idempotent '
      'draining', () async {
    final dir = Directory.systemTemp.createTempSync('lifeos_t105_store_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = BypassOutboxStore(File('${dir.path}/outbox.json'));
    final at = DateTime.utc(2026, 12, 15, 8, 14);

    await store.append(
      BypassOutboxEntry(
        channel: 'friction_audit',
        reason: 'friction_audit',
        occurredAt: at,
        clientEventId: 'event-1',
        statement:
            'أنا أُنهي تركيزي على مراجعة التقرير لأفتح إنستغرام لأن '
            'أختي اتصلت.',
      ),
    );
    final entries = await store.read();
    expect(entries.single.clientEventId, 'event-1');
    expect(entries.single.eventId, 'event-1');
    expect(entries.single.statement, contains('مراجعة التقرير'));

    await store.writeAll([
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'family',
        occurredAt: at,
        clientEventId: 'event-2',
      ),
    ]);
    final remaining = await store.read();
    expect(remaining.single.eventId, 'event-2');
    expect(remaining.single.statement, isNull);

    await store.writeAll(const []);
    expect(await store.read(), isEmpty);
  });
}
