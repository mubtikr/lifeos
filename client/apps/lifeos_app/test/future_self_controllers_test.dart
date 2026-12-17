import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_cache_store.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';

import 'future_self/future_self_support.dart';

ProviderContainer _container(
  FakeFutureSelfGateway gateway,
  MemoryFutureSelfCache cache,
) => ProviderContainer(
  overrides: [
    futureSelfGatewayProvider.overrideWithValue(gateway),
    futureSelfCacheStoreProvider.overrideWith((ref) async => cache),
  ],
);

void main() {
  test(
    'online load returns Populated and writes the encrypted cache',
    () async {
      final gateway = FakeFutureSelfGateway(snapshot: sampleSnapshot());
      final cache = MemoryFutureSelfCache();
      final container = _container(gateway, cache);
      addTearDown(container.dispose);

      final state = await container.read(futureSelfControllerProvider.future);
      expect(state, isA<FutureSelfPopulated>());
      final populated = state as FutureSelfPopulated;
      expect(populated.snapshot.goals, hasLength(3));
      expect(populated.offline, isFalse);
      expect(cache.values.keys, containsAll(['snapshot', 'thread']));
    },
  );

  test('offline with a cached snapshot serves the Offline face', () async {
    final cache = MemoryFutureSelfCache()
      ..values['snapshot'] = jsonEncode(sampleSnapshot().toJson())
      ..values['thread'] = jsonEncode([
        for (final message in sampleThread()) message.toJson(),
      ]);
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      failure: const FutureSelfFailure(
        'down',
        kind: FutureSelfFailureKind.offline,
      ),
    );
    final container = _container(gateway, cache);
    addTearDown(container.dispose);

    final state = await container.read(futureSelfControllerProvider.future);
    expect(state, isA<FutureSelfOffline>());
    final offline = state as FutureSelfOffline;
    expect(offline.offline, isTrue);
    expect(offline.snapshot.goals.first.title, 'Business Launch Season');
    expect(offline.thread.single.text, 'How did my week look?');
  });

  test('offline without a cache returns the calm Error face', () async {
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      failure: const FutureSelfFailure(
        'down',
        kind: FutureSelfFailureKind.offline,
      ),
    );
    final container = _container(gateway, MemoryFutureSelfCache());
    addTearDown(container.dispose);
    final state = await container.read(futureSelfControllerProvider.future);
    expect(state, isA<FutureSelfError>());
  });

  test('server failure returns Error even when a cache exists', () async {
    final cache = MemoryFutureSelfCache()
      ..values['snapshot'] = jsonEncode(sampleSnapshot().toJson());
    final gateway = FakeFutureSelfGateway(
      snapshot: sampleSnapshot(),
      failure: const FutureSelfFailure('500'),
    );
    final container = _container(gateway, cache);
    addTearDown(container.dispose);
    final state = await container.read(futureSelfControllerProvider.future);
    expect(state, isA<FutureSelfError>());
  });

  test('an empty snapshot renders the Empty face', () async {
    final gateway = FakeFutureSelfGateway(snapshot: emptySnapshot);
    final container = _container(gateway, MemoryFutureSelfCache());
    addTearDown(container.dispose);
    final state = await container.read(futureSelfControllerProvider.future);
    expect(state, isA<FutureSelfEmpty>());
  });

  test(
    'coach thread appends the user turn, the reply and retries cleanly',
    () async {
      final gateway = FakeFutureSelfGateway(
        snapshot: sampleSnapshot(),
        reply: sampleCoachReply(),
      );
      final container = ProviderContainer(
        overrides: [futureSelfGatewayProvider.overrideWithValue(gateway)],
      );
      addTearDown(container.dispose);

      await container.read(coachThreadProvider.notifier).send('Plan my week');
      var thread = container.read(coachThreadProvider);
      expect(thread.messages, hasLength(2));
      expect(thread.messages.first.role, CoachRole.user);
      expect(thread.messages.last.text, sampleCoachReply().text);
      expect(thread.messages.last.cards, hasLength(4));
      expect(thread.failed, isFalse);
      expect(gateway.sentMessages, ['Plan my week']);

      // Failure keeps the thread and offers inline retry without duplicating
      // the user bubble.
      gateway.failure = const FutureSelfFailure(
        'down',
        kind: FutureSelfFailureKind.offline,
      );
      await container.read(coachThreadProvider.notifier).send('Next step');
      thread = container.read(coachThreadProvider);
      expect(thread.failed, isTrue);
      expect(thread.messages, hasLength(3));

      gateway.failure = null;
      await container.read(coachThreadProvider.notifier).retryLast();
      thread = container.read(coachThreadProvider);
      expect(thread.failed, isFalse);
      expect(thread.messages, hasLength(4));
      expect(gateway.sentMessages, ['Plan my week', 'Next step', 'Next step']);
    },
  );

  test('hydration seeds the thread only when it is empty', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(coachThreadProvider.notifier)
      ..hydrate(sampleThread())
      ..hydrate([
        const CoachMessageView(id: 'other', role: CoachRole.user, text: 'x'),
        const CoachMessageView(id: 'other-2', role: CoachRole.user, text: 'y'),
      ]);
    expect(container.read(coachThreadProvider).messages, hasLength(1));
  });

  test('card views round-trip through JSON for the cache', () {
    final reply = sampleCoachReply();
    final restored = CoachMessageView.fromJson(reply.toJson());
    expect(restored.cards, hasLength(4));
    expect(restored.cards[0], isA<AcquisitionRoiCardView>());
    expect(restored.cards[1], isA<WeeklyScorecardCardView>());
    expect(restored.cards[2], isA<SupervisorProposalCardView>());
    expect(restored.cards[3], isA<McpApprovalCardView>());
    expect(
      (restored.cards[1] as WeeklyScorecardCardView).pillarMomentum,
      hasLength(6),
    );
  });
}
