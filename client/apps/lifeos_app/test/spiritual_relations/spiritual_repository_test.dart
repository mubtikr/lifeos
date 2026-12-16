import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/data/spiritual_relations_repository.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';

import 'task401_support.dart';

void main() {
  test('online snapshot loads all three reads and writes the cache', () async {
    final gateway = FakeSpiritualGateway();
    final cache = MemorySpiritualCache();
    final repository = CachedSpiritualRelationsRepository(
      gateway: gateway,
      cache: cache,
    );
    final snapshot = await repository.loadSnapshot();
    expect(snapshot.offline, isFalse);
    expect(snapshot.isEmpty, isFalse);
    expect(snapshot.cadence.first.status, CadenceStatus.breached);
    expect(
      gateway.calls,
      containsAll(['analytics:7', 'cadence', 'tiny_habits']),
    );
    expect(cache.values['snapshot'], isNotNull);
  });

  test('offline falls back to the encrypted cache snapshot', () async {
    final cache = MemorySpiritualCache();
    final online = CachedSpiritualRelationsRepository(
      gateway: FakeSpiritualGateway(),
      cache: cache,
    );
    await online.loadSnapshot();

    final offlineGateway = FakeSpiritualGateway(
      failure: const SpiritualFailure(
        'connectionError',
        kind: SpiritualFailureKind.offline,
      ),
    );
    final offline = CachedSpiritualRelationsRepository(
      gateway: offlineGateway,
      cache: cache,
    );
    final snapshot = await offline.loadSnapshot();
    expect(snapshot.offline, isTrue);
    expect(snapshot.analytics.fajrLoggedDays, 4);
    expect(snapshot.cadence, hasLength(3));
    expect(snapshot.cadence.first.contact.name, 'Uncle Tarek');
    expect(snapshot.tinyHabits, hasLength(2));
    expect(snapshot.cadence.first.status, CadenceStatus.breached);
    expect(snapshot.cadence.first.contact.cadenceDays, 7);
  });

  test('offline without a cached snapshot throws the Error face', () async {
    final repository = CachedSpiritualRelationsRepository(
      gateway: FakeSpiritualGateway(
        failure: const SpiritualFailure('no network'),
      ),
      cache: MemorySpiritualCache(),
    );
    await expectLater(
      repository.loadSnapshot(),
      throwsA(isA<SpiritualFailure>()),
    );
  });

  test('unreadable cache JSON throws instead of fabricating data', () async {
    final cache = MemorySpiritualCache();
    await cache.write('snapshot', 'not-json');
    final repository = CachedSpiritualRelationsRepository(
      gateway: FakeSpiritualGateway(
        failure: const SpiritualFailure('no network'),
      ),
      cache: cache,
    );
    await expectLater(
      repository.loadSnapshot(),
      throwsA(isA<SpiritualFailure>()),
    );
  });

  test('empty snapshot detection ignores days without logs', () {
    final snapshot = SpiritualSnapshot(
      analytics: const PrayerAnalyticsView(
        from: '2026-12-10',
        to: '2026-12-16',
        heatStrip: [HeatDay(date: '2026-12-16', performed: 0, missed: 0)],
        pairedDays: 0,
        lateBedtimeDays: 0,
        fajrMissedOnLateDays: 0,
        missedRateOnLateDays: null,
        fajrMissedOtherDays: 0,
        missedRateOtherDays: null,
        fajrLoggedDays: 0,
      ),
      cadence: const [],
      tinyHabits: sampleTinyHabits(),
      offline: false,
    );
    expect(snapshot.isEmpty, isTrue);
  });

  test('mutations and zakat pass through to the gateway', () async {
    final gateway = FakeSpiritualGateway();
    final repository = CachedSpiritualRelationsRepository(
      gateway: gateway,
      cache: MemorySpiritualCache(),
    );
    await repository.logPrayer(
      date: '2026-12-16',
      prayer: PrayerName.fajr,
      status: PrayerLogStatus.missed,
      clientEventId: 'evt-1',
    );
    await repository.logInteraction(
      relationshipId: 'rel-1',
      type: InteractionType.visit,
      occurredAt: DateTime.utc(2026, 12, 16, 12),
    );
    await repository.addRelative(
      name: 'Aunt Huda',
      ring: Ring.extendedKin,
      cadenceDays: 14,
      notes: 'loves roses',
    );
    await repository.deleteRelative('rel-1');
    final report = await repository.calculateZakat(
      anchorDate: '2025-11-01',
      nisabEgp: '100000.0000',
    );
    expect(report.netZakatable, '470000.5000');
    expect(
      gateway.calls,
      containsAll([
        'log_prayer:fajr:missed:evt-1',
        'log_interaction:rel-1:visit',
        'create_relationship:Aunt Huda:extended_kin',
        'delete_relationship:rel-1',
        'zakat:2025-11-01:100000.0000',
      ]),
    );
  });

  test('exact decimal display formatter trims zeros without doubles', () {
    expect(formatExactDecimal('11750.0125'), '11750.0125');
    expect(formatExactDecimal('470000.5000'), '470000.5');
    expect(formatExactDecimal('350000.0000'), '350000');
    expect(formatExactDecimal('100'), '100');
    expect(formatExactDecimal('0'), '0');
  });
}
