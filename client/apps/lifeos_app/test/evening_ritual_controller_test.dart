import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/data/ritual_cache_store.dart';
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
    await TodayCacheStore(cache).writeHighlight(sampleHighlight());
    container = ProviderContainer(
      overrides: [
        scopedCacheStoreProvider.overrideWith((ref) async => cache),
        timeFocusGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
  });

  EveningRitual notifier() => container.read(eveningRitualProvider.notifier);

  test('outcome patches the Highlight and upserts the anchor', () async {
    await container.read(eveningRitualProvider.future);
    await notifier().chooseOutcome(HighlightOutcome.partial);
    await notifier().setBlocker(BlockerTag.distraction);
    await notifier().setEnergy(4);
    await notifier().setFocus(2);
    await notifier().setSentence('Finished half of it, calmly.');

    await notifier().submit();

    final state = container.read(eveningRitualProvider).value!;
    expect(state.status, EveningStatus.done);
    final update = gateway.updateCalls.single.request;
    expect(update.status, 'completed');
    expect(update.blockerTag, 'distraction');
    expect(update.version, 1);
    final anchor = gateway.anchorCalls.single.request;
    expect(anchor.sentence, 'Finished half of it, calmly.');
    expect(anchor.energyRating, 4);
    expect(anchor.focusRating, 2);
    expect(anchor.photoR2Key, isNull);
    expect(
      await RitualCacheStore(cache).readEvening(todayDay()),
      isNull,
    );
  });

  test('a 409 adopts the latest Highlight and allows a retry', () async {
    await container.read(eveningRitualProvider.future);
    await notifier().chooseOutcome(HighlightOutcome.yes);
    await notifier().setSentence('A good day.');
    gateway.updateFailure = GatewayVersionConflict(
      sampleHighlight(version: 5),
    );

    await notifier().submit();

    var state = container.read(eveningRitualProvider).value!;
    expect(state.status, EveningStatus.conflict);
    expect(state.latest?.version, 5);
    final cached = await TodayCacheStore(cache).readHighlight(todayDay());
    expect(cached?.version, 5);

    gateway.updateFailure = null;
    await notifier().submit();

    state = container.read(eveningRitualProvider).value!;
    expect(state.status, EveningStatus.done);
    expect(gateway.updateCalls, hasLength(2));
    expect(gateway.updateCalls.last.key, gateway.updateCalls.first.key);
  });

  test('a failed photo upload still saves the sentence-only anchor', () async {
    await container.read(eveningRitualProvider.future);
    await notifier().chooseOutcome(HighlightOutcome.yes);
    await notifier().setSentence('The light was perfect.');
    await notifier().attachPhoto(
      Uint8List.fromList(List<int>.generate(8, (index) => index)),
      'image/jpeg',
    );
    gateway.photoFailure = const GatewayNetwork();

    await notifier().submit();

    final state = container.read(eveningRitualProvider).value!;
    expect(state.status, EveningStatus.done);
    expect(state.photoFailed, isTrue);
    expect(gateway.anchorCalls.single.request.photoR2Key, isNull);
  });

  test('an offline sync keeps the draft and replays the same key', () async {
    await container.read(eveningRitualProvider.future);
    await notifier().chooseOutcome(HighlightOutcome.no);
    await notifier().setBlocker(BlockerTag.lowEnergy);
    await notifier().setSentence('Too tired to push today.');
    gateway.anchorFailure = const GatewayNetwork();

    await notifier().submit();

    expect(
      container.read(eveningRitualProvider).value!.status,
      EveningStatus.offline,
    );
    expect(await RitualCacheStore(cache).readEvening(todayDay()), isNotNull);
    expect(await TodayCacheStore(cache).readPendingSync(todayDay()), isTrue);

    gateway.anchorFailure = null;
    await notifier().submit();

    expect(
      container.read(eveningRitualProvider).value!.status,
      EveningStatus.done,
    );
    expect(gateway.anchorCalls, hasLength(2));
    expect(gateway.anchorCalls[1].key, gateway.anchorCalls[0].key);
    expect(await TodayCacheStore(cache).readPendingSync(todayDay()), isFalse);
  });

  test('an outcome of no keeps the Highlight locked', () async {
    await container.read(eveningRitualProvider.future);
    await notifier().chooseOutcome(HighlightOutcome.no);
    await notifier().setBlocker(BlockerTag.unplannedWork);
    await notifier().setSentence('The day took over.');

    await notifier().submit();

    expect(gateway.updateCalls.single.request.status, 'locked');
    expect(gateway.updateCalls.single.request.blockerTag, 'unplanned_work');
  });
}
