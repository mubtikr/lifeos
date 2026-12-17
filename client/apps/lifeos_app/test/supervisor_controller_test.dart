import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/horizon/data/calendar_write_host.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:material_ui/material_ui.dart';

import 'supervisor_support.dart';
import 'task103b_support.dart';

Future<ProviderContainer> _container(
  FakeSupervisorGateway gateway, {
  ScopedCacheStore? cache,
  FakeCalendarWriteHost? host,
  TargetPlatform platform = TargetPlatform.android,
}) async {
  final store = cache ?? await memoryScopedStore();
  final container = ProviderContainer(
    overrides: [
      supervisorGatewayProvider.overrideWithValue(gateway),
      scopedCacheStoreProvider.overrideWith((ref) async => store),
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(platform: platform),
      ),
      if (host != null) calendarWriteHostProvider.overrideWithValue(host),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

SupervisorProposalsPopulated _populated(ProviderContainer container) =>
    container.read(supervisorProposalsProvider).value!
        as SupervisorProposalsPopulated;

void main() {
  test('loads pending proposals into the populated face', () async {
    final gateway = FakeSupervisorGateway();
    final container = await _container(gateway);
    final state = await container.read(supervisorProposalsProvider.future);
    expect(state, isA<SupervisorProposalsPopulated>());
    expect((state as SupervisorProposalsPopulated).proposals, hasLength(2));
    expect(state.proposals.first.id, 'proposal-1');
    expect(state.offline, isFalse);
  });

  test('an empty pending list is the calm empty face', () async {
    final gateway = FakeSupervisorGateway(pending: []);
    final container = await _container(gateway);
    final state = await container.read(supervisorProposalsProvider.future);
    expect(state, isA<SupervisorProposalsEmpty>());
  });

  test(
    'an offline failure with cached proposals serves the offline face',
    () async {
      final store = await memoryScopedStore();
      await TodayCacheStore(store).writeSupervisorProposals([
        sampleProposal(),
      ]);
      final gateway = FakeSupervisorGateway(
        listFailure: const SupervisorFailure(
          'down',
          kind: SupervisorFailureKind.offline,
        ),
      );
      final container = await _container(gateway, cache: store);
      final state = await container.read(supervisorProposalsProvider.future);
      expect(state, isA<SupervisorProposalsPopulated>());
      final populated = state as SupervisorProposalsPopulated;
      expect(populated.offline, isTrue);
      expect(populated.proposals.single.id, 'proposal-1');
    },
  );

  test(
    'a failure with no cache is the error face and Retry recovers',
    () async {
      final gateway = FakeSupervisorGateway(
        listFailure: const SupervisorFailure('down'),
      );
      final container = await _container(gateway);
      final first = await container.read(supervisorProposalsProvider.future);
      expect(first, isA<SupervisorProposalsError>());

      gateway.listFailure = null;
      await container.read(supervisorProposalsProvider.notifier).refresh();
      expect(_populated(container).proposals, hasLength(2));
    },
  );

  test(
    'approve posts the id, removes the card and keeps the slot scheduled',
    () async {
      final store = await memoryScopedStore();
      final gateway = FakeSupervisorGateway();
      final container = await _container(gateway, cache: store);
      await container.read(supervisorProposalsProvider.future);

      await container
          .read(supervisorProposalsProvider.notifier)
          .approve('proposal-1');

      expect(gateway.approveCalls, ['proposal-1']);
      final state = _populated(container);
      expect(state.actionInFlight, isNull);
      expect(state.actionFailed, isFalse);
      expect(state.proposals.map((p) => p.id).toList(), ['proposal-2']);
      expect(state.scheduled, hasLength(1));
      expect(state.scheduled.single.status, 'approved');
      expect(state.scheduled.single.lifeosEventId, 'lifeos:test-proposal-1');

      final cached = await TodayCacheStore(store).readSupervisorProposals();
      expect(cached.map((p) => p.id).toList(), ['proposal-2']);
    },
  );

  test(
    'approve writes the approved event through CalendarWriteHost on iOS only',
    () async {
      final gateway = FakeSupervisorGateway();
      final host = FakeCalendarWriteHost();
      final container = await _container(
        gateway,
        host: host,
        platform: TargetPlatform.iOS,
      );
      await container.read(supervisorProposalsProvider.future);
      await container
          .read(supervisorProposalsProvider.notifier)
          .approve('proposal-1');
      expect(host.upserts, hasLength(1));
      expect(host.upserts.single.lifeosEventId, 'lifeos:test-proposal-1');
      expect(host.upserts.single.title, 'Schedule Car Oil Change & Inspection');

      final androidGateway = FakeSupervisorGateway();
      final androidHost = FakeCalendarWriteHost();
      final android = await _container(
        androidGateway,
        host: androidHost,
      );
      await android.read(supervisorProposalsProvider.future);
      await android
          .read(supervisorProposalsProvider.notifier)
          .approve('proposal-1');
      expect(androidGateway.approveCalls, ['proposal-1']);
      expect(androidHost.upserts, isEmpty);
    },
  );

  test('approve failure keeps the card and flags a calm error', () async {
    final gateway = FakeSupervisorGateway()
      ..actionFailure = const SupervisorFailure('nope');
    final container = await _container(gateway);
    await container.read(supervisorProposalsProvider.future);
    await container
        .read(supervisorProposalsProvider.notifier)
        .approve('proposal-1');
    final state = _populated(container);
    expect(state.proposals, hasLength(2));
    expect(state.scheduled, isEmpty);
    expect(state.actionFailed, isTrue);
    expect(state.actionInFlight, isNull);
  });

  test(
    'shift replaces the card with the backend next pending proposal',
    () async {
      final gateway = FakeSupervisorGateway();
      final container = await _container(gateway);
      await container.read(supervisorProposalsProvider.future);
      await container
          .read(supervisorProposalsProvider.notifier)
          .shift('proposal-1');
      expect(gateway.shiftCalls, ['proposal-1']);
      final state = _populated(container);
      final ids = state.proposals.map((p) => p.id).toList();
      expect(ids, ['proposal-2', 'shifted-proposal-1']);
      expect(state.scheduled, isEmpty);
    },
  );

  test('shift failure keeps the list and flags a calm error', () async {
    final gateway = FakeSupervisorGateway()
      ..actionFailure = const SupervisorFailure('nope');
    final container = await _container(gateway);
    await container.read(supervisorProposalsProvider.future);
    await container
        .read(supervisorProposalsProvider.notifier)
        .shift('proposal-1');
    final state = _populated(container);
    expect(state.proposals.map((p) => p.id).toList(), [
      'proposal-1',
      'proposal-2',
    ]);
    expect(state.actionFailed, isTrue);
    expect(state.actionInFlight, isNull);
  });

  test(
    'busy guard blocks double submit while an action is in flight',
    () async {
      final gate = Completer<void>();
      final gateway = FakeSupervisorGateway()..actionGate = gate;
      final container = await _container(gateway);
      await container.read(supervisorProposalsProvider.future);
      final notifier = container.read(supervisorProposalsProvider.notifier);

      final first = notifier.approve('proposal-1');
      expect(_populated(container).actionInFlight, 'proposal-1');
      await notifier.approve('proposal-1');
      await notifier.shift('proposal-1');
      await notifier.dismiss('proposal-1');
      expect(await notifier.rebalance(), isNull);

      expect(gateway.approveCalls, ['proposal-1']);
      expect(gateway.shiftCalls, isEmpty);
      expect(gateway.dismissCalls, isEmpty);
      expect(gateway.rebalanceCalls, 0);

      gate.complete();
      await first;
      expect(gateway.approveCalls, ['proposal-1']);
      expect(_populated(container).scheduled, hasLength(1));
    },
  );

  test(
    'a dismiss in flight blocks other actions even after the last card leaves',
    () async {
      final gate = Completer<void>();
      final gateway = FakeSupervisorGateway(
        pending: [sampleProposal()],
      )..actionGate = gate;
      final container = await _container(gateway);
      await container.read(supervisorProposalsProvider.future);
      final notifier = container.read(supervisorProposalsProvider.notifier);

      final dismissal = notifier.dismiss('proposal-1');
      expect(
        container.read(supervisorProposalsProvider).value,
        isA<SupervisorProposalsEmpty>(),
      );
      expect(await notifier.rebalance(), isNull);
      await notifier.approve('proposal-1');
      expect(gateway.rebalanceCalls, 0);
      expect(gateway.approveCalls, isEmpty);

      gate.complete();
      await dismissal;
      expect(gateway.dismissCalls, ['proposal-1']);
      expect(
        container.read(supervisorProposalsProvider).value,
        isA<SupervisorProposalsEmpty>(),
      );
    },
  );

  test(
    'an approve response that is not approved is rejected without fake success',
    () async {
      final gateway = FakeSupervisorGateway()..approveStatus = 'pending';
      final container = await _container(gateway);
      await container.read(supervisorProposalsProvider.future);
      await container
          .read(supervisorProposalsProvider.notifier)
          .approve('proposal-1');
      final state = _populated(container);
      expect(state.proposals, hasLength(2));
      expect(state.scheduled, isEmpty);
      expect(state.actionFailed, isTrue);
      expect(state.actionInFlight, isNull);
    },
  );

  test('dismiss removes the card immediately and calls the endpoint', () async {
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    final container = await _container(gateway, cache: store);
    await container.read(supervisorProposalsProvider.future);
    await container
        .read(supervisorProposalsProvider.notifier)
        .dismiss('proposal-1');
    expect(gateway.dismissCalls, ['proposal-1']);
    final state = _populated(container);
    expect(state.proposals.map((p) => p.id).toList(), ['proposal-2']);
    final cached = await TodayCacheStore(store).readSupervisorProposals();
    expect(cached.single.id, 'proposal-2');
  });

  test('dismiss failure restores the card with a calm error', () async {
    final gateway = FakeSupervisorGateway()
      ..actionFailure = const SupervisorFailure('nope');
    final container = await _container(gateway);
    await container.read(supervisorProposalsProvider.future);
    await container
        .read(supervisorProposalsProvider.notifier)
        .dismiss('proposal-1');
    final state = _populated(container);
    expect(state.proposals.map((p) => p.id).toList(), [
      'proposal-1',
      'proposal-2',
    ]);
    expect(state.actionFailed, isTrue);
  });

  test('rebalance opens the plan view and merges the shifted slots', () async {
    final gateway = FakeSupervisorGateway();
    final container = await _container(gateway);
    await container.read(supervisorProposalsProvider.future);
    final plan = await container
        .read(supervisorProposalsProvider.notifier)
        .rebalance(date: DateTime(2026, 12, 17));
    expect(plan, isNotNull);
    expect(gateway.rebalanceCalls, 1);
    expect(gateway.lastRebalanceDate, DateTime(2026, 12, 17));
    final state = _populated(container);
    expect(state.rebalancePlan?.shifts, hasLength(1));
    expect(state.proposals.map((p) => p.id).toList(), [
      'proposal-2',
      'rebalance-proposal-1',
    ]);
    expect(state.proposals.first.id, 'proposal-2');
  });

  test(
    'a rebalance with nothing to move keeps the calm no-op plan view',
    () async {
      final gateway = FakeSupervisorGateway(
        pending: [],
        rebalanceResult: const RebalancePlanView(triggered: false),
      );
      final container = await _container(gateway);
      await container.read(supervisorProposalsProvider.future);
      final plan = await container
          .read(supervisorProposalsProvider.notifier)
          .rebalance();
      expect(plan?.triggered, isFalse);
      final state = _populated(container);
      expect(state.proposals, isEmpty);
      expect(state.rebalancePlan?.triggered, isFalse);
      container.read(supervisorProposalsProvider.notifier).closeRebalancePlan();
      expect(
        container.read(supervisorProposalsProvider).value,
        isA<SupervisorProposalsEmpty>(),
      );
    },
  );

  test('rebalance failure keeps the entry usable with a calm flag', () async {
    final gateway = FakeSupervisorGateway()
      ..rebalanceFailure = const SupervisorFailure('down');
    final container = await _container(gateway);
    await container.read(supervisorProposalsProvider.future);
    final plan = await container
        .read(supervisorProposalsProvider.notifier)
        .rebalance();
    expect(plan, isNull);
    final state = _populated(container);
    expect(state.proposals, hasLength(2));
    expect(state.rebalanceFailed, isTrue);
    expect(state.rebalanceRunning, isFalse);
  });

  test('approving a shifted slot prunes it from the plan view', () async {
    final gateway = FakeSupervisorGateway();
    final container = await _container(gateway);
    await container.read(supervisorProposalsProvider.future);
    await container.read(supervisorProposalsProvider.notifier).rebalance();
    final movedId = _populated(container)
        .rebalancePlan!
        .shifts
        .single
        .proposal
        .id;
    await container.read(supervisorProposalsProvider.notifier).approve(movedId);
    final state = _populated(container);
    expect(state.rebalancePlan, isNull);
    expect(state.proposals.every((p) => p.id != movedId), isTrue);
    expect(state.scheduled.single.id, movedId);
  });

  test('bindSupervisorProposal matches only a unique exact pending title', () {
    final pending = [
      sampleProposal(),
      sampleProposal(id: 'dup-a', title: 'Duplicate'),
      sampleProposal(id: 'dup-b', title: 'Duplicate'),
      sampleProposal(id: 'closed', title: 'Closed', status: 'dismissed'),
    ];
    expect(
      bindSupervisorProposal(pending, 'Schedule Car Oil Change & Inspection'),
      'proposal-1',
    );
    expect(bindSupervisorProposal(pending, 'Duplicate'), isNull);
    expect(bindSupervisorProposal(pending, 'Closed'), isNull);
    expect(bindSupervisorProposal(pending, 'Unknown'), isNull);
    expect(bindSupervisorProposal(pending, '  '), isNull);
  });
}
