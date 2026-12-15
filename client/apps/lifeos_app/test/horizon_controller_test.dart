import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/data/horizon_cache_store.dart';
import 'package:lifeos_app/features/horizon/data/horizon_gateway.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';

import 'task103b_support.dart';

class _FakeHorizonGateway extends HorizonGateway {
  _FakeHorizonGateway({
    HorizonWindowResult? window,
    this.tasks = const [],
    this.connected = false,
    this.fail = false,
    this.windowNotConnected = false,
  }) : window = window ?? const HorizonWindowResult(events: [], busy: []),
       super(Dio());

  final HorizonWindowResult window;
  final List<HorizonQueueTask> tasks;
  final bool connected;
  final bool fail;
  final bool windowNotConnected;

  @override
  Future<HorizonWindowResult> fetchWindow({
    required DateTime start,
    required DateTime end,
  }) async {
    if (fail) throw const HorizonNetworkFailure();
    if (windowNotConnected) throw const HorizonServerFailure(409);
    return window;
  }

  @override
  Future<List<HorizonQueueTask>> fetchExternalTasks() async {
    if (fail) throw const HorizonNetworkFailure();
    return tasks;
  }

  @override
  Future<bool> googleConnected() async {
    if (fail) throw const HorizonNetworkFailure();
    return connected;
  }

  @override
  Future<String> googleAuthorizeUrl() async {
    if (fail) throw const HorizonNetworkFailure();
    return 'https://accounts.google.test/o/oauth2/auth?state=state-1';
  }
}

ProviderContainer _container(
  ScopedCacheStore store,
  _FakeHorizonGateway gateway,
) {
  return ProviderContainer(
    overrides: [
      scopedCacheStoreProvider.overrideWith((ref) async => store),
      horizonGatewayProvider.overrideWithValue(gateway),
    ],
  );
}

