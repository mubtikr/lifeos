/// MCP hub state, actions and Future Self progress projection (TASK-504B).
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';
import 'package:lifeos_app/features/mcp_hub/domain/jsonpath_preview.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';

/// Immutable MCP hub snapshot shown by Settings, the wizard and Future Self.
class McpHubState {
  /// Creates a hub state.
  const McpHubState({
    this.servers = const [],
    this.toolsByServer = const {},
    this.bindings = const [],
    this.goals = const [],
    this.habits = const [],
    this.reachable = const {},
    this.progressByBinding = const {},
    this.progressLoading = const {},
    this.progressErrors = const {},
  });

  /// Registered MCP servers.
  final List<McpServerDto> servers;

  /// Discovered/cached tools per server id.
  final Map<String, List<McpToolDto>> toolsByServer;

  /// Goal bindings across all servers.
  final List<McpGoalBindingDto> bindings;

  /// Goals selectable in the wizard.
  final List<McpGoalOption> goals;

  /// Active habits selectable for verification.
  final List<McpHabitOption> habits;

  /// Observed reachability overrides; Mac-local servers default asleep.
  final Map<String, bool> reachable;

  /// Live progress per binding id.
  final Map<String, McpGoalProgressDto> progressByBinding;

  /// Binding ids with an in-flight progress refresh.
  final Set<String> progressLoading;

  /// Binding ids whose last progress refresh failed.
  final Map<String, bool> progressErrors;

  /// Returns a copy with the provided overrides.
  McpHubState copyWith({
    List<McpServerDto>? servers,
    Map<String, List<McpToolDto>>? toolsByServer,
    List<McpGoalBindingDto>? bindings,
    List<McpGoalOption>? goals,
    List<McpHabitOption>? habits,
    Map<String, bool>? reachable,
    Map<String, McpGoalProgressDto>? progressByBinding,
    Set<String>? progressLoading,
    Map<String, bool>? progressErrors,
  }) => McpHubState(
    servers: servers ?? this.servers,
    toolsByServer: toolsByServer ?? this.toolsByServer,
    bindings: bindings ?? this.bindings,
    goals: goals ?? this.goals,
    habits: habits ?? this.habits,
    reachable: reachable ?? this.reachable,
    progressByBinding: progressByBinding ?? this.progressByBinding,
    progressLoading: progressLoading ?? this.progressLoading,
    progressErrors: progressErrors ?? this.progressErrors,
  );
}

/// Loads and mutates the MCP hub through [McpHubGateway].
class McpHubController extends AsyncNotifier<McpHubState> {
  @override
  Future<McpHubState> build() => _load();

  McpHubGateway get _gateway => ref.read(mcpHubGatewayProvider);

  Future<McpHubState> _load() async {
    final servers = await _gateway.fetchServers();
    final bindings = await _gateway.fetchBindings();
    final goals = await _gateway.fetchGoals();
    final habits = await _gateway.fetchHabits();
    final toolsByServer = <String, List<McpToolDto>>{};
    await Future.wait([
      for (final server in servers)
        () async {
          try {
            toolsByServer[server.id] = await _gateway.fetchCachedTools(
              server.id,
            );
          } on Object {
            toolsByServer[server.id] = const <McpToolDto>[];
          }
        }(),
    ]);
    final progressByBinding = <String, McpGoalProgressDto>{};
    final progressErrors = <String, bool>{};
    await Future.wait([
      for (final binding in bindings)
        () async {
          try {
            progressByBinding[binding.id] = await _gateway.fetchGoalProgress(
              binding.id,
            );
          } on Object {
            progressErrors[binding.id] = true;
          }
        }(),
    ]);
    return McpHubState(
      servers: servers,
      toolsByServer: toolsByServer,
      bindings: bindings,
      goals: goals,
      habits: habits,
      reachable: {
        for (final server in servers)
          if (!isMacStdio(server)) server.id: true,
      },
      progressByBinding: progressByBinding,
      progressErrors: progressErrors,
    );
  }

