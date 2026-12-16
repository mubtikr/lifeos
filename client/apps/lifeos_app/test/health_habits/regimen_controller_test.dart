import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_buffer_activity_host.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';

import 'task303b_support.dart';
import 'task304b_support.dart';

void main() {
  late FakeRegimenGateway gateway;
  late CachedRegimenRepository repository;
  late FakeRegimenBufferActivityHost host;
  late ProviderContainer container;

  Future<RegimenStackState> load() => container.read(
    regimenStackControllerProvider.future,
  );

  setUp(() {
    gateway = FakeRegimenGateway();
    repository = CachedRegimenRepository(
      gateway: gateway,
      cache: MemoryHealthCache(),
    );
    host = FakeRegimenBufferActivityHost();
    container = ProviderContainer(
      overrides: [
        regimenRepositoryProvider.overrideWith((ref) async => repository),
        regimenBufferActivityHostProvider.overrideWithValue(host),
      ],
    );
    addTearDown(container.dispose);
  });

  test('loads the populated state with the derived lab series', () async {
    final state = await load();
    expect(state, isA<RegimenStackPopulated>());
    final data = state as RegimenStackPopulated;
    expect(data.stack.groups, hasLength(3));
    expect(data.labSeries, hasLength(3));
    expect(data.buffer, isNull);
    expect(data.stockItems.first.regimenId, 'reg-levo');
    expect(data.labsFailed, isFalse);
  });

  test('loads the empty face when nothing exists', () async {
    gateway
      ..stack = const DayStackView.empty()
      ..regimens = []
      ..labs = [];
    final state = await load();
    expect(state, isA<RegimenStackEmpty>());
  });

  test('loads the calm error face when offline with no cache', () async {
    gateway.failure = const HealthFailure(
      'offline',
      kind: HealthFailureKind.offline,
    );
    final state = await load();
    expect(state, isA<RegimenStackError>());
  });

  test('offline cached stack loads the offline face', () async {
    // Warm the cache, then fail the transport.
    final online = ProviderContainer(
      overrides: [
        regimenRepositoryProvider.overrideWith((ref) async => repository),
        regimenBufferActivityHostProvider.overrideWithValue(host),
      ],
    );
    addTearDown(online.dispose);
    await online.read(regimenStackControllerProvider.future);
    gateway.failure = const HealthFailure(
      'offline',
      kind: HealthFailureKind.offline,
    );
    final state = await load();
    expect(state, isA<RegimenStackOffline>());
  });

  test('labs failure keeps the stack but marks labsFailed', () async {
    gateway.labsFailure = const HealthFailure('labs down');
    final state = await load();
    expect(state, isA<RegimenStackPopulated>());
    expect((state as RegimenStackPopulated).labsFailed, isTrue);
    expect(state.labSeries, isEmpty);
  });

  test(
    'take logs one deterministic dose and syncs the buffer activity',
    () async {
      final state = await load() as RegimenStackPopulated;
      final levo = state.stack.slots.first;
      // Server state after the dose lands: slot now taken.
      gateway.stack = sampleDayStack(withTakenFasted: true);
      final ok = await container
          .read(regimenStackControllerProvider.notifier)
          .take(levo);
      expect(ok, isTrue);
      expect(gateway.logDoseCalls, hasLength(1));
      expect(gateway.logDoseCalls.single.action, 'taken');
      expect(host.starts, hasLength(1));
      expect(host.starts.single.regimenName, 'Levothyroxine');
      final next =
          container.read(regimenStackControllerProvider).value!
              as RegimenStackPopulated;
      expect(next.buffer, isNotNull);
      expect(next.buffer!.safeAt, host.starts.single.safeAt);
    },
  );

  test('double-tap while a dose log is in flight is ignored', () async {
    final state = await load() as RegimenStackPopulated;
    final levo = state.stack.slots.first;
    final notifier = container.read(regimenStackControllerProvider.notifier);
    final results = await Future.wait([
      notifier.take(levo),
      notifier.take(levo),
    ]);
    expect(results.where((ok) => ok), hasLength(1));
    expect(gateway.logDoseCalls, hasLength(1));
    final next =
        container.read(regimenStackControllerProvider).value!
            as RegimenStackPopulated;
    expect(next.pendingRegimenIds, isEmpty);
  });

  test('logging a non-fasted dose ends any running buffer activity', () async {
    final state = await load() as RegimenStackPopulated;
    final lunch = state.stack.groups
        .firstWhere((g) => g.key == SlotGroupKey.withLunch)
        .slots
        .first;
    final ok = await container
        .read(regimenStackControllerProvider.notifier)
        .take(lunch);
    expect(ok, isTrue);
    expect(host.starts, isEmpty);
    // One end from the initial load (no active buffer) + one from the dose.
    expect(host.endCalls, 2);
  });

  test(
    'initial load starts the Live Activity for an active fasted buffer',
    () async {
      final takenAt = DateTime.now().subtract(const Duration(minutes: 10));
      gateway.stack = sampleDayStack(
        withTakenFasted: true,
        fastedTakenAt: takenAt,
      );
      final state = await load() as RegimenStackPopulated;
      expect(state.buffer, isNotNull);
      expect(host.starts, hasLength(1));
      expect(host.starts.single.regimenName, 'Levothyroxine');
      expect(host.starts.single.safeAt, state.buffer!.safeAt);
    },
  );

  test(
    'initial load ends a stale Live Activity when the buffer lapsed',
    () async {
      gateway.stack = sampleDayStack(
        withTakenFasted: true,
        fastedTakenAt: DateTime.now().subtract(const Duration(hours: 2)),
      );
      final state = await load() as RegimenStackPopulated;
      expect(state.buffer, isNull);
      expect(host.starts, isEmpty);
      expect(host.endCalls, 1);
    },
  );

  test('takeAll logs every pending slot in the group', () async {
    final state = await load() as RegimenStackPopulated;
    final morning = state.stack.groups.first;
    final ok = await container
        .read(regimenStackControllerProvider.notifier)
        .takeAll(morning);
    expect(ok, isTrue);
    expect(gateway.logDoseCalls, hasLength(1));
    expect(gateway.logDoseCalls.single.regimenId, 'reg-levo');
    // Fasted outcome surfaced via the authoritative safe instant.
    expect(host.starts, hasLength(1));
  });

  test('autoSpaceSafely applies each proposal anchor', () async {
    await load();
    final ok = await container
        .read(regimenStackControllerProvider.notifier)
        .autoSpaceSafely();
    expect(ok, isTrue);
    expect(gateway.anchorPatches, hasLength(2));
    expect(gateway.anchorPatches.first.proposedAnchor, 'with_main_meal');
    expect(gateway.anchorPatches.last.proposedAnchor, 'before_sleep');
  });

  test('restock adds the pack and refreshes the stack', () async {
    await load();
    final ok = await container
        .read(regimenStackControllerProvider.notifier)
        .restock(regimenId: 'reg-levo', pillsAdded: 30);
    expect(ok, isTrue);
    expect(gateway.restockCalls.single.pillsAdded, 30);
    final next =
        container.read(regimenStackControllerProvider).value!
            as RegimenStackPopulated;
    expect(
      next.regimens.firstWhere((r) => r.id == 'reg-levo').pillsRemaining,
      38,
    );
  });

  test(
    'create + update regimen and add lab result refresh the stack',
    () async {
      await load();
      final notifier = container.read(regimenStackControllerProvider.notifier);
      expect(
        await notifier.createRegimen(
          name: 'Vitamin D3',
          regimenType: 'daily_supplement',
        ),
        isTrue,
      );
      expect(gateway.createRegimenCalls.single['name'], 'Vitamin D3');
      expect(
        await notifier.updateRegimen('reg-levo', name: 'Levothyroxine'),
        isTrue,
      );
      expect(gateway.updateCalls.single.regimenId, 'reg-levo');
      expect(
        await notifier.addLabResult(biomarkerKey: 'tsh', value: '3.0000'),
        isTrue,
      );
      expect(gateway.createLabCalls.single['biomarker_key'], 'tsh');
    },
  );

  test('failed take returns false without throwing', () async {
    await load();
    gateway.logFailure = const HealthFailure('server down');
    final ok = await container
        .read(regimenStackControllerProvider.notifier)
        .take(sampleSlot());
    expect(ok, isFalse);
  });
}
