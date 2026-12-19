/// Domain models for the rebuilt Settings surface (T-W7-01).
library;

/// A device owned by the signed-in account, as returned by `/api/v1/devices`.
class ManagedDevice {
  /// Creates a managed device.
  const ManagedDevice({
    required this.deviceId,
    required this.platform,
    this.deviceName,
    this.lastSeenAt,
    this.revokedAt,
    this.isCurrent = false,
  });

  /// Parses a device row tolerantly (legacy rows without `is_current`).
  factory ManagedDevice.fromJson(
    Map<String, Object?> json, {
    String? currentDeviceId,
  }) {
    final id = (json['device_id'] ?? json['id'] ?? '').toString();
    final rawName = json['device_name'] ?? json['name'];
    final name = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : null;
    final flag = json['is_current'] ?? json['current'];
    final isCurrent =
        (flag is bool && flag) ||
        (currentDeviceId != null &&
            currentDeviceId.isNotEmpty &&
            currentDeviceId == id);
    return ManagedDevice(
      deviceId: id,
      platform: (json['platform'] ?? '').toString(),
      deviceName: name,
      lastSeenAt: _stringOrNull(json['last_seen_at'] ?? json['lastSeenAt']),
      revokedAt: _stringOrNull(json['revoked_at'] ?? json['revokedAt']),
      isCurrent: isCurrent,
    );
  }

  /// Server id.
  final String deviceId;

  /// Display name captured at pairing/registration time.
  final String? deviceName;

  /// Wire platform: `ios`, `android`, `macos`, `windows`, ...
  final String platform;

  /// ISO-8601 last-seen time, when known.
  final String? lastSeenAt;

  /// ISO-8601 revocation time; absent while the device is live.
  final String? revokedAt;

  /// Whether this is the device issuing the request.
  final bool isCurrent;

  /// True while the device has not been revoked.
  bool get isActive => revokedAt == null || revokedAt!.isEmpty;

  /// Returns a copy with a new display name.
  ManagedDevice copyWithName(String name) => ManagedDevice(
    deviceId: deviceId,
    platform: platform,
    deviceName: name,
    lastSeenAt: lastSeenAt,
    revokedAt: revokedAt,
    isCurrent: isCurrent,
  );

  /// Returns a copy marked revoked.
  ManagedDevice copyWithRevoked() => ManagedDevice(
    deviceId: deviceId,
    platform: platform,
    deviceName: deviceName,
    lastSeenAt: lastSeenAt,
    revokedAt: DateTime.now().toUtc().toIso8601String(),
    isCurrent: isCurrent,
  );
}

String? _stringOrNull(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  return null;
}

/// One connector row (Google Calendar, ClickUp).
class ConnectorStatus {
  /// Creates a connector status.
  const ConnectorStatus({
    required this.id,
    required this.connected,
    this.accountLabel,
    this.available = true,
    this.connectorId,
    this.workspaceTag,
    this.pillarKey,
    this.taskCount,
    this.syncState,
  });

  /// Stable provider id: `google-calendar` or `clickup`.
  final String id;

  /// Whether this connection is linked to an account.
  final bool connected;

  /// Optional connected account label (email / workspace name).
  final String? accountLabel;

  /// False when the server reports the connector as unconfigured.
  final bool available;

  /// Per-connection id (ClickUp workspace registration or Google connection)
  /// used for per-account sync/disconnect.
  final String? connectorId;

  /// ClickUp workspace tag (`career_income`, `business_mission`, …).
  final String? workspaceTag;

  /// Pillar key stamped on a ClickUp workspace's tasks.
  final String? pillarKey;

  /// Number of synced tasks in a ClickUp workspace.
  final int? taskCount;

  /// Sync state (`idle|syncing|ok|error`) of a ClickUp workspace.
  final String? syncState;

  /// True when this is the provider's synthetic "nothing connected" row.
  bool get isPlaceholder => !connected && (connectorId ?? '').isEmpty;

  /// Returns a copy with a new [connected] flag.
  ConnectorStatus copyWith({required bool connected}) => ConnectorStatus(
    id: id,
    connected: connected,
    accountLabel: accountLabel,
    available: available,
    connectorId: connectorId,
    workspaceTag: workspaceTag,
    pillarKey: pillarKey,
    taskCount: taskCount,
    syncState: syncState,
  );
}

/// One ClickUp team (workspace) offered by guided token discovery.
class ClickUpTeam {
  /// Creates a team choice.
  const ClickUpTeam({required this.id, required this.name});

  /// ClickUp team id.
  final String id;

  /// Display name.
  final String name;
}

