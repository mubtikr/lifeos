import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/rituals/application/morning_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/data/ritual_cache_store.dart';
import 'package:lifeos_app/features/rituals/domain/ritual_slots.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';

import 'task103b_support.dart';

void main() {
  late ScopedCacheStore cache;
  late FakeGateway gateway;
  late ProviderContainer container;

  setUp(() async {
    cache = await memoryScopedStore();
    gateway = FakeGateway();
    container = ProviderContainer(
      overrides: [
        scopedCacheStoreProvider.overrideWith((ref) async => cache),
        timeFocusGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
  });

  MorningRitual notifier() => container.read(morningRitualProvider.notifier);

  test('lock posts the Highlight and caches it', () async {
    await container.read(morningRitualProvider.future);
    await notifier().updateTitle('Ship the Today Home');
    await notifier().updateCategory(HighlightCategory.urgency);
    await notifier().selectSlot(
      RitualSlot(
        start: DateTime(2026, 12, 12, 16),
        end: DateTime(2026, 12, 12, 17, 30),
      ),
    );

    await notifier().lock();

    final state = container.read(morningRitualProvider).value!;
    expect(state.status, MorningRitualStatus.locked);
    final call = gateway.lockCalls.single;
    expect(call.request.title, 'Ship the Today Home');
    expect(call.request.category, 'urgency');
    expect(call.request.scheduledStart, DateTime(2026, 12, 12, 16));
    expect(call.key, isNotEmpty);
    final cached = await TodayCacheStore(cache).readHighlight(todayDay());
    expect(cached, isNotNull);
    expect(await RitualCacheStore(cache).readMorning(todayDay()), isNull);
  });

  test(
    'retry reuses the same idempotency key after a network failure',
    () async {
      await container.read(morningRitualProvider.future);
      await notifier().updateTitle('Ship the Today Home');
      gateway.lockFailure = const GatewayNetwork();

      await notifier().lock();
      expect(
        container.read(morningRitualProvider).value!.status,
        MorningRitualStatus.offline,
      );
      final draft = await RitualCacheStore(cache).readMorning(todayDay());
      expect(draft, isNotNull);
      expect(
        await TodayCacheStore(cache).readPendingSync(todayDay()),
        isTrue,
      );

      gateway.lockFailure = null;
      await notifier().lock();

      expect(gateway.lockCalls, hasLength(2));
      expect(gateway.lockCalls[1].key, gateway.lockCalls[0].key);
      expect(
        container.read(morningRitualProvider).value!.status,
        MorningRitualStatus.locked,
      );
      expect(
        await TodayCacheStore(cache).readPendingSync(todayDay()),
        isFalse,
      );
    },
  );

  test('a server failure surfaces the calm error state', () async {
    await container.read(morningRitualProvider.future);
    await notifier().updateTitle('Ship the Today Home');
    gateway.lockFailure = const GatewayServer(500);

    await notifier().lock();

    expect(
      container.read(morningRitualProvider).value!.status,
      MorningRitualStatus.error,
    );
  });

  test('the draft restores after the provider is disposed', () async {
    await container.read(morningRitualProvider.future);
    await notifier().updateTitle('Keep this across a pause');

    container.invalidate(morningRitualProvider);
    final restored = await container.read(morningRitualProvider.future);

    expect(restored.title, 'Keep this across a pause');
  });
}
