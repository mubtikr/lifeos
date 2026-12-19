/// Authenticated Settings API gateway (T-W7-01).
///
/// Hand-written over the JWT-bearing `Dio` with tolerant JSON parsing so the
/// screen works against both the legacy endpoints and the T-API-01 envelopes
/// (structured RFC 7807 `code` + `detail`, `is_current`/`current_device_id`,
/// `/connectors` aggregate or per-connector status, export summary).
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';

/// Injectable seam for the Settings surface (tests substitute a fake).
abstract interface class SettingsGateway {
  /// `GET /api/v1/auth/me` — signed-in account email, or null when absent.
  Future<String?> fetchAccountEmail();

  /// `GET /api/v1/devices` — devices with current marker + last seen.
  Future<List<ManagedDevice>> listDevices();

  /// `POST /api/v1/devices/{id}/revoke`.
  Future<void> revokeDevice(String deviceId);

  /// `PATCH /api/v1/devices/{id}` `{device_name}` — returns the renamed device.
  Future<ManagedDevice> renameDevice(String deviceId, String name);

  /// `GET /api/v1/settings/focus` — `null` when the server lacks the route.
  Future<bool?> fetchGraceMode();

  /// `PUT /api/v1/settings/focus` `{grace_mode}` — `false` when absent.
  Future<bool> setGraceMode(bool enabled);

  /// `GET /api/v1/laser/settings/prayer-auto-pause`.
  Future<bool> fetchPrayerAutoPause();

  /// `PUT /api/v1/laser/settings/prayer-auto-pause` `{enabled}`.
  Future<bool> setPrayerAutoPause(bool enabled);

  /// `PUT /api/v1/laser/settings/prayer-auto-pause/location`.
  Future<void> setPrayerLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  });

  /// Connector statuses (Google Calendar + ClickUp).
  Future<List<ConnectorStatus>> fetchConnectors();

  /// Authorize URL for a connector, or `null` when unsupported.
  Future<String?> connectorAuthorizeUrl(String connectorId);

  /// `POST /api/v1/connectors/clickup/discover` — validates a personal API
  /// token and returns selectable teams/lists without persisting it.
  Future<ClickUpDiscovery> discoverClickUp(String apiToken);

  /// `POST /api/v1/connectors/clickup/workspaces` — registers a ClickUp
  /// workspace with encrypted credentials and a webhook subscription.
  /// Returns the new workspace registration id.
  Future<String> registerClickUpWorkspace({
    required String apiToken,
    required String teamId,
    required List<String> listIds,
    required String workspaceTag,
    required String pillarKey,
    required String webhookBaseUrl,
    String? displayName,
    String? teamName,
  });

  /// `POST /api/v1/connectors/clickup/workspaces/{id}/sync` — runs one sync.
  Future<void> syncClickUpWorkspace(String connectorId);

  /// `DELETE /api/v1/connectors/clickup/workspaces/{id}` — removes one
  /// ClickUp workspace connection.
  Future<void> disconnectClickUpWorkspace(String connectorId);

  /// `DELETE /api/v1/connectors/google-calendar/connections/{id}` — removes
  /// one Google Calendar account connection.
  Future<void> disconnectGoogleConnection(String connectorId);

  /// Disconnects a legacy single-slot connector (tolerant of absent routes).
  Future<void> disconnectConnector(String connectorId);

  /// `GET /api/v1/account/export/summary`, or null when absent.
  Future<ExportSummary?> fetchExportSummary();

  /// `GET /api/v1/memory/stats` total fact count, or null when unavailable.
  Future<int?> fetchMemoryCount();

  /// `GET /api/v1/account/export` — full JSON export for the share flow.
  Future<Object?> exportAllData();
}

/// Production gateway over the authenticated [Dio].
class DioSettingsGateway implements SettingsGateway {
  /// Creates the gateway.
  const DioSettingsGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';
  static const _googleId = 'google-calendar';
  static const _clickUpId = 'clickup';

  @override
  Future<String?> fetchAccountEmail() => _guard(() async {
    final response = await _dio.get<Object>('$_base/auth/me');
    final data = response.data;
    if (data is Map) {
      final email = data['email'] ?? data['account_email'];
      if (email is String && email.isNotEmpty) return email;
    }
    return null;
  });