/// One ClickUp list offered by guided token discovery.
class ClickUpList {
  /// Creates a list choice.
  const ClickUpList({
    required this.id,
    required this.name,
    required this.teamId,
    this.spaceName,
  });

  /// ClickUp list id.
  final String id;

  /// Display name.
  final String name;

  /// Owning team id.
  final String teamId;

  /// Owning space name, when known.
  final String? spaceName;
}

/// Result of `POST /api/v1/connectors/clickup/discover`.
class ClickUpDiscovery {
  /// Creates a discovery result.
  const ClickUpDiscovery({required this.teams, required this.lists});

  /// Teams visible to the token.
  final List<ClickUpTeam> teams;

  /// Lists visible to the token.
  final List<ClickUpList> lists;

  /// Tolerant parser for the discovery envelope, or null when malformed.
  static ClickUpDiscovery? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, Object?>.from(raw);
    final teams = <ClickUpTeam>[];
    final rawTeams = map['teams'];
    if (rawTeams is List) {
      for (final entry in rawTeams) {
        if (entry is! Map) continue;
        final id = entry['id'];
        if (id == null || id.toString().trim().isEmpty) continue;
        final name = entry['name'];
        teams.add(
          ClickUpTeam(
            id: id.toString(),
            name: name is String && name.trim().isNotEmpty
                ? name.trim()
                : id.toString(),
          ),
        );
      }
    }
    final lists = <ClickUpList>[];
    final rawLists = map['lists'];
    if (rawLists is List) {
      for (final entry in rawLists) {
        if (entry is! Map) continue;
        final id = entry['id'];
        final teamId = entry['team_id'] ?? entry['teamId'];
        if (id == null || teamId == null) continue;
        final name = entry['name'];
        final spaceName = entry['space_name'] ?? entry['spaceName'];
        lists.add(
          ClickUpList(
            id: id.toString(),
            name: name is String && name.trim().isNotEmpty
                ? name.trim()
                : id.toString(),
            teamId: teamId.toString(),
            spaceName: spaceName is String && spaceName.trim().isNotEmpty
                ? spaceName.trim()
                : null,
          ),
        );
      }
    }
    return ClickUpDiscovery(teams: teams, lists: lists);
  }
}

/// Export summary from `GET /api/v1/account/export/summary`.
class ExportSummary {
  /// Creates the summary.
  const ExportSummary({
    this.sizeBytes,
    this.generatedAt,
    this.records,
  });

  /// Parses the wire body tolerantly.
  factory ExportSummary.fromJson(Map<String, Object?> json) {
    final size = json['size_bytes'] ?? json['sizeBytes'];
    final generated = json['generated_at'] ?? json['generatedAt'];
    int? records;
    final counts = json['counts'];
    if (counts is Map) {
      var total = 0;
      var found = false;
      for (final value in counts.values) {
        if (value is num) {
          total += value.toInt();
          found = true;
        }
      }
      if (found) records = total;
    }
    if (records == null) {
      final direct = json['records'] ?? json['total_records'] ?? json['total'];
      if (direct is num) records = direct.toInt();
    }
    return ExportSummary(
      sizeBytes: size is num ? size.toInt() : int.tryParse('$size'),
      generatedAt: generated is String ? generated : null,
      records: records,
    );
  }

  /// Approximate payload size in bytes.
  final int? sizeBytes;

  /// When the summary was generated (ISO-8601).
  final String? generatedAt;

  /// Total record count across tables.
  final int? records;
}

/// Failure categories the Settings screen maps to calm copy.
enum SettingsFailureKind {
  /// No connectivity / timeout — show the offline banner.
  offline,

  /// 5xx or unexpected server response.
  server,

  /// 401/403 — session no longer valid.
  unauthorized,

  /// Anything else.
  unexpected,
}

/// Structured Settings failure carrying the RFC 7807 `code`/`detail` when
/// present so the screen can localize known codes (never showing raw HTTP).
class SettingsFailure implements Exception {
  /// Creates a failure.
  const SettingsFailure(
    this.message, {
    this.kind = SettingsFailureKind.unexpected,
    this.statusCode,
    this.code,
    this.detail,
  });

  /// Developer-facing message (never shown raw).
  final String message;

  /// Failure category.
  final SettingsFailureKind kind;

  /// HTTP status when a response arrived.
  final int? statusCode;

  /// RFC 7807 `code`, e.g. `device_not_found`.
  final String? code;

  /// RFC 7807 `detail` (human-written server message).
  final String? detail;

  /// True when the endpoint itself is absent (404/405) — callers may degrade
  /// gracefully to local-only behavior.
  bool get unsupported => statusCode == 404 || statusCode == 405;

  @override
  String toString() => 'SettingsFailure($kind, $statusCode, $code)';
}
