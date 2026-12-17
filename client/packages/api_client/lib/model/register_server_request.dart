//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegisterServerRequest {
  /// Returns a new [RegisterServerRequest] instance.
  RegisterServerRequest({
    this.auth,
    this.authConfig,
    this.endpointOrCmd,
    required this.name,
    this.subscriptionsEnabled,
    required this.transport,
    this.trustedLocal,
  });

  /// Optional credential material stored in the vault.
  McpAuthDto? auth;

  /// Non-secret OAuth 2.1 metadata (`{\"mode\":\"oauth2_1\",...}`).
  Object? authConfig;

  /// Remote endpoint URL (streamable_http) or informational command (mac_stdio).
  String? endpointOrCmd;

  /// Display name.
  String name;

  /// Opt-in per-server `subscriptions/listen` (SEP-2575).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? subscriptionsEnabled;

  /// `streamable_http` or `mac_stdio`.
  String transport;

  /// Allow private/loopback endpoints (Doc 03 §4.4-12 opt-in).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? trustedLocal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegisterServerRequest &&
          other.auth == auth &&
          other.authConfig == authConfig &&
          other.endpointOrCmd == endpointOrCmd &&
          other.name == name &&
          other.subscriptionsEnabled == subscriptionsEnabled &&
          other.transport == transport &&
          other.trustedLocal == trustedLocal;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (auth == null ? 0 : auth!.hashCode) +
      (authConfig == null ? 0 : authConfig!.hashCode) +
      (endpointOrCmd == null ? 0 : endpointOrCmd!.hashCode) +
      (name.hashCode) +
      (subscriptionsEnabled == null ? 0 : subscriptionsEnabled!.hashCode) +
      (transport.hashCode) +
      (trustedLocal == null ? 0 : trustedLocal!.hashCode);

  @override
  String toString() =>
      'RegisterServerRequest[auth=$auth, authConfig=$authConfig, endpointOrCmd=$endpointOrCmd, name=$name, subscriptionsEnabled=$subscriptionsEnabled, transport=$transport, trustedLocal=$trustedLocal]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.auth != null) {
      json[r'auth'] = this.auth;
    } else {
      json[r'auth'] = null;
    }
    if (this.authConfig != null) {
      json[r'auth_config'] = this.authConfig;
    } else {
      json[r'auth_config'] = null;
    }
    if (this.endpointOrCmd != null) {
      json[r'endpoint_or_cmd'] = this.endpointOrCmd;
    } else {
      json[r'endpoint_or_cmd'] = null;
    }
    json[r'name'] = this.name;
    if (this.subscriptionsEnabled != null) {
      json[r'subscriptions_enabled'] = this.subscriptionsEnabled;
    } else {
      json[r'subscriptions_enabled'] = null;
    }
    json[r'transport'] = this.transport;
    if (this.trustedLocal != null) {
      json[r'trusted_local'] = this.trustedLocal;
    } else {
      json[r'trusted_local'] = null;
    }
    return json;
  }

  /// Returns a new [RegisterServerRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegisterServerRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RegisterServerRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RegisterServerRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RegisterServerRequest(
        auth: McpAuthDto.fromJson(json[r'auth']),
        authConfig: mapValueOfType<Object>(json, r'auth_config'),
        endpointOrCmd: mapValueOfType<String>(json, r'endpoint_or_cmd'),
        name: mapValueOfType<String>(json, r'name')!,
        subscriptionsEnabled:
            mapValueOfType<bool>(json, r'subscriptions_enabled'),
        transport: mapValueOfType<String>(json, r'transport')!,
        trustedLocal: mapValueOfType<bool>(json, r'trusted_local'),
      );
    }
    return null;
  }

  static List<RegisterServerRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegisterServerRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegisterServerRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegisterServerRequest> mapFromJson(dynamic json) {
    final map = <String, RegisterServerRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegisterServerRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegisterServerRequest-objects as value to a dart map
  static Map<String, List<RegisterServerRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegisterServerRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegisterServerRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'transport',
  };
}
