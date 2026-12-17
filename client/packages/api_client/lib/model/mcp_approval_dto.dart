//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class McpApprovalDto {
  /// Returns a new [McpApprovalDto] instance.
  McpApprovalDto({
    required this.arguments,
    required this.expiresAt,
    required this.id,
    required this.serverId,
    required this.serverName,
    required this.status,
    required this.toolName,
  });

  /// Exact JSON arguments.
  Object arguments;

  /// Expiry instant.
  DateTime expiresAt;

  /// Approval id.
  String id;

  /// Owning server id.
  String serverId;

  /// Owning server name.
  String serverName;

  /// `pending` | `confirmed` | `denied` | `expired`.
  String status;

  /// Tool name.
  String toolName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is McpApprovalDto &&
          other.arguments == arguments &&
          other.expiresAt == expiresAt &&
          other.id == id &&
          other.serverId == serverId &&
          other.serverName == serverName &&
          other.status == status &&
          other.toolName == toolName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (arguments.hashCode) +
      (expiresAt.hashCode) +
      (id.hashCode) +
      (serverId.hashCode) +
      (serverName.hashCode) +
      (status.hashCode) +
      (toolName.hashCode);

  @override
  String toString() =>
      'McpApprovalDto[arguments=$arguments, expiresAt=$expiresAt, id=$id, serverId=$serverId, serverName=$serverName, status=$status, toolName=$toolName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'arguments'] = this.arguments;
    json[r'expires_at'] = this.expiresAt.toUtc().toIso8601String();
    json[r'id'] = this.id;
    json[r'server_id'] = this.serverId;
    json[r'server_name'] = this.serverName;
    json[r'status'] = this.status;
    json[r'tool_name'] = this.toolName;
    return json;
  }

  /// Returns a new [McpApprovalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static McpApprovalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "McpApprovalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "McpApprovalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return McpApprovalDto(
        arguments: mapValueOfType<Object>(json, r'arguments')!,
        expiresAt: mapDateTime(json, r'expires_at', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        serverId: mapValueOfType<String>(json, r'server_id')!,
        serverName: mapValueOfType<String>(json, r'server_name')!,
        status: mapValueOfType<String>(json, r'status')!,
        toolName: mapValueOfType<String>(json, r'tool_name')!,
      );
    }
    return null;
  }

  static List<McpApprovalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <McpApprovalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = McpApprovalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, McpApprovalDto> mapFromJson(dynamic json) {
    final map = <String, McpApprovalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = McpApprovalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of McpApprovalDto-objects as value to a dart map
  static Map<String, List<McpApprovalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<McpApprovalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = McpApprovalDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'arguments',
    'expires_at',
    'id',
    'server_id',
    'server_name',
    'status',
    'tool_name',
  };
}