void main() {
  test('horizon_controller_states_transition', () async {
    final day = DateTime.now();
    final start = DateTime(day.year, day.month, day.day, 9);
    final end = DateTime(day.year, day.month, day.day, 10);

    // Populated: calendar window + ClickUp queues + Highlight are composed.
    final populatedStore = await memoryScopedStore();
    await TodayCacheStore(populatedStore).writeHighlight(
      sampleHighlight(date: day, title: 'Ship Horizon'),
    );
    final populated = _container(
      populatedStore,
      _FakeHorizonGateway(
        connected: true,
        window: HorizonWindowResult(
          events: [
            HorizonCalendarEvent(
              title: 'Coworker sync',
              start: start,
              end: end,
              isOwned: false,
              providerEventId: 'coworker-meeting',
            ),
            HorizonCalendarEvent(
              title: 'LifeOS block',
              start: end,
              end: end.add(const Duration(hours: 1)),
              isOwned: true,
              lifeosEventId: 'lifeos:1',
            ),
          ],
          busy: [HorizonBusyBlock(start: start, end: end)],
        ),
        tasks: const [
          HorizonQueueTask(
            title: 'Ship invoice',
            status: 'open',
            pillarKey: 'career',
            workspaceTag: 'career_income',
          ),
          HorizonQueueTask(
            title: 'Design venture',
            status: 'open',
            pillarKey: 'business',
            workspaceTag: 'business_mission',
          ),
        ],
      ),
    );
    addTearDown(populated.dispose);
    final populatedState = await populated.read(
      horizonControllerProvider.future,
    );
    expect(populatedState, isA<HorizonPopulated>());
    final timeline = (populatedState as HorizonPopulated).timeline;
    expect(timeline.highlightTitle, 'Ship Horizon');
    expect(timeline.googleConnected, isTrue);
    expect(timeline.events, hasLength(2));
    expect(timeline.busy, hasLength(1));
    expect(timeline.workQueue.single.title, 'Ship invoice');
    expect(timeline.privateQueue.single.title, 'Design venture');

    // Empty: no calendar data, no tasks, no Highlight.
    final emptyStore = await memoryScopedStore();
    final empty = _container(emptyStore, _FakeHorizonGateway());
    addTearDown(empty.dispose);
    expect(
      await empty.read(horizonControllerProvider.future),
      isA<HorizonEmpty>(),
    );

    // Error: network failure with nothing cached.
    final errorStore = await memoryScopedStore();
    final error = _container(errorStore, _FakeHorizonGateway(fail: true));
    addTearDown(error.dispose);
    expect(
      await error.read(horizonControllerProvider.future),
      isA<HorizonError>(),
    );
  });

  test(
    'calendar_not_connected_409_renders_empty_or_populated_not_error',
    () async {
      // No Google registration: /calendar/busy answers 409. With no tasks and
      // no Highlight the tab reaches the Empty connect face, never Error.
      final emptyStore = await memoryScopedStore();
      final empty = _container(
        emptyStore,
        _FakeHorizonGateway(windowNotConnected: true),
      );
      addTearDown(empty.dispose);
      expect(
        await empty.read(horizonControllerProvider.future),
        isA<HorizonEmpty>(),
      );

      // With ClickUp tasks the timeline still populates around the empty
      // window.
      final populatedStore = await memoryScopedStore();
      final populated = _container(
        populatedStore,
        _FakeHorizonGateway(
          windowNotConnected: true,
          tasks: const [
            HorizonQueueTask(
              title: 'Ship invoice',
              status: 'open',
              pillarKey: 'career',
              workspaceTag: 'career_income',
            ),
          ],
        ),
      );
      addTearDown(populated.dispose);
      final state = await populated.read(horizonControllerProvider.future);
      expect(state, isA<HorizonPopulated>());
      final timeline = (state as HorizonPopulated).timeline;
      expect(timeline.events, isEmpty);
      expect(timeline.workQueue.single.title, 'Ship invoice');
    },
  );

  test('horizon_offline_serves_cached_timeline', () async {
    final store = await memoryScopedStore();
    final cached = HorizonTimeline(
      events: [
        HorizonCalendarEvent(
          title: 'Coworker sync',
          start: DateTime(2026, 12, 12, 9),
          end: DateTime(2026, 12, 12, 10),
          isOwned: false,
        ),
      ],
      tasks: const [
        HorizonQueueTask(
          title: 'Ship invoice',
          status: 'open',
          pillarKey: 'career',
          workspaceTag: 'career_income',
        ),
      ],
      highlightTitle: 'Ship Horizon',
      googleConnected: true,
    );
    await HorizonCacheStore(store).write(cached);

    final container = _container(store, _FakeHorizonGateway(fail: true));
    addTearDown(container.dispose);
    final state = await container.read(horizonControllerProvider.future);
    expect(state, isA<HorizonOffline>());
    final offline = state as HorizonOffline;
    expect(offline.timeline.highlightTitle, 'Ship Horizon');
    expect(offline.timeline.events.single.title, 'Coworker sync');
    expect(offline.timeline.workQueue.single.title, 'Ship invoice');
  });

  test('horizon_timeline_splits_work_and_private_queues', () {
    const work = HorizonQueueTask(
      title: 'Day job',
      status: 'open',
      pillarKey: 'career',
      workspaceTag: 'career_income',
    );
    const privateTask = HorizonQueueTask(
      title: 'Venture',
      status: 'done',
      pillarKey: 'business',
      workspaceTag: 'business_mission',
    );
    const timeline = HorizonTimeline(tasks: [work, privateTask]);
    expect(timeline.workQueue, [work]);
    expect(timeline.privateQueue, [privateTask]);
    expect(privateTask.isDone, isTrue);
    expect(work.isDone, isFalse);
    expect(const HorizonTimeline().hasAnyData, isFalse);

    // Cache round-trip preserves every surface.
    final restored = HorizonTimeline.fromJson(timeline.toJson());
    expect(restored.tasks, hasLength(2));
    expect(restored.workQueue.single.title, 'Day job');
  });
}
