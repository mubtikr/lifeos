/// Shared fixtures and gateway fake for the TASK-504B MCP hub suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';

const remoteServerId = 'a0000000-0000-4000-8000-000000000001';
const macServerId = 'a0000000-0000-4000-8000-000000000002';
const chessGoalId = 'b0000000-0000-4000-8000-000000000001';
const gatewayGoalId = 'b0000000-0000-4000-8000-000000000002';
const chessHabitId = 'c0000000-0000-4000-8000-000000000001';
const deepWorkHabitId = 'c0000000-0000-4000-8000-000000000002';
const chessBindingId = 'd0000000-0000-4000-8000-000000000001';

McpServerDto sampleRemoteServer({bool subscriptionsEnabled = false}) =>
    McpServerDto(
      id: remoteServerId,
      name: 'Chess coach',
      transport: 'streamable_http',
      endpointOrCmd: 'https://mcp.chesscoach.app/mcp',
      subscriptionsEnabled: subscriptionsEnabled,
      trustedLocal: false,
    );

McpServerDto sampleMacServer({bool subscriptionsEnabled = true}) =>
    McpServerDto(
      id: macServerId,
      name: 'LifeOS Mac bridge',
      transport: 'mac_stdio',
      endpointOrCmd: '/Applications/LifeOS.app/Contents/MacOS/lifeos-mcp',
      subscriptionsEnabled: subscriptionsEnabled,
      trustedLocal: true,
    );

List<McpToolDto> sampleChessTools() => [
  McpToolDto(
    name: 'get_rating',
    description: 'Read the current Elo rating and streak.',
    inputSchema: const {'type': 'object'},
    readOnlyHint: true,
  ),
  McpToolDto(
    name: 'get_recent_games',
    description: 'Summarize the last ten games and opening accuracy.',
    inputSchema: const {'type': 'object'},
    readOnlyHint: true,
  ),
  McpToolDto(
    name: 'log_game',
    description: 'Write a finished game result to the coach ledger.',
    inputSchema: const {'type': 'object'},
    readOnlyHint: false,
  ),
];

List<McpToolDto> sampleMacTools() => [
  McpToolDto(
    name: 'read_screen_time',
    description: 'Read today’s deep-work minutes from the Mac.',
    inputSchema: const {'type': 'object'},
    readOnlyHint: true,
  ),
  McpToolDto(
    name: 'open_focus_session',
    description: 'Start a Focus session on the Mac.',
    inputSchema: const {'type': 'object'},
    readOnlyHint: false,
  ),
];

List<McpGoalOption> sampleGoals() => const [
  McpGoalOption(
    id: chessGoalId,
    title: 'Reach 1800 Elo',
    metricCurrent: '1640',
    metricTarget: '1800',
  ),
  McpGoalOption(
    id: gatewayGoalId,
    title: 'Ship the LifeOS System 2 gateway',
    metricCurrent: '72',
    metricTarget: '100',
  ),
];

List<McpHabitOption> sampleHabits() => const [
  McpHabitOption(id: chessHabitId, title: 'Daily chess puzzles'),
  McpHabitOption(id: deepWorkHabitId, title: 'Deep work before noon'),
];

McpGoalBindingDto sampleChessBinding() => McpGoalBindingDto(
  id: chessBindingId,
  goalId: chessGoalId,
  goalTitle: 'Reach 1800 Elo',
  serverId: remoteServerId,
  metricTool: 'get_rating',
  jsonpathExpr: r'$.rating',
  analysisTools: const ['get_recent_games'],
  pollIntervalMin: 360,
);

McpGoalProgressDto sampleChessProgress({
  String diagnostic = 'building',
  String? metricCurrent = '1640',
  String? metricTarget = '1800',
  String? delta7d = '+35',
  int? daysSinceLastPoll = 0,
  List<McpMetricSnapshotDto>? snapshots,
}) => McpGoalProgressDto(
  binding: sampleChessBinding(),
  serverName: 'Chess coach',
  serverTransport: 'streamable_http',
  metricCurrent: metricCurrent,
  metricTarget: metricTarget,
  delta7d: delta7d,
  daysSinceLastPoll: daysSinceLastPoll,
  diagnostic: diagnostic,
  snapshots:
      snapshots ??
      [
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 8, 9),
          value: '1540',
        ),
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 10, 9),
          value: '1575',
        ),
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 12, 9),
          value: '1590',
        ),
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 14, 9),
          value: '1610',
        ),
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 16, 9),
          value: '1605',
        ),
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 17, 9),
          value: '1625',
        ),
        McpMetricSnapshotDto(
          recordedAt: DateTime.utc(2026, 12, 18, 9),
          value: '1640',
        ),
      ],
);

