/// MCP hub API gateway over the authenticated Dio transport (TASK-504B).
///
/// Wraps the generated `api_client` DTOs for servers, tools, goal bindings,
/// live progress, subscriptions and identity/habit wizard options.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';

/// Broad failure class used to pick calm localized copy.
enum McpHubFailureKind {
  /// Device could not reach the API.
  offline,

  /// The MCP server itself was unreachable or errored.
  server,

  /// MCP hub feature unavailable on the server.
  unavailable,

  /// The request was rejected as invalid.
  validation,

  /// The server, binding or approval does not exist.
  notFound,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// Calm-message failure raised for every MCP transport/contract problem.
class McpHubFailure implements Exception {
  /// Creates an MCP hub failure.
  const McpHubFailure(
    this.detail, {
    this.kind = McpHubFailureKind.server,
    this.statusCode,
    this.code,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline, server, unavailable, validation or unexpected classification.
  final McpHubFailureKind kind;

  /// HTTP status code from a rejected response, when available.
  final int? statusCode;

  /// Machine-readable problem `code`, when available.
  final String? code;

  @override
  String toString() => 'McpHubFailure($detail, code: $code)';
}

/// The MCP hub endpoints the feature consumes.
abstract interface class McpHubGateway {
  /// `GET /api/v1/mcp/servers`.
  Future<List<McpServerDto>> fetchServers();

  /// `POST /api/v1/mcp/servers`.
  Future<McpServerDto> registerServer(RegisterServerRequest request);

  /// `PATCH /api/v1/mcp/servers/{id}` (opt-in subscriptions/listen).
  Future<McpServerDto> updateSubscriptions(String serverId, bool enabled);

  /// `DELETE /api/v1/mcp/servers/{id}`.
  Future<void> deleteServer(String serverId);

  /// `POST /api/v1/mcp/servers/{id}/discover` → indexed tool count.
  Future<int> discoverTools(String serverId);

  /// `GET /api/v1/mcp/servers/{id}/tools`.
  Future<List<McpToolDto>> fetchCachedTools(String serverId);

  /// `GET /api/v1/mcp/goal-bindings`.
  Future<List<McpGoalBindingDto>> fetchBindings();

  /// `POST /api/v1/mcp/goal-bindings`.
  Future<McpGoalBindingDto> createBinding(CreateBindingRequest request);

  /// `DELETE /api/v1/mcp/goal-bindings/{id}`.
  Future<void> deleteBinding(String bindingId);

  /// `GET /api/v1/mcp/goal-bindings/{id}/progress`.
  Future<McpGoalProgressDto> fetchGoalProgress(String bindingId);

  /// `POST /api/v1/mcp/servers/{id}/invoke` for a read-only metric tool.
  Future<Object?> invokeReadTool(String serverId, String tool);

  /// `GET /api/v1/identity/goals` parsed as wizard options.
  Future<List<McpGoalOption>> fetchGoals();

  /// `GET /api/v1/habits` parsed as wizard options.
  Future<List<McpHabitOption>> fetchHabits();
}

/// Real gateway over the JWT-bearing Dio transport.
class DioMcpHubGateway implements McpHubGateway {
  /// Creates the gateway.
  const DioMcpHubGateway(this._dio);

  final Dio _dio;

  @override
  Future<List<McpServerDto>> fetchServers() => _runList(
    () => _dio.get<Object>('/api/v1/mcp/servers'),
    McpServerDto.fromJson,
  );

  @override
  Future<McpServerDto> registerServer(RegisterServerRequest request) => _run(
    () => _dio.post<Object>('/api/v1/mcp/servers', data: request.toJson()),
    McpServerDto.fromJson,
  );

  @override
  Future<McpServerDto> updateSubscriptions(
    String serverId,
    bool enabled,
  ) => _run(
    () => _dio.patch<Object>(
      '/api/v1/mcp/servers/$serverId',
      data: UpdateServerRequest(subscriptionsEnabled: enabled).toJson(),
    ),
    McpServerDto.fromJson,
  );

  @override
  Future<void> deleteServer(String serverId) async {
    await _runVoid(() => _dio.delete<Object>('/api/v1/mcp/servers/$serverId'));
  }

  @override
  Future<int> discoverTools(String serverId) async {
    final response = await _run(
      () => _dio.post<Object>('/api/v1/mcp/servers/$serverId/discover'),
      (data) => data == null
          ? DiscoverResponse(indexedTools: 0)
          : DiscoverResponse.fromJson(data),
    );
    return response.indexedTools;
  }

  @override
  Future<List<McpToolDto>> fetchCachedTools(String serverId) => _runList(
    () => _dio.get<Object>('/api/v1/mcp/servers/$serverId/tools'),
    McpToolDto.fromJson,
  );

  @override
  Future<List<McpGoalBindingDto>> fetchBindings() => _runList(
    () => _dio.get<Object>('/api/v1/mcp/goal-bindings'),
    McpGoalBindingDto.fromJson,
  );

  @override
  Future<McpGoalBindingDto> createBinding(CreateBindingRequest request) => _run(
    () => _dio.post<Object>(
      '/api/v1/mcp/goal-bindings',
      data: request.toJson(),
    ),
    McpGoalBindingDto.fromJson,
  );

  @override
  Future<void> deleteBinding(String bindingId) async {
    await _runVoid(
      () => _dio.delete<Object>('/api/v1/mcp/goal-bindings/$bindingId'),
    );
  }

  @override
  Future<McpGoalProgressDto> fetchGoalProgress(String bindingId) => _run(
    () => _dio.get<Object>('/api/v1/mcp/goal-bindings/$bindingId/progress'),
    McpGoalProgressDto.fromJson,
  );

  @override
  Future<Object?> invokeReadTool(String serverId, String tool) async {
    final response = await _run(
      () => _dio.post<Object>(
        '/api/v1/mcp/servers/$serverId/invoke',
        data: InvokeToolRequest(
          tool: tool,
          arguments: const <String, Object?>{},
        ).toJson(),
      ),
      InvokeToolResponse.fromJson,
    );
    if (response.status != 'executed') {
      throw const McpHubFailure(
        'read-only preview unexpectedly requested approval',
        kind: McpHubFailureKind.validation,
        code: 'approval_required',
      );
    }
    return response.result;
  }

  @override
  Future<List<McpGoalOption>> fetchGoals() async {
    try {
      final response = await _dio.get<Object>('/api/v1/identity/goals');
      return parseGoalOptions(response.data);
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw McpHubFailure('$error', kind: McpHubFailureKind.unexpected);
    }
  }

  @override
  Future<List<McpHabitOption>> fetchHabits() async {
    try {
      final response = await _dio.get<Object>('/api/v1/habits');
      return parseHabitOptions(response.data);
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw McpHubFailure('$error', kind: McpHubFailureKind.unexpected);
    }
  }

  Future<T> _run<T>(
    Future<Response<Object>> Function() call,
    T? Function(Object? data) parse,
  ) async {
    try {
      final response = await call();
      final parsed = parse(response.data);
      if (parsed == null) {
        throw const McpHubFailure(
          'MCP endpoint returned an unusable body',
          kind: McpHubFailureKind.unexpected,
        );
      }
      return parsed;
    } on McpHubFailure {
      rethrow;
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw McpHubFailure('$error', kind: McpHubFailureKind.unexpected);
    }
  }

  Future<List<T>> _runList<T>(
    Future<Response<Object>> Function() call,
    T? Function(Object? data) parse,
  ) async {
    try {
      final response = await call();
      final data = response.data;
      final rawItems = switch (data) {
        List() => data,
        Map() => _wrappedList(data.cast<Object?, Object?>()),
        _ => const <Object?>[],
      };
      return [
        for (final item in rawItems)
          if (parse(item) case final parsed?) parsed,
      ];
    } on McpHubFailure {
      rethrow;
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw McpHubFailure('$error', kind: McpHubFailureKind.unexpected);
    }
  }

  List<Object?> _wrappedList(Map<Object?, Object?> map) {
    for (final key in const ['servers', 'tools', 'bindings', 'data', 'items']) {
      final candidate = map[key];
      if (candidate is List) return candidate;
    }
    return const [];
  }

  Future<void> _runVoid(Future<Response<Object>> Function() call) async {
    try {
      await call();
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw McpHubFailure('$error', kind: McpHubFailureKind.unexpected);
    }
  }

  McpHubFailure _failureFromDio(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    final data = response?.data;
    String? code;
    String? detail;
    if (data is Map) {
      final map = data.cast<Object?, Object?>();
      final rawCode = map['code'];
      final rawDetail = map['detail'];
      code = rawCode is String ? rawCode : null;
      detail = rawDetail is String ? rawDetail : null;
    }
    final kind = switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout => McpHubFailureKind.offline,
      _ when status == 404 => McpHubFailureKind.notFound,
      _ when status == 400 || status == 409 || status == 422 =>
        McpHubFailureKind.validation,
      _ when status == 503 || code == 'mcp_unavailable' =>
        McpHubFailureKind.unavailable,
      _ when status == 502 => McpHubFailureKind.server,
      _ => McpHubFailureKind.server,
    };
    return McpHubFailure(
      detail ?? error.message ?? error.toString(),
      kind: kind,
      statusCode: status,
      code: code,
    );
  }
}

/// The MCP hub gateway bound to the authenticated Dio transport.
final mcpHubGatewayProvider = Provider<McpHubGateway>(
  (ref) => DioMcpHubGateway(ref.watch(dioProvider)),
);