  /// Reloads the hub while keeping previous data visible on failure.
  Future<void> refresh() async {
    final previous = state.value;
    try {
      state = AsyncData(await _load());
    } on Object catch (error, stack) {
      if (previous != null) {
        state = AsyncData(previous);
      } else {
        state = AsyncError<McpHubState>(error, stack);
      }
    }
  }

  void _markReachable(String serverId, bool value) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(reachable: {...current.reachable, serverId: value}),
    );
  }

  /// Registers a remote or Mac-local MCP server.
  Future<McpServerDto> registerServer(RegisterServerRequest request) async {
    final server = await _gateway.registerServer(request);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          servers: [...current.servers, server],
          toolsByServer: {
            ...current.toolsByServer,
            server.id: const <McpToolDto>[],
          },
          reachable: {
            ...current.reachable,
            if (!isMacStdio(server)) server.id: true,
          },
        ),
      );
    }
    return server;
  }

  /// Toggles opt-in `subscriptions/listen` for one server.
  Future<McpServerDto> toggleSubscriptions(
    String serverId,
    bool enabled,
  ) async {
    final updated = await _gateway.updateSubscriptions(serverId, enabled);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          servers: [
            for (final server in current.servers)
              if (server.id == serverId) updated else server,
          ],
        ),
      );
    }
    return updated;
  }

  /// Refreshes discovered tools for one server.
  Future<List<McpToolDto>> discoverTools(String serverId) async {
    try {
      await _gateway.discoverTools(serverId);
      final tools = await _gateway.fetchCachedTools(serverId);
      final current = state.value;
      if (current != null) {
        state = AsyncData(
          current.copyWith(
            toolsByServer: {...current.toolsByServer, serverId: tools},
            reachable: {...current.reachable, serverId: true},
          ),
        );
      }
      return tools;
    } on McpHubFailure catch (failure) {
      if (_isReachabilityFailure(failure)) _markReachable(serverId, false);
      rethrow;
    }
  }

  /// Deletes a server and its local tool/binding/progress cache.
  Future<void> deleteServer(String serverId) async {
    await _gateway.deleteServer(serverId);
    final current = state.value;
    if (current == null) return;
    final staleBindings = {
      for (final binding in current.bindings)
        if (binding.serverId == serverId) binding.id,
    };
    state = AsyncData(
      current.copyWith(
        servers: [
          for (final server in current.servers)
            if (server.id != serverId) server,
        ],
        toolsByServer: {...current.toolsByServer}..remove(serverId),
        bindings: [
          for (final binding in current.bindings)
            if (binding.serverId != serverId) binding,
        ],
        reachable: {...current.reachable}..remove(serverId),
        progressByBinding: {...current.progressByBinding}
          ..removeWhere((id, _) => staleBindings.contains(id)),
        progressLoading: {...current.progressLoading}..removeAll(staleBindings),
        progressErrors: {...current.progressErrors}
          ..removeWhere((id, _) => staleBindings.contains(id)),
      ),
    );
  }

  /// Creates a goal binding and starts loading its progress.
  Future<McpGoalBindingDto> createBinding(CreateBindingRequest request) async {
    final binding = await _gateway.createBinding(request);
    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          bindings: [...current.bindings, binding],
          reachable: {...current.reachable, request.serverId: true},
        ),
      );
    }
    await refreshProgress(binding.id);
    return binding;
  }

  /// Deletes one goal binding and its cached progress.
  Future<void> deleteBinding(String bindingId) async {
    await _gateway.deleteBinding(bindingId);
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        bindings: [
          for (final binding in current.bindings)
            if (binding.id != bindingId) binding,
        ],
        progressByBinding: {...current.progressByBinding}..remove(bindingId),
        progressLoading: {...current.progressLoading}..remove(bindingId),
        progressErrors: {...current.progressErrors}..remove(bindingId),
      ),
    );
  }

  /// Previews a read-only tool result at [jsonPath].
  Future<McpMetricPreview> previewMetric({
    required String serverId,
    required String tool,
    required String jsonPath,
  }) async {
    try {
      final raw = await _gateway.invokeReadTool(serverId, tool);
      _markReachable(serverId, true);
      final normalized = normalizeMcpToolResult(raw);
      final extraction = extractJsonPath(normalized, jsonPath);
      return McpMetricPreview(
        validSyntax: extraction.validSyntax,
        value: extraction.value,
        numeric: numericPreviewValue(extraction.value),
      );
    } on McpHubFailure catch (failure) {
      if (_isReachabilityFailure(failure)) _markReachable(serverId, false);
      rethrow;
    }
  }

  /// Refreshes one binding's live progress card data.
  Future<void> refreshProgress(String bindingId) async {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        progressLoading: {...current.progressLoading, bindingId},
      ),
    );
    try {
      final progress = await _gateway.fetchGoalProgress(bindingId);
      final base = state.value ?? current;
      if (!base.bindings.any((binding) => binding.id == bindingId)) return;
      final errors = {...base.progressErrors}..remove(bindingId);
      final loading = {...base.progressLoading}..remove(bindingId);
      state = AsyncData(
        base.copyWith(
          progressByBinding: {
            ...base.progressByBinding,
            bindingId: progress,
          },
          progressLoading: loading,
          progressErrors: errors,
        ),
      );
    } on Object {
      final base = state.value ?? current;
      if (!base.bindings.any((binding) => binding.id == bindingId)) return;
      final loading = {...base.progressLoading}..remove(bindingId);
      state = AsyncData(
        base.copyWith(
          progressLoading: loading,
          progressErrors: {...base.progressErrors, bindingId: true},
        ),
      );
    }
  }

  /// Runs the System 2 deep analysis via the Future Self coach.
  Future<String> runDeepAnalysis(McpGoalProgressDto progress) async {
    final reply = await ref
        .read(futureSelfGatewayProvider)
        .sendCoachMessage(_analysisPrompt(progress));
    final text = reply.text.trim();
    if (text.isEmpty) {
      throw const McpHubFailure('deep analysis returned no text');
    }
    return text;
  }

  bool _isReachabilityFailure(McpHubFailure failure) => switch (failure.kind) {
    McpHubFailureKind.offline ||
    McpHubFailureKind.server ||
    McpHubFailureKind.unavailable => true,
    McpHubFailureKind.validation ||
    McpHubFailureKind.notFound ||
    McpHubFailureKind.unexpected => false,
  };

  String _analysisPrompt(McpGoalProgressDto progress) {
    final current = progress.metricCurrent ?? 'n/a';
    final target = progress.metricTarget ?? 'n/a';
    final delta = progress.delta7d ?? 'n/a';
    final days = progress.daysSinceLastPoll;
    final staleness = days == null ? 'unknown' : '$days days';
    return 'Analyze my MCP-bound goal "${progress.binding.goalTitle}". '
        'Metric tool: ${progress.binding.metricTool} '
        'on ${progress.serverName}. '
        'Current value: $current. Target: $target. Diagnostic: '
        '${progress.diagnostic}. 7-day change: $delta. Last poll: $staleness '
        'ago. Identify the bottleneck and suggest one concrete next step.';
  }
}

/// The MCP hub controller provider.
final AsyncNotifierProvider<McpHubController, McpHubState>
mcpHubControllerProvider = AsyncNotifierProvider<McpHubController, McpHubState>(
  McpHubController.new,
  retry: (retryCount, error) => null,
);

/// Live bound-goal cards projected into Future Self.
final FutureProvider<List<McpGoalProgressDto>> mcpBoundProgressProvider =
    FutureProvider.autoDispose<List<McpGoalProgressDto>>(
      (ref) async {
        final hub = await ref.watch(mcpHubControllerProvider.future);
        if (hub.bindings.isEmpty) return const <McpGoalProgressDto>[];
        final cards = <McpGoalProgressDto>[];
        for (final binding in hub.bindings) {
          final progress = hub.progressByBinding[binding.id];
          if (progress != null) cards.add(progress);
        }
        return cards;
      },
      retry: (retryCount, error) => null,
    );

/// Convenience listener for Fire-and-forget refresh callers.
void refreshMcpHub(WidgetRef ref) {
  unawaited(ref.read(mcpHubControllerProvider.notifier).refresh());
}