/// In-memory [McpHubGateway] with call recording and failure injection.
class FakeMcpHubGateway implements McpHubGateway {
  FakeMcpHubGateway({
    List<McpServerDto>? servers,
    Map<String, List<McpToolDto>>? toolsByServer,
    Map<String, List<McpToolDto>>? discoveredToolsByServer,
    List<McpGoalBindingDto>? bindings,
    Map<String, McpGoalProgressDto>? progressByBinding,
    List<McpGoalOption>? goals,
    List<McpHabitOption>? habits,
    Map<String, Object?>? invokeResults,
    this.fetchServersFailure,
    this.registerFailure,
    this.subscriptionsFailure,
    this.deleteServerFailure,
    this.discoverFailure,
    this.toolsFailure,
    this.bindingsFailure,
    this.createBindingFailure,
    this.deleteBindingFailure,
    this.progressFailure,
    this.invokeFailure,
    this.goalsFailure,
    this.habitsFailure,
  }) : servers = servers ?? [sampleRemoteServer(), sampleMacServer()],
       toolsByServer =
           toolsByServer ??
           {
             remoteServerId: sampleChessTools(),
             macServerId: sampleMacTools(),
           },
       discoveredToolsByServer = discoveredToolsByServer ?? {},
       bindings = bindings ?? [sampleChessBinding()],
       progressByBinding =
           progressByBinding ?? {chessBindingId: sampleChessProgress()},
       goals = goals ?? sampleGoals(),
       habits = habits ?? sampleHabits(),
       invokeResults = invokeResults ?? {};

  /// Hub with no servers, bindings, goals or habits.
  factory FakeMcpHubGateway.empty() => FakeMcpHubGateway(
    servers: [],
    toolsByServer: {},
    bindings: [],
    progressByBinding: {},
    goals: [],
    habits: [],
  );

  List<McpServerDto> servers;
  Map<String, List<McpToolDto>> toolsByServer;
  Map<String, List<McpToolDto>> discoveredToolsByServer;
  List<McpGoalBindingDto> bindings;
  Map<String, McpGoalProgressDto> progressByBinding;
  List<McpGoalOption> goals;
  List<McpHabitOption> habits;
  Map<String, Object?> invokeResults;

  McpHubFailure? fetchServersFailure;
  McpHubFailure? registerFailure;
  McpHubFailure? subscriptionsFailure;
  McpHubFailure? deleteServerFailure;
  McpHubFailure? discoverFailure;
  McpHubFailure? toolsFailure;
  McpHubFailure? bindingsFailure;
  McpHubFailure? createBindingFailure;
  McpHubFailure? deleteBindingFailure;
  McpHubFailure? progressFailure;
  McpHubFailure? invokeFailure;
  McpHubFailure? goalsFailure;
  McpHubFailure? habitsFailure;

