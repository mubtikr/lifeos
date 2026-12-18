//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WearablesStatusResponse {
  /// Returns a new [WearablesStatusResponse] instance.
  WearablesStatusResponse({
    required this.connected,
    this.lastSampleAt,
    required this.sampleCount,
    required this.timezone,
    this.tokenCreatedAt,
    this.tokenLabel,
    this.tokenLastUsedAt,
    this.tokenPrefix,
  });

  /// True when an active ingest token exists.
  bool connected;

  /// Latest biometric sample instant.
  DateTime? lastSampleAt;

  /// Total stored samples.
  int sampleCount;

  /// Timezone used for local-day grouping.
  String timezone;

  /// Active token creation instant.
  DateTime? tokenCreatedAt;

  /// Active token label.
  String? tokenLabel;

  /// Last use instant of the active token.
  DateTime? tokenLastUsedAt;

  /// Non-secret active token prefix.
  String? tokenPrefix;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WearablesStatusResponse &&
          other.connected == connected &&
          other.lastSampleAt == lastSampleAt &&
          other.sampleCount == sampleCount &&
          other.timezone == timezone &&
          other.tokenCreatedAt == tokenCreatedAt &&
          other.tokenLabel == tokenLabel &&
          other.tokenLastUsedAt == tokenLastUsedAt &&
          other.tokenPrefix == tokenPrefix;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (connected.hashCode) +
      (lastSampleAt == null ? 0 : lastSampleAt!.hashCode) +
      (sampleCount.hashCode) +
      (timezone.hashCode) +
      (tokenCreatedAt == null ? 0 : tokenCreatedAt!.hashCode) +
      (tokenLabel == null ? 0 : tokenLabel!.hashCode) +
      (tokenLastUsedAt == null ? 0 : tokenLastUsedAt!.hashCode) +
      (tokenPrefix == null ? 0 : tokenPrefix!.hashCode);

  @override
  String toString() =>
      'WearablesStatusResponse[connected=$connected, lastSampleAt=$lastSampleAt, sampleCount=$sampleCount, timezone=$timezone, tokenCreatedAt=$tokenCreatedAt, tokenLabel=$tokenLabel, tokenLastUsedAt=$tokenLastUsedAt, tokenPrefix=$tokenPrefix]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'connected'] = this.connected;
    if (this.lastSampleAt != null) {
      json[r'last_sample_at'] = this.lastSampleAt!.toUtc().toIso8601String();
    } else {
      json[r'last_sample_at'] = null;
    }
    json[r'sample_count'] = this.sampleCount;
    json[r'timezone'] = this.timezone;
    if (this.tokenCreatedAt != null) {
      json[r'token_created_at'] =
          this.tokenCreatedAt!.toUtc().toIso8601String();
    } else {
      json[r'token_created_at'] = null;
    }
    if (this.tokenLabel != null) {
      json[r'token_label'] = this.tokenLabel;
    } else {
      json[r'token_label'] = null;
    }
    if (this.tokenLastUsedAt != null) {
      json[r'token_last_used_at'] =
          this.tokenLastUsedAt!.toUtc().toIso8601String();
    } else {
      json[r'token_last_used_at'] = null;
    }
    if (this.tokenPrefix != null) {
      json[r'token_prefix'] = this.tokenPrefix;
    } else {
      json[r'token_prefix'] = null;
    }
    return json;
  }

  /// Returns a new [WearablesStatusResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WearablesStatusResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WearablesStatusResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WearablesStatusResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WearablesStatusResponse(
        connected: mapValueOfType<bool>(json, r'connected')!,
        lastSampleAt: mapDateTime(json, r'last_sample_at', r''),
        sampleCount: mapValueOfType<int>(json, r'sample_count')!,
        timezone: mapValueOfType<String>(json, r'timezone')!,
        tokenCreatedAt: mapDateTime(json, r'token_created_at', r''),
        tokenLabel: mapValueOfType<String>(json, r'token_label'),
        tokenLastUsedAt: mapDateTime(json, r'token_last_used_at', r''),
        tokenPrefix: mapValueOfType<String>(json, r'token_prefix'),
      );
    }
    return null;
  }

  static List<WearablesStatusResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WearablesStatusResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WearablesStatusResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WearablesStatusResponse> mapFromJson(dynamic json) {
    final map = <String, WearablesStatusResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WearablesStatusResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WearablesStatusResponse-objects as value to a dart map
  static Map<String, List<WearablesStatusResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WearablesStatusResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WearablesStatusResponse.listFromJson(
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
    'sample_count',
    'timezone',
  };
}
