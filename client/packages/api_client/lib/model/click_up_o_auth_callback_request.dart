//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ClickUpOAuthCallbackRequest {
  /// Returns a new [ClickUpOAuthCallbackRequest] instance.
  ClickUpOAuthCallbackRequest({
    required this.code,
    this.displayName,
    this.listIds = const [],
    required this.pillarKey,
    required this.state,
    required this.teamId,
    this.teamName,
    required this.webhookBaseUrl,
    required this.workspaceTag,
  });

  /// Authorization code from ClickUp.
  String code;

  /// Optional workspace display name.
  String? displayName;

  /// Selected ClickUp list ids.
  List<String> listIds;

  /// Pillar key stamped on tasks.
  String pillarKey;

  /// State returned by `/oauth/start`.
  String state;

  /// Selected ClickUp team id.
  String teamId;

  /// Optional ClickUp team name.
  String? teamName;

  /// Public API base URL for webhook callbacks.
  String webhookBaseUrl;

  /// Isolated workspace tag.
  String workspaceTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClickUpOAuthCallbackRequest &&
          other.code == code &&
          other.displayName == displayName &&
          _deepEquality.equals(other.listIds, listIds) &&
          other.pillarKey == pillarKey &&
          other.state == state &&
          other.teamId == teamId &&
          other.teamName == teamName &&
          other.webhookBaseUrl == webhookBaseUrl &&
          other.workspaceTag == workspaceTag;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (displayName == null ? 0 : displayName!.hashCode) +
      (listIds.hashCode) +
      (pillarKey.hashCode) +
      (state.hashCode) +
      (teamId.hashCode) +
      (teamName == null ? 0 : teamName!.hashCode) +
      (webhookBaseUrl.hashCode) +
      (workspaceTag.hashCode);

  @override
  String toString() =>
      'ClickUpOAuthCallbackRequest[code=$code, displayName=$displayName, listIds=$listIds, pillarKey=$pillarKey, state=$state, teamId=$teamId, teamName=$teamName, webhookBaseUrl=$webhookBaseUrl, workspaceTag=$workspaceTag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    if (this.displayName != null) {
      json[r'display_name'] = this.displayName;
    } else {
      json[r'display_name'] = null;
    }
    json[r'list_ids'] = this.listIds;
    json[r'pillar_key'] = this.pillarKey;
    json[r'state'] = this.state;
    json[r'team_id'] = this.teamId;
    if (this.teamName != null) {
      json[r'team_name'] = this.teamName;
    } else {
      json[r'team_name'] = null;
    }
    json[r'webhook_base_url'] = this.webhookBaseUrl;
    json[r'workspace_tag'] = this.workspaceTag;
    return json;
  }

  /// Returns a new [ClickUpOAuthCallbackRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ClickUpOAuthCallbackRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ClickUpOAuthCallbackRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ClickUpOAuthCallbackRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ClickUpOAuthCallbackRequest(
        code: mapValueOfType<String>(json, r'code')!,
        displayName: mapValueOfType<String>(json, r'display_name'),
        listIds: json[r'list_ids'] is Iterable
            ? (json[r'list_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        state: mapValueOfType<String>(json, r'state')!,
        teamId: mapValueOfType<String>(json, r'team_id')!,
        teamName: mapValueOfType<String>(json, r'team_name'),
        webhookBaseUrl: mapValueOfType<String>(json, r'webhook_base_url')!,
        workspaceTag: mapValueOfType<String>(json, r'workspace_tag')!,
      );
    }
    return null;
  }

  static List<ClickUpOAuthCallbackRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ClickUpOAuthCallbackRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ClickUpOAuthCallbackRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ClickUpOAuthCallbackRequest> mapFromJson(dynamic json) {
    final map = <String, ClickUpOAuthCallbackRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ClickUpOAuthCallbackRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ClickUpOAuthCallbackRequest-objects as value to a dart map
  static Map<String, List<ClickUpOAuthCallbackRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ClickUpOAuthCallbackRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ClickUpOAuthCallbackRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'list_ids',
    'pillar_key',
    'state',
    'team_id',
    'webhook_base_url',
    'workspace_tag',
  };
}