  final List<RegisterServerRequest> registeredRequests = [];
  final List<(String, bool)> subscriptionUpdates = [];
  final List<String> deletedServers = [];
  final List<String> discoveredServers = [];
  final List<CreateBindingRequest> createdBindings = [];
  final List<String> deletedBindings = [];
  final List<(String, String)> invokedTools = [];
  final List<String> progressRequests = [];
  int fetchServersCalls = 0;
  int _idCounter = 0;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '$prefix${_idCounter.toString().padLeft(12, '0')}';
  }

  @override
  Future<List<McpServerDto>> fetchServers() async {
    fetchServersCalls += 1;
    final failure = fetchServersFailure;
    if (failure != null) throw failure;
    return List.of(servers);
  }

  @override
  Future<McpServerDto> registerServer(RegisterServerRequest request) async {
    final failure = registerFailure;
    if (failure != null) throw failure;
    registeredRequests.add(request);
    final server = McpServerDto(
      id: _nextId('a1000000-0000-4000-8000-'),
      name: request.name,
      transport: request.transport,
      endpointOrCmd: request.endpointOrCmd,
      subscriptionsEnabled: request.subscriptionsEnabled ?? false,
      trustedLocal: request.trustedLocal ?? false,
    );
    servers = [...servers, server];
    toolsByServer = {...toolsByServer, server.id: <McpToolDto>[]};
    return server;
  }

  @override
  Future<McpServerDto> updateSubscriptions(
    String serverId,
    bool enabled,
  ) async {
    final failure = subscriptionsFailure;
    if (failure != null) throw failure;
    subscriptionUpdates.add((serverId, enabled));
    final existing = servers.firstWhere((server) => server.id == serverId);
    final updated = McpServerDto(
      id: existing.id,
      name: existing.name,
      transport: existing.transport,
      endpointOrCmd: existing.endpointOrCmd,
      subscriptionsEnabled: enabled,
      trustedLocal: existing.trustedLocal,
    );
    servers = [
      for (final server in servers)
        if (server.id == serverId) updated else server,
    ];
    return updated;
  }

  @override
  Future<void> deleteServer(String serverId) async {
    final failure = deleteServerFailure;
    if (failure != null) throw failure;
    deletedServers.add(serverId);
    servers = [
      for (final server in servers)
        if (server.id != serverId) server,
    ];
    toolsByServer = {...toolsByServer}..remove(serverId);
    final removed = {
      for (final binding in bindings)
        if (binding.serverId == serverId) binding.id,
    };
    bindings = [
      for (final binding in bindings)
        if (binding.serverId != serverId) binding,
    ];
    progressByBinding = {...progressByBinding}
      ..removeWhere((id, _) => removed.contains(id));
  }

  @override
  Future<int> discoverTools(String serverId) async {
    final failure = discoverFailure;
    if (failure != null) throw failure;
    discoveredServers.add(serverId);
    final replacement = discoveredToolsByServer[serverId];
    if (replacement != null) {
      toolsByServer = {...toolsByServer, serverId: replacement};
    }
    return toolsByServer[serverId]?.length ?? 0;
  }

  @override
  Future<List<McpToolDto>> fetchCachedTools(String serverId) async {
    final failure = toolsFailure;
    if (failure != null) throw failure;
    return List.of(toolsByServer[serverId] ?? const <McpToolDto>[]);
  }

  @override
  Future<List<McpGoalBindingDto>> fetchBindings() async {
    final failure = bindingsFailure;
    if (failure != null) throw failure;
    return List.of(bindings);
  }

  @override
  Future<McpGoalBindingDto> createBinding(CreateBindingRequest request) async {
    final failure = createBindingFailure;
    if (failure != null) throw failure;
    createdBindings.add(request);
    final goalTitle = goals
        .where((goal) => goal.id == request.goalId)
        .map((goal) => goal.title)
        .firstOrNull;
    final binding = McpGoalBindingDto(
      id: _nextId('d1000000-0000-4000-8000-'),
      goalId: request.goalId,
      goalTitle: goalTitle ?? 'Bound goal',
      serverId: request.serverId,
      metricTool: request.metricTool,
      jsonpathExpr: request.jsonpathExpr,
      analysisTools: List.of(request.analysisTools),
      habitId: request.habitId,
      pollIntervalMin: request.pollIntervalMin,
    );
    bindings = [...bindings, binding];
    final server = servers
        .where((item) => item.id == request.serverId)
        .firstOrNull;
    final goal = goals.where((item) => item.id == request.goalId).firstOrNull;
    progressByBinding = {
      ...progressByBinding,
      binding.id: McpGoalProgressDto(
        binding: binding,
        serverName: server?.name ?? 'MCP server',
        serverTransport: server?.transport ?? 'streamable_http',
        metricCurrent: goal?.metricCurrent,
        metricTarget: goal?.metricTarget,
        diagnostic: goal?.metricCurrent == null ? 'no_data' : 'awaiting_poll',
      ),
    };
    return binding;
  }

  @override
  Future<void> deleteBinding(String bindingId) async {
    final failure = deleteBindingFailure;
    if (failure != null) throw failure;
    deletedBindings.add(bindingId);
    bindings = [
      for (final binding in bindings)
        if (binding.id != bindingId) binding,
    ];
    progressByBinding = {...progressByBinding}..remove(bindingId);
  }

  @override
  Future<McpGoalProgressDto> fetchGoalProgress(String bindingId) async {
    final failure = progressFailure;
    if (failure != null) throw failure;
    progressRequests.add(bindingId);
    final progress = progressByBinding[bindingId];
    if (progress == null) {
      throw const McpHubFailure(
        'binding progress not found',
        kind: McpHubFailureKind.notFound,
        statusCode: 404,
      );
    }
    return progress;
  }

  @override
  Future<Object?> invokeReadTool(String serverId, String tool) async {
    final failure = invokeFailure;
    if (failure != null) throw failure;
    invokedTools.add((serverId, tool));
    if (invokeResults.containsKey(tool)) return invokeResults[tool];
    return 1640;
  }

  @override
  Future<List<McpGoalOption>> fetchGoals() async {
    final failure = goalsFailure;
    if (failure != null) throw failure;
    return List.of(goals);
  }

  @override
  Future<List<McpHabitOption>> fetchHabits() async {
    final failure = habitsFailure;
    if (failure != null) throw failure;
    return List.of(habits);
  }
}
