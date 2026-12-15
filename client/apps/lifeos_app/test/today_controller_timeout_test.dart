import 'dart:async';

import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';

import 'task103b_support.dart';

/// A store whose per-user key never resolves — the shape of a Keychain call
/// that blocks on the system dialog (TASK-012).
ScopedCacheStore _hangingStore() {
  final db = LifeOsDatabase(NativeDatabase.memory());
  return ScopedCacheStore(db, () => Completer<String>().future);
}

void main() {
  test('a hung cache read falls back to TodayHomeError within loadGuard', () {
    fakeAsync((async) {
      final container = ProviderContainer(
        overrides: [
          scopedCacheStoreProvider.overrideWith(
            (ref) async => _hangingStore(),
          ),
        ],
      );
      final states = <TodayHomeState>[];
      container.listen(
        todayHomeProvider,
        (_, next) {
          final value = next.value;
          if (value != null) states.add(value);
        },
        fireImmediately: true,
      );

      // Still shimmering before the guard elapses (5 s).
      async.elapse(const Duration(seconds: 4));
      expect(states, isEmpty);

      async.elapse(const Duration(seconds: 1));
      expect(states, isNotEmpty);
      expect(states.last, isA<TodayHomeError>());

      // 1-tap Retry re-enters loading and settles on the calm error face.
      container.read(todayHomeProvider.notifier).refresh();
      async.flushMicrotasks();
      expect(container.read(todayHomeProvider).isLoading, isTrue);
      async.elapse(TodayHome.loadGuard);
      expect(container.read(todayHomeProvider).value, isA<TodayHomeError>());

      container.dispose();
    });
  });

  test('a failed cache read maps to TodayHomeError', () async {
    final container = ProviderContainer(
      overrides: [
        scopedCacheStoreProvider.overrideWith(
          (ref) async => throw StateError('keychain denied'),
        ),
      ],
    );
    addTearDown(container.dispose);

    final state = await container.read(todayHomeProvider.future);
    expect(state, isA<TodayHomeError>());
  });

  test('a reachable cache reaches the populated face', () async {
    final store = await memoryScopedStore();
    await TodayCacheStore(store).writeHighlight(sampleHighlight());
    final container = ProviderContainer(
      overrides: [
        scopedCacheStoreProvider.overrideWith((ref) async => store),
      ],
    );
    addTearDown(container.dispose);

    final state = await container.read(todayHomeProvider.future);
    expect(state, isA<TodayHomePopulated>());
    expect(
      (state as TodayHomePopulated).highlight.title,
      'Ship the Today Home',
    );
  });
}