  @override
  Future<List<ManagedDevice>> listDevices() => _guard(() async {
    final response = await _dio.get<Object>('$_base/devices');
    final data = response.data;
    String? currentId;
    final List<Object?> rows;
    if (data is Map) {
      currentId = data['current_device_id'] as String?;
      final devices = data['devices'];
      rows = devices is List ? devices : const [];
      if (currentId == null) {
        // Mark a row flagged `is_current` as the current device.
        for (final row in rows) {
          if (row is Map && row['is_current'] == true) {
            currentId = (row['device_id'] ?? row['id'])?.toString();
          }
        }
      }
    } else if (data is List) {
      rows = data;
    } else {
      rows = const [];
    }
    return [
      for (final row in rows)
        if (row is Map)
          ManagedDevice.fromJson(
            Map<String, Object?>.from(row),
            currentDeviceId: currentId,
          ),
    ];
  });

  @override
  Future<void> revokeDevice(String deviceId) => _guard(() async {
    await _dio.post<void>('$_base/devices/$deviceId/revoke');
  });

  @override
  Future<ManagedDevice> renameDevice(String deviceId, String name) =>
      _guard(() async {
        final response = await _dio.patch<Object>(
          '$_base/devices/$deviceId',
          data: <String, Object?>{'device_name': name},
        );
        final data = response.data;
        if (data is Map) {
          final inner = data['device'];
          final map = inner is Map
              ? Map<String, Object?>.from(inner)
              : Map<String, Object?>.from(data);
          if (map.containsKey('device_id') || map.containsKey('id')) {
            return ManagedDevice.fromJson(map);
          }
        }
        return ManagedDevice(
          deviceId: deviceId,
          platform: '',
          deviceName: name,
        );
      });

