import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';

import '../future_self/future_self_support.dart';
import 'mcp_hub_support.dart';

class _GatedProgressGateway extends FakeMcpHubGateway {
  Completer<void>? progressGate;

  @override
  Future<McpGoalProgressDto> fetchGoalProgress(String bindingId) async {
    final gate = progressGate;
    if (gate != null) await gate.future;
    return super.fetchGoalProgress(bindingId);
  }
}

ProviderContainer _container(
  FakeMcpHubGateway gateway, {
  FakeFutureSelfGateway? coach,
}) {
  final container = ProviderContainer(
    overrides: [
      mcpHubGatewayProvider.overrideWithValue(gateway),
      futureSelfGatewayProvider.overrideWithValue(
        coach ??
            FakeFutureSelfGateway(
              snapshot: const FutureSelfSnapshot(
                antiVision: '',
                visionStatements: [],
                goals: [],
              ),
            ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('build loads servers, tools, bindings, options and progress', () async {
    final gateway = FakeMcpHubGateway();
    final container = _container(gateway);
    final hub = await container.read(mcpHubControllerProvider.future);

    expect(hub.servers, hasLength(2));
    expect(hub.toolsByServer[remoteServerId], hasLength(3));
    expect(hub.toolsByServer[macServerId], hasLength(2));
    expect(hub.bindings.single.id, chessBindingId);
    expect(hub.goals, hasLength(2));
    expect(hub.habits, hasLength(2));
    expect(hub.progressByBinding[chessBindingId]?.metricCurrent, '1640');
    expect(hub.progressErrors, isEmpty);
    expect(hub.reachable[remoteServerId], isTrue);
    expect(hub.reachable.containsKey(macServerId), isFalse);

    expect(serverHealth(hub.servers[0], hub.reachable), McpServerHealth.online);
    expect(
      serverHealth(hub.servers[1], hub.reachable),
      McpServerHealth.macAsleep,
    );
    expect(gateway.progressRequests, [chessBindingId]);
  });

  test(
    'build tolerates missing tools and progress per server/binding',
    () async {
      final gateway = FakeMcpHubGateway()
        ..toolsFailure = const McpHubFailure('tools down')
        ..progressFailure = const McpHubFailure('progress down');
      final container = _container(gateway);
      final hub = await container.read(mcpHubControllerProvider.future);

      expect(hub.toolsByServer[remoteServerId], isEmpty);
      expect(hub.toolsByServer[macServerId], isEmpty);
      expect(hub.progressByBinding, isEmpty);
      expect(hub.progressErrors[chessBindingId], isTrue);
    },
  );

  test(
    'initial load failure surfaces AsyncError and refresh recovers',
    () async {
      final gateway = FakeMcpHubGateway()
        ..fetchServersFailure = const McpHubFailure(
          'offline',
          kind: McpHubFailureKind.offline,
        );
      final container = _container(gateway);
      final subscription = container.listen(
        mcpHubControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      for (var i = 0; i < 10; i += 1) {
        if (container.read(mcpHubControllerProvider) is! AsyncLoading) break;
        await Future<void>.delayed(Duration.zero);
      }
      expect(
        container.read(mcpHubControllerProvider),
        isA<AsyncError<McpHubState>>(),
      );

      gateway.fetchServersFailure = null;
      await container.read(mcpHubControllerProvider.notifier).refresh();
      final state = container.read(mcpHubControllerProvider);
      expect(state, isA<AsyncData<McpHubState>>());
      expect(state.value?.servers, hasLength(2));
    },
  );

  test('refresh keeps previous data visible when reload fails', () async {
    final gateway = FakeMcpHubGateway();
    final container = _container(gateway);
    final initial = await container.read(mcpHubControllerProvider.future);
    expect(gateway.fetchServersCalls, 1);

    gateway.fetchServersFailure = const McpHubFailure(
      'offline',
      kind: McpHubFailureKind.offline,
    );
    await container.read(mcpHubControllerProvider.notifier).refresh();
    final state = container.read(mcpHubControllerProvider);
    expect(state, isA<AsyncData<McpHubState>>());
    expect(state.value?.servers, same(initial.servers));
    expect(gateway.fetchServersCalls, 2);
  });

  test(
    'registerServer appends remote and mac servers with health defaults',
    () async {
      final gateway = FakeMcpHubGateway();
      final container = _container(gateway);
      await container.read(mcpHubControllerProvider.future);
      final controller = container.read(mcpHubControllerProvider.notifier);

      final remote = await controller.registerServer(
        RegisterServerRequest(
          name: 'Writing coach',
          transport: 'streamable_http',
          endpointOrCmd: 'https://writing.example/mcp',
        ),
      );
      expect(gateway.registeredRequests, hasLength(1));
      var hub = container.read(mcpHubControllerProvider).value!;
      expect(hub.servers.last.id, remote.id);
      expect(hub.toolsByServer[remote.id], isEmpty);
      expect(hub.reachable[remote.id], isTrue);

      final mac = await controller.registerServer(
        RegisterServerRequest(
          name: 'Mac bridge',
          transport: 'mac_stdio',
          endpointOrCmd: '/usr/local/bin/lifeos-mcp',
          trustedLocal: true,
        ),
      );
      hub = container.read(mcpHubControllerProvider).value!;
      expect(hub.servers.last.id, mac.id);
      expect(hub.reachable.containsKey(mac.id), isFalse);
      expect(
        serverHealth(hub.servers.last, hub.reachable),
        McpServerHealth.macAsleep,
      );
    },
  );

  test('registerServer propagates failure without mutating state', () async {
    final gateway = FakeMcpHubGateway()
      ..registerFailure = const McpHubFailure(
        'invalid',
        kind: McpHubFailureKind.validation,
      );
    final container = _container(gateway);
    final initial = await container.read(mcpHubControllerProvider.future);
    await expectLater(
      container
          .read(mcpHubControllerProvider.notifier)
          .registerServer(
            RegisterServerRequest(name: 'Bad', transport: 'streamable_http'),
          ),
      throwsA(isA<McpHubFailure>()),
    );
    expect(
      container.read(mcpHubControllerProvider).value?.servers,
      same(initial.servers),
    );
  });

  test(
    'toggleSubscriptions updates the server and propagates failures',
    () async {
      final gateway = FakeMcpHubGateway();
      final container = _container(gateway);
      await container.read(mcpHubControllerProvider.future);
      final controller = container.read(mcpHubControllerProvider.notifier);

      final updated = await controller.toggleSubscriptions(
        remoteServerId,
        true,
      );
      expect(updated.subscriptionsEnabled, isTrue);
      expect(gateway.subscriptionUpdates, [(remoteServerId, true)]);
      var hub = container.read(mcpHubControllerProvider).value!;
      expect(
        hub.servers
            .firstWhere((server) => server.id == remoteServerId)
            .subscriptionsEnabled,
        isTrue,
      );

      gateway.subscriptionsFailure = const McpHubFailure(
        'unavailable',
        kind: McpHubFailureKind.unavailable,
        statusCode: 503,
      );
      await expectLater(
        controller.toggleSubscriptions(remoteServerId, false),
        throwsA(isA<McpHubFailure>()),
      );
      hub = container.read(mcpHubControllerProvider).value!;
      expect(
        hub.servers
            .firstWhere((server) => server.id == remoteServerId)
            .subscriptionsEnabled,
        isTrue,
      );
    },
  );

  test('discoverTools refreshes cached tools and reachability', () async {
    final gateway = FakeMcpHubGateway(
      discoveredToolsByServer: {
        remoteServerId: [
          McpToolDto(
            name: 'get_rating',
            description: 'Read rating',
            inputSchema: const {'type': 'object'},
            readOnlyHint: true,
          ),
        ],
      },
    );
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    final tools = await controller.discoverTools(remoteServerId);
    expect(tools.map((tool) => tool.name), ['get_rating']);
    expect(gateway.discoveredServers, [remoteServerId]);
    final hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.toolsByServer[remoteServerId], hasLength(1));
    expect(hub.reachable[remoteServerId], isTrue);
  });

  test(
    'discoverTools marks unreachable failures but not validation ones',
    () async {
      final gateway = FakeMcpHubGateway()
        ..discoverFailure = const McpHubFailure(
          'offline',
          kind: McpHubFailureKind.offline,
        );
      final container = _container(gateway);
      await container.read(mcpHubControllerProvider.future);
      final controller = container.read(mcpHubControllerProvider.notifier);

      await expectLater(
        controller.discoverTools(remoteServerId),
        throwsA(isA<McpHubFailure>()),
      );
      var hub = container.read(mcpHubControllerProvider).value!;
      expect(hub.reachable[remoteServerId], isFalse);

      await controller
          .discoverTools(macServerId)
          .catchError((_) => <McpToolDto>[]);
      gateway.discoverFailure = const McpHubFailure(
        'bad',
        kind: McpHubFailureKind.validation,
      );
      await controller
          .discoverTools(remoteServerId)
          .then<void>(
            (_) {},
            onError: (Object _) {},
          );
      hub = container.read(mcpHubControllerProvider).value!;
      expect(hub.reachable[remoteServerId], isFalse);
    },
  );

  test('deleteServer removes server, tools, bindings and progress', () async {
    final gateway = FakeMcpHubGateway();
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    await controller.deleteServer(remoteServerId);
    expect(gateway.deletedServers, [remoteServerId]);
    final hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.servers.map((server) => server.id), [macServerId]);
    expect(hub.toolsByServer.containsKey(remoteServerId), isFalse);
    expect(hub.bindings, isEmpty);
    expect(hub.progressByBinding, isEmpty);
    expect(hub.reachable.containsKey(remoteServerId), isFalse);
    expect(hub.progressErrors, isEmpty);
  });

  test('createBinding appends the binding and loads its progress', () async {
    final gateway = FakeMcpHubGateway();
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    final binding = await controller.createBinding(
      CreateBindingRequest(
        goalId: gatewayGoalId,
        serverId: macServerId,
        metricTool: 'read_screen_time',
        analysisTools: const ['open_focus_session'],
        pollIntervalMin: 60,
      ),
    );
    expect(gateway.createdBindings, hasLength(1));
    expect(gateway.progressRequests, contains(binding.id));
    final hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.bindings.map((item) => item.id), [chessBindingId, binding.id]);
    expect(hub.progressByBinding[binding.id]?.diagnostic, 'awaiting_poll');
    expect(hub.progressErrors.containsKey(binding.id), isFalse);
    expect(hub.reachable[macServerId], isTrue);
  });

  test('deleteBinding removes only its binding and progress', () async {
    final gateway = FakeMcpHubGateway();
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    await controller.deleteBinding(chessBindingId);
    expect(gateway.deletedBindings, [chessBindingId]);
    final hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.bindings, isEmpty);
    expect(hub.progressByBinding, isEmpty);
    expect(hub.progressErrors, isEmpty);
  });

  test('previewMetric normalizes tool results and extracts numbers', () async {
    final gateway = FakeMcpHubGateway()
      ..invokeResults['get_rating'] = {
        'content': [
          {
            'type': 'text',
            'text': '{"rating":1640,"opening":"Sicilian"}',
          },
        ],
      };
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    final numeric = await controller.previewMetric(
      serverId: remoteServerId,
      tool: 'get_rating',
      jsonPath: r'$.rating',
    );
    expect(numeric.validSyntax, isTrue);
    expect(numeric.numeric, 1640);
    expect(numeric.value, 1640);
    expect(numeric.numericFound, isTrue);
    expect(gateway.invokedTools, [(remoteServerId, 'get_rating')]);

    final text = await controller.previewMetric(
      serverId: remoteServerId,
      tool: 'get_rating',
      jsonPath: r'$.opening',
    );
    expect(text.value, 'Sicilian');
    expect(text.numericFound, isFalse);

    final malformed = await controller.previewMetric(
      serverId: remoteServerId,
      tool: 'get_rating',
      jsonPath: r'$.',
    );
    expect(malformed.validSyntax, isFalse);
    expect(malformed.found, isFalse);
  });

  test(
    'previewMetric marks the server unreachable on transport failure',
    () async {
      final gateway = FakeMcpHubGateway()
        ..invokeFailure = const McpHubFailure(
          'offline',
          kind: McpHubFailureKind.offline,
        );
      final container = _container(gateway);
      await container.read(mcpHubControllerProvider.future);
      final controller = container.read(mcpHubControllerProvider.notifier);
      await expectLater(
        controller.previewMetric(
          serverId: remoteServerId,
          tool: 'get_rating',
          jsonPath: r'$.rating',
        ),
        throwsA(isA<McpHubFailure>()),
      );
      final hub = container.read(mcpHubControllerProvider).value!;
      expect(hub.reachable[remoteServerId], isFalse);
    },
  );

  test('refreshProgress toggles loading, updates and errors', () async {
    final gateway = _GatedProgressGateway();
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    gateway.progressGate = Completer<void>();
    final pending = controller.refreshProgress(chessBindingId);
    var hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.progressLoading, contains(chessBindingId));

    gateway.progressByBinding[chessBindingId] = sampleChessProgress(
      metricCurrent: '1700',
    );
    gateway.progressGate!.complete();
    await pending;
    hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.progressLoading, isNot(contains(chessBindingId)));
    expect(hub.progressByBinding[chessBindingId]?.metricCurrent, '1700');
    expect(hub.progressErrors, isEmpty);

    gateway
      ..progressGate = null
      ..progressFailure = const McpHubFailure('progress down');
    await controller.refreshProgress(chessBindingId);
    hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.progressLoading, isNot(contains(chessBindingId)));
    expect(hub.progressErrors[chessBindingId], isTrue);
    expect(hub.progressByBinding[chessBindingId]?.metricCurrent, '1700');
  });

  test('createBinding tolerates progress refresh failure', () async {
    final gateway = FakeMcpHubGateway()
      ..progressFailure = const McpHubFailure('progress down');
    final container = _container(gateway);
    await container.read(mcpHubControllerProvider.future);
    final controller = container.read(mcpHubControllerProvider.notifier);

    final binding = await controller.createBinding(
      CreateBindingRequest(
        goalId: gatewayGoalId,
        serverId: remoteServerId,
        metricTool: 'get_rating',
      ),
    );
    final hub = container.read(mcpHubControllerProvider).value!;
    expect(hub.bindings.map((item) => item.id), contains(binding.id));
    expect(hub.progressErrors[binding.id], isTrue);
  });

  test('runDeepAnalysis sends a grounded prompt to the coach', () async {
    final coach = FakeFutureSelfGateway(
      snapshot: const FutureSelfSnapshot(
        antiVision: '',
        visionStatements: [],
        goals: [],
      ),
      reply: const CoachMessageView(
        id: 'coach-1',
        role: CoachRole.coach,
        text: 'Focus on opening accuracy drills this week.',
      ),
    );
    final container = _container(FakeMcpHubGateway(), coach: coach);
    await container.read(mcpHubControllerProvider.future);
    final result = await container
        .read(mcpHubControllerProvider.notifier)
        .runDeepAnalysis(sampleChessProgress());
    expect(result, 'Focus on opening accuracy drills this week.');
    expect(coach.sendCalls, 1);
    final prompt = coach.sentMessages.single;
    expect(prompt, contains('Reach 1800 Elo'));
    expect(prompt, contains('get_rating'));
    expect(prompt, contains('Chess coach'));
    expect(prompt, contains('Current value: 1640'));
    expect(prompt, contains('Target: 1800'));
    expect(prompt, contains('Diagnostic: building'));
    expect(prompt, contains('7-day change: +35'));
    expect(prompt, contains('Last poll: 0 days ago'));
    expect(prompt, contains('bottleneck'));
  });

  test('runDeepAnalysis rejects empty replies', () async {
    final coach = FakeFutureSelfGateway(
      snapshot: const FutureSelfSnapshot(
        antiVision: '',
        visionStatements: [],
        goals: [],
      ),
      reply: const CoachMessageView(
        id: 'coach-1',
        role: CoachRole.coach,
        text: '   ',
      ),
    );
    final container = _container(FakeMcpHubGateway(), coach: coach);
    await container.read(mcpHubControllerProvider.future);
    await expectLater(
      container
          .read(mcpHubControllerProvider.notifier)
          .runDeepAnalysis(sampleChessProgress()),
      throwsA(isA<McpHubFailure>()),
    );
  });

  test(
    'mcpBoundProgressProvider projects live cards for Future Self',
    () async {
      final gateway = FakeMcpHubGateway();
      final container = _container(gateway);
      final subscription = container.listen(
        mcpBoundProgressProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      final cards = await container.read(mcpBoundProgressProvider.future);
      expect(cards.single.binding.id, chessBindingId);
      expect(cards.single.metricCurrent, '1640');

      final emptyContainer = _container(FakeMcpHubGateway.empty());
      final emptySubscription = emptyContainer.listen(
        mcpBoundProgressProvider,
        (_, _) {},
      );
      addTearDown(emptySubscription.close);
      expect(
        await emptyContainer.read(mcpBoundProgressProvider.future),
        isEmpty,
      );
    },
  );
}
