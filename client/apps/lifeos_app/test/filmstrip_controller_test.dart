import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/data/filmstrip_cache_store.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';

import 'task103b_support.dart';

ProviderContainer _container(ScopedCacheStore cache, FakeGateway gateway) {
  final container = ProviderContainer(
    overrides: [
      scopedCacheStoreProvider.overrideWith((ref) async => cache),
      timeFocusGatewayProvider.overrideWithValue(gateway),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  late ScopedCacheStore cache;
  late FakeGateway gateway;

  setUp(() async {
    cache = await memoryScopedStore();
    gateway = FakeGateway();
  });

  test('the week arrives as seven ordered day slots', () async {
    gateway.week = FilmstripResponse(
      range: 'week',
      from: DateTime(2026, 12, 7),
      to: DateTime(2026, 12, 13),
      slots: [
        // Deliberately out of order: the controller sorts oldest first.
        for (var index = 6; index >= 0; index -= 1)
          FilmstripSlotDto(
            date: DateTime(2026, 12, 7 + index),
            anchor: index == 2
                ? sampleAnchor(day: DateTime(2026, 12, 9))
                : null,
          ),
      ],
    );
    final container = _container(cache, gateway);

    final state = await container.read(filmstripProvider.future);

    expect(state, isA<FilmstripPopulated>());
    final slots = (state as FilmstripPopulated).slots;
    expect(slots, hasLength(7));
    for (var i = 1; i < slots.length; i += 1) {
      expect(slots[i].date.isAfter(slots[i - 1].date), isTrue);
    }
    final cached = await FilmstripCacheStore(
      cache,
    ).readWeek(weekStart(DateTime.now()));
    expect(cached, isNotNull);
  });

  test('cached week keeps the same civil dates (no UTC shift)', () async {
    final store = FilmstripCacheStore(cache);
    final week = sampleWeek();
    final start = weekStart(DateTime.now());

    await store.writeWeek(start, week);
    final restored = await store.readWeek(start);

    expect(restored, isNotNull);
    expect(
      restored!.slots.map((slot) => dayString(slot.date)),
      week.slots.map((slot) => dayString(slot.date)),
    );
    expect(
      restored.slots.map((slot) => slot.anchor?.sentence),
      week.slots.map((slot) => slot.anchor?.sentence),
    );
  });

  test('an empty week renders the purposeful empty face', () async {
    gateway.week = FilmstripResponse(
      range: 'week',
      from: DateTime(2026, 12, 7),
      to: DateTime(2026, 12, 13),
      slots: [
        for (var index = 0; index < 7; index += 1)
          FilmstripSlotDto(date: DateTime(2026, 12, 7 + index)),
      ],
    );
    final container = _container(cache, gateway);
    expect(
      await container.read(filmstripProvider.future),
      isA<FilmstripEmpty>(),
    );
  });

  test('a failed fetch serves the cached week with the offline flag', () async {
    final first = _container(cache, gateway);
    await first.read(filmstripProvider.future);

    final second = _container(cache, gateway)..invalidate(filmstripProvider);
    gateway.filmstripFailure = const GatewayNetwork();
    final state = await second.read(filmstripProvider.future);

    expect(state, isA<FilmstripPopulated>());
    expect((state as FilmstripPopulated).offline, isTrue);
    expect(gateway.filmstripCalls, 2);
  });

  test('a failed fetch with no cache renders the error face', () async {
    gateway.filmstripFailure = const GatewayServer(503);
    final container = _container(cache, gateway);
    expect(
      await container.read(filmstripProvider.future),
      isA<FilmstripError>(),
    );
  });
}