  @override
  Future<bool?> fetchGraceMode() => _guard(() async {
    try {
      final response = await _dio.get<Object>('$_base/settings/focus');
      final data = response.data;
      if (data is! Map) return null;
      final value = data['grace_mode'] ?? data['grace'] ?? data['enabled'];
      if (value is bool) return value;
      return null;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) return null;
      rethrow;
    }
  });

  @override
  Future<bool> setGraceMode(bool enabled) => _guard(() async {
    try {
      await _dio.put<Object>(
        '$_base/settings/focus',
        data: <String, Object?>{'grace_mode': enabled},
      );
      return true;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) return false;
      rethrow;
    }
  });

  @override
  Future<bool> fetchPrayerAutoPause() => _guard(() async {
    final response = await _dio.get<Object>(
      '$_base/laser/settings/prayer-auto-pause',
    );
    final data = response.data;
    if (data is! Map) return false;
    return data['enabled'] == true;
  });

  @override
  Future<bool> setPrayerAutoPause(bool enabled) => _guard(() async {
    final response = await _dio.put<Object>(
      '$_base/laser/settings/prayer-auto-pause',
      data: <String, Object?>{'enabled': enabled},
    );
    final data = response.data;
    if (data is Map && data['enabled'] is bool) {
      return data['enabled'] == true;
    }
    return enabled;
  });

  @override
  Future<void> setPrayerLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) => _guard(() async {
    await _dio.put<Object>(
      '$_base/laser/settings/prayer-auto-pause/location',
      data: <String, Object?>{
        'latitude': latitude,
        'longitude': longitude,
        'utc_offset_seconds': utcOffsetSeconds,
      },
    );
  });

  @override
  Future<List<ConnectorStatus>> fetchConnectors() => _guard(() async {
    // Preferred aggregate endpoint; falls back to per-connector status.
    try {
      final response = await _dio.get<Object>('$_base/connectors');
      final parsed = _parseConnectors(response.data);
      if (parsed != null && parsed.isNotEmpty) return parsed;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status != 404 && status != 405) rethrow;
    }
    final results = await Future.wait([
      _fetchSingleConnector(_googleId),
      _fetchSingleConnector(_clickUpId),
    ]);
    return results;
  });

  Future<ConnectorStatus> _fetchSingleConnector(String id) async {
    try {
      final response = await _dio.get<Object>(
        '$_base/connectors/$id/status',
      );
      return _parseSingleConnector(id, response.data);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) {
        return ConnectorStatus(id: id, connected: false, available: false);
      }
      rethrow;
    }
  }

  List<ConnectorStatus>? _parseConnectors(Object? data) {
    final rows = <ConnectorStatus>[];
    if (data is List) {
      for (final item in data) {
        if (item is Map) {
          final map = Map<String, Object?>.from(item);
          final id = (map['id'] ?? map['provider'] ?? map['name'] ?? '')
              .toString();
          final normalized = _normalizeConnectorId(id);
          if (normalized == null) continue;
          rows.add(_parseSingleConnector(normalized, map));
        }
      }
      return rows;
    }
    if (data is Map) {
      final inner = data['connectors'];
      if (inner is List) return _parseConnectors(inner);
      if (inner is Map) {
        final map = Map<String, Object?>.from(inner);
        for (final entry in map.entries) {
          final normalized = _normalizeConnectorId(entry.key);
          if (normalized == null) continue;
          rows.add(_parseSingleConnector(normalized, entry.value));
        }
        return rows;
      }
    }
    return null;
  }

  ConnectorStatus _parseSingleConnector(String id, Object? raw) {
    if (raw is! Map) {
      return ConnectorStatus(id: id, connected: false);
    }
    final map = Map<String, Object?>.from(raw);
    final rawStatus = map['status'] ?? map['state'];
    final connectedValue = map['connected'] ?? map['linked'];
    final connected =
        (connectedValue is bool && connectedValue) ||
        (rawStatus is String &&
            const {'connected', 'active', 'linked', 'ok'}.contains(
              rawStatus.toLowerCase(),
            ));
    final account =
        map['account_label'] ??
        map['account'] ??
        map['account_email'] ??
        map['email'] ??
        map['workspace'] ??
        map['workspace_tag'];
    final rawAvailable = map['available'];
    final available = rawAvailable is! bool || rawAvailable;
    final rawConnectorId = map['connector_id'] ?? map['connectorId'];
    final rawWorkspaceTag = map['workspace_tag'] ?? map['workspaceTag'];
    final rawPillar = map['pillar_key'] ?? map['pillarKey'];
    final rawTaskCount = map['task_count'] ?? map['taskCount'];
    final rawSyncState = map['sync_state'] ?? map['syncState'];
    return ConnectorStatus(
      id: id,
      connected: connected,
      accountLabel: account is String && account.isNotEmpty ? account : null,
      available: available,
      connectorId: rawConnectorId == null || rawConnectorId.toString().isEmpty
          ? null
          : rawConnectorId.toString(),
      workspaceTag: rawWorkspaceTag is String && rawWorkspaceTag.isNotEmpty
          ? rawWorkspaceTag
          : null,
      pillarKey: rawPillar is String && rawPillar.isNotEmpty ? rawPillar : null,
      taskCount: rawTaskCount is num ? rawTaskCount.toInt() : null,
      syncState: rawSyncState is String && rawSyncState.isNotEmpty
          ? rawSyncState
          : null,
    );
  }

  String? _normalizeConnectorId(String raw) {
    final value = raw.toLowerCase().replaceAll('_', '-');
    if (value.contains('google') || value.contains('calendar')) {
      return _googleId;
    }
    if (value.contains('clickup')) return _clickUpId;
    return null;
  }

  @override
  Future<String?> connectorAuthorizeUrl(String connectorId) => _guard(() async {
    final id = _normalizeConnectorId(connectorId) ?? connectorId;
    try {
      final response = await _dio.get<Object>(
        '$_base/connectors/$id/authorize-url',
      );
      final data = response.data;
      if (data is Map) {
        final url = data['url'] ?? data['authorize_url'] ?? data['auth_url'];
        if (url is String && url.isNotEmpty) return url;
      }
      if (data is String && data.isNotEmpty) return data;
      return null;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) return null;
      rethrow;
    }
  });

  @override
  Future<ClickUpDiscovery> discoverClickUp(String apiToken) => _guard(() async {
    final response = await _dio.post<Object>(
      '$_base/connectors/clickup/discover',
      data: <String, Object?>{'api_token': apiToken.trim()},
    );
    final parsed = ClickUpDiscovery.tryParse(response.data);
    if (parsed == null) throw const SettingsFailure('unexpected');
    return parsed;
  });

  @override
  Future<String> registerClickUpWorkspace({
    required String apiToken,
    required String teamId,
    required List<String> listIds,
    required String workspaceTag,
    required String pillarKey,
    required String webhookBaseUrl,
    String? displayName,
    String? teamName,
  }) => _guard(() async {
    final response = await _dio.post<Object>(
      '$_base/connectors/clickup/workspaces',
      data: <String, Object?>{
        'api_token': apiToken.trim(),
        'team_id': teamId,
        'list_ids': listIds,
        'workspace_tag': workspaceTag,
        'pillar_key': pillarKey,
        'webhook_base_url': webhookBaseUrl,
        if (displayName != null && displayName.trim().isNotEmpty)
          'display_name': displayName.trim(),
        if (teamName != null && teamName.trim().isNotEmpty)
          'team_name': teamName.trim(),
      },
    );
    final data = response.data;
    if (data is Map) {
      final id = data['connector_id'] ?? data['connectorId'] ?? data['id'];
      if (id != null && id.toString().isNotEmpty) return id.toString();
    }
    throw const SettingsFailure('unexpected');
  });

  @override
  Future<void> syncClickUpWorkspace(String connectorId) => _guard(() async {
    await _dio.post<Object>(
      '$_base/connectors/clickup/workspaces/$connectorId/sync',
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
  });

  @override
  Future<void> disconnectClickUpWorkspace(String connectorId) =>
      _guard(() async {
        try {
          await _dio.delete<Object>(
            '$_base/connectors/clickup/workspaces/$connectorId',
          );
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          if (status == 404 || status == 405) return;
          rethrow;
        }
      });

  @override
  Future<void> disconnectGoogleConnection(String connectorId) =>
      _guard(() async {
        try {
          await _dio.delete<Object>(
            '$_base/connectors/google-calendar/connections/$connectorId',
          );
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          if (status == 404 || status == 405) return;
          rethrow;
        }
      });

  @override
  Future<void> disconnectConnector(String connectorId) => _guard(() async {
    final id = _normalizeConnectorId(connectorId) ?? connectorId;
    try {
      await _dio.delete<Object>('$_base/connectors/$id');
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) return;
      rethrow;
    }
  });

  @override
  Future<ExportSummary?> fetchExportSummary() => _guard(() async {
    try {
      final response = await _dio.get<Object>(
        '$_base/account/export/summary',
      );
      final data = response.data;
      if (data is! Map) return null;
      return ExportSummary.fromJson(Map<String, Object?>.from(data));
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) return null;
      rethrow;
    }
  });

  @override
  Future<int?> fetchMemoryCount() => _guard(() async {
    try {
      final response = await _dio.get<Object>('$_base/memory/stats');
      final data = response.data;
      if (data is! Map) return null;
      final value = data['total_facts'] ?? data['total'];
      if (value is num) return value.toInt();
      return null;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 || status == 405) return null;
      rethrow;
    }
  });

  @override
  Future<Object?> exportAllData() => _guard(() async {
    final response = await _dio.get<Object>('$_base/account/export');
    return response.data;
  });

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on SettingsFailure {
      rethrow;
    } on DioException catch (error) {
      throw _mapDio(error);
    } on Object {
      throw const SettingsFailure('unexpected');
    }
  }

  static SettingsFailure _mapDio(DioException error) {
    final response = error.response;
    if (response == null) {
      return const SettingsFailure(
        'network',
        kind: SettingsFailureKind.offline,
      );
    }
    final status = response.statusCode;
    final data = response.data;
    String? code;
    String? detail;
    if (data is Map) {
      final rawCode = data['code'];
      if (rawCode is String) code = rawCode;
      final rawDetail = data['detail'];
      if (rawDetail is String && rawDetail.trim().isNotEmpty) {
        detail = rawDetail.trim();
      }
    }
    final kind = switch (status) {
      401 || 403 => SettingsFailureKind.unauthorized,
      final s? when s >= 500 => SettingsFailureKind.server,
      _ => SettingsFailureKind.unexpected,
    };
    return SettingsFailure(
      code ?? 'http_$status',
      kind: kind,
      statusCode: status,
      code: code,
      detail: detail,
    );
  }
}

/// Settings gateway over the authenticated Dio transport.
final settingsGatewayProvider = Provider<SettingsGateway>(
  (ref) => DioSettingsGateway(ref.watch(dioProvider)),
);
