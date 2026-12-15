//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegisterWorkspaceRequest {
  /// Returns a new [RegisterWorkspaceRequest] instance.
  RegisterWorkspaceRequest({
    required this.apiToken,
    this.expiresAt,
    this.listIds = const [],
    this.oauthClientId,
    this.oauthClientSecret,
    required this.pillarKey,
    this.refreshToken,
    required this.teamId,
    required this.webhookBaseUrl,
    required this.workspaceTag,
  });

  /// Platform bearer token (encrypted at rest, never returned).
  String apiToken;

  /// Optional OAuth2 access-token expiry (RFC 3339).
  DateTime? expiresAt;

  /// ClickUp list ids scoped to this workspace.
  List<String> listIds;

  /// Optional OAuth2 client id for token refresh.
  String? oauthClientId;

  /// Optional OAuth2 client secret for token refresh.
  String? oauthClientSecret;

  /// Pillar key stamped on every ingested task (one of the seven pillars).
  String pillarKey;

  /// Optional OAuth2 refresh token.
  String? refreshToken;

  /// Platform team/workspace id.
  String teamId;

  /// Public API base URL the platform calls back on; the webhook endpoint becomes `{webhook_base_url}/api/v1/connectors/clickup/webhook/{connector_id}`.
  String webhookBaseUrl;

  /// Isolated workspace tag, e.g. `career_income` or `business_mission`.
  String workspaceTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegisterWorkspaceRequest &&
          other.apiToken == apiToken &&
          other.expiresAt == expiresAt &&
          _deepEquality.equals(other.listIds, listIds) &&
          other.oauthClientId == oauthClientId &&
          other.oauthClientSecret == oauthClientSecret &&
          other.pillarKey == pillarKey &&
          other.refreshToken == refreshToken &&
          other.teamId == teamId &&
          other.webhookBaseUrl == webhookBaseUrl &&
          other.workspaceTag == workspaceTag;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (apiToken.hashCode) +
      (expiresAt == null ? 0 : expiresAt!.hashCode) +
      (listIds.hashCode) +
      (oauthClientId == null ? 0 : oauthClientId!.hashCode) +
      (oauthClientSecret == null ? 0 : oauthClientSecret!.hashCode) +
      (pillarKey.hashCode) +
      (refreshToken == null ? 0 : refreshToken!.hashCode) +
      (teamId.hashCode) +
      (webhookBaseUrl.hashCode) +
      (workspaceTag.hashCode);

  @override
  String toString() =>
      'RegisterWorkspaceRequest[apiToken=$apiToken, expiresAt=$expiresAt, listIds=$listIds, oauthClientId=$oauthClientId, oauthClientSecret=$oauthClientSecret, pillarKey=$pillarKey, refreshToken=$refreshToken, teamId=$teamId, webhookBaseUrl=$webhookBaseUrl, workspaceTag=$workspaceTag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'api_token'] = this.apiToken;
    if (this.expiresAt != null) {
      json[r'expires_at'] = this.expiresAt!.toUtc().toIso8601String();
    } else {
      json[r'expires_at'] = null;
    }
    json[r'list_ids'] = this.listIds;
    if (this.oauthClientId != null) {
      json[r'oauth_client_id'] = this.oauthClientId;
    } else {
      json[r'oauth_client_id'] = null;
    }
    if (this.oauthClientSecret != null) {
      json[r'oauth_client_secret'] = this.oauthClientSecret;
    } else {
      json[r'oauth_client_secret'] = null;
    }
    json[r'pillar_key'] = this.pillarKey;
    if (this.refreshToken != null) {
      json[r'refresh_token'] = this.refreshToken;
    } else {
      json[r'refresh_token'] = null;
    }
    json[r'team_id'] = this.teamId;
    json[r'webhook_base_url'] = this.webhookBaseUrl;
    json[r'workspace_tag'] = this.workspaceTag;
    return json;
  }

  /// Returns a new [RegisterWorkspaceRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegisterWorkspaceRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RegisterWorkspaceRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RegisterWorkspaceRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RegisterWorkspaceRequest(
        apiToken: mapValueOfType<String>(json, r'api_token')!,
        expiresAt: mapDateTime(json, r'expires_at', r''),
        listIds: json[r'list_ids'] is Iterable
            ? (json[r'list_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        oauthClientId: mapValueOfType<String>(json, r'oauth_client_id'),
        oauthClientSecret: mapValueOfType<String>(json, r'oauth_client_secret'),
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        refreshToken: mapValueOfType<String>(json, r'refresh_token'),
        teamId: mapValueOfType<String>(json, r'team_id')!,
        webhookBaseUrl: mapValueOfType<String>(json, r'webhook_base_url')!,
        workspaceTag: mapValueOfType<String>(json, r'workspace_tag')!,
      );
    }
    return null;
  }

  static List<RegisterWorkspaceRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegisterWorkspaceRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegisterWorkspaceRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegisterWorkspaceRequest> mapFromJson(dynamic json) {
    final map = <String, RegisterWorkspaceRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegisterWorkspaceRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegisterWorkspaceRequest-objects as value to a dart map
  static Map<String, List<RegisterWorkspaceRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegisterWorkspaceRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegisterWorkspaceRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'api_token',
    'list_ids',
    'pillar_key',
    'team_id',
    'webhook_base_url',
    'workspace_tag',
  };
}
