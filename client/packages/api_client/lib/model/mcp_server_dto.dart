//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class McpServerDto {
  /// Returns a new [McpServerDto] instance.
  McpServerDto({
    this.endpointOrCmd,
    required this.id,
    required this.name,
    required this.subscriptionsEnabled,
    required this.transport,
    required this.trustedLocal,
  });

  /// Remote URL or informational command.
  String? endpointOrCmd;

  /// Server id.
  String id;

  /// Display name.
  String name;

  /// Opt-in subscriptions/listen.
  bool subscriptionsEnabled;

  /// Transport (`streamable_http` | `mac_stdio`).
  String transport;

  /// Trusted local LAN/VPN endpoint flag.
  bool trustedLocal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is McpServerDto &&
          other.endpointOrCmd == endpointOrCmd &&
          other.id == id &&
          other.name == name &&
          other.subscriptionsEnabled == subscriptionsEnabled &&
          other.transport == transport &&
          other.trustedLocal == trustedLocal;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (endpointOrCmd == null ? 0 : endpointOrCmd!.hashCode) +
      (id.hashCode) +
      (name.hashCode) +
      (subscriptionsEnabled.hashCode) +
      (transport.hashCode) +
      (trustedLocal.hashCode);

  @override
  String toString() =>
      'McpServerDto[endpointOrCmd=$endpointOrCmd, id=$id, name=$name, subscriptionsEnabled=$subscriptionsEnabled, transport=$transport, trustedLocal=$trustedLocal]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.endpointOrCmd != null) {
      json[r'endpoint_or_cmd'] = this.endpointOrCmd;
    } else {
      json[r'endpoint_or_cmd'] = null;
    }
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    json[r'subscriptions_enabled'] = this.subscriptionsEnabled;
    json[r'transport'] = this.transport;
    json[r'trusted_local'] = this.trustedLocal;
    return json;
  }

  /// Returns a new [McpServerDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static McpServerDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "McpServerDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "McpServerDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return McpServerDto(
        endpointOrCmd: mapValueOfType<String>(json, r'endpoint_or_cmd'),
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        subscriptionsEnabled:
            mapValueOfType<bool>(json, r'subscriptions_enabled')!,
        transport: mapValueOfType<String>(json, r'transport')!,
        trustedLocal: mapValueOfType<bool>(json, r'trusted_local')!,
      );
    }
    return null;
  }

  static List<McpServerDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <McpServerDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = McpServerDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, McpServerDto> mapFromJson(dynamic json) {
    final map = <String, McpServerDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = McpServerDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of McpServerDto-objects as value to a dart map
  static Map<String, List<McpServerDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<McpServerDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = McpServerDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'subscriptions_enabled',
    'transport',
    'trusted_local',
  };
}
