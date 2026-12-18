//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConnectorStatusDto {
  /// Returns a new [ConnectorStatusDto] instance.
  ConnectorStatusDto({
    this.accountLabel,
    required this.connected,
    this.pillarKey,
    required this.provider,
    required this.status,
    this.workspaceTag,
  });

  /// Human-readable account/workspace label, when known.
  String? accountLabel;

  /// Whether the provider is connected for this account.
  bool connected;

  /// Pillar key stamped on the workspace's tasks.
  String? pillarKey;

  /// `clickup` or `google_calendar`.
  String provider;

  /// `connected` or `disconnected`.
  String status;

  /// ClickUp workspace tag, when this row is one registration.
  String? workspaceTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConnectorStatusDto &&
          other.accountLabel == accountLabel &&
          other.connected == connected &&
          other.pillarKey == pillarKey &&
          other.provider == provider &&
          other.status == status &&
          other.workspaceTag == workspaceTag;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountLabel == null ? 0 : accountLabel!.hashCode) +
      (connected.hashCode) +
      (pillarKey == null ? 0 : pillarKey!.hashCode) +
      (provider.hashCode) +
      (status.hashCode) +
      (workspaceTag == null ? 0 : workspaceTag!.hashCode);

  @override
  String toString() =>
      'ConnectorStatusDto[accountLabel=$accountLabel, connected=$connected, pillarKey=$pillarKey, provider=$provider, status=$status, workspaceTag=$workspaceTag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountLabel != null) {
      json[r'account_label'] = this.accountLabel;
    } else {
      json[r'account_label'] = null;
    }
    json[r'connected'] = this.connected;
    if (this.pillarKey != null) {
      json[r'pillar_key'] = this.pillarKey;
    } else {
      json[r'pillar_key'] = null;
    }
    json[r'provider'] = this.provider;
    json[r'status'] = this.status;
    if (this.workspaceTag != null) {
      json[r'workspace_tag'] = this.workspaceTag;
    } else {
      json[r'workspace_tag'] = null;
    }
    return json;
  }

  /// Returns a new [ConnectorStatusDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConnectorStatusDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ConnectorStatusDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ConnectorStatusDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ConnectorStatusDto(
        accountLabel: mapValueOfType<String>(json, r'account_label'),
        connected: mapValueOfType<bool>(json, r'connected')!,
        pillarKey: mapValueOfType<String>(json, r'pillar_key'),
        provider: mapValueOfType<String>(json, r'provider')!,
        status: mapValueOfType<String>(json, r'status')!,
        workspaceTag: mapValueOfType<String>(json, r'workspace_tag'),
      );
    }
    return null;
  }

  static List<ConnectorStatusDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConnectorStatusDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConnectorStatusDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConnectorStatusDto> mapFromJson(dynamic json) {
    final map = <String, ConnectorStatusDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConnectorStatusDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConnectorStatusDto-objects as value to a dart map
  static Map<String, List<ConnectorStatusDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConnectorStatusDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConnectorStatusDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'connected',
    'provider',
    'status',
  };
}
