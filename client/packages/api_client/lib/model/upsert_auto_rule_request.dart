//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpsertAutoRuleRequest {
  /// Returns a new [UpsertAutoRuleRequest] instance.
  UpsertAutoRuleRequest({
    this.bufferMinutes,
    required this.enabled,
    required this.ruleType,
  });

  /// Buffer minutes around the protected block (0..=1440, default 0).
  ///
  /// Minimum value: 0
  int? bufferMinutes;

  /// Whether the rule is enabled.
  bool enabled;

  /// Protective rule category (`highlight_lock|prayer_buffer|wind_down`).
  String ruleType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpsertAutoRuleRequest &&
          other.bufferMinutes == bufferMinutes &&
          other.enabled == enabled &&
          other.ruleType == ruleType;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bufferMinutes == null ? 0 : bufferMinutes!.hashCode) +
      (enabled.hashCode) +
      (ruleType.hashCode);

  @override
  String toString() =>
      'UpsertAutoRuleRequest[bufferMinutes=$bufferMinutes, enabled=$enabled, ruleType=$ruleType]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.bufferMinutes != null) {
      json[r'buffer_minutes'] = this.bufferMinutes;
    } else {
      json[r'buffer_minutes'] = null;
    }
    json[r'enabled'] = this.enabled;
    json[r'rule_type'] = this.ruleType;
    return json;
  }

  /// Returns a new [UpsertAutoRuleRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpsertAutoRuleRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpsertAutoRuleRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpsertAutoRuleRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpsertAutoRuleRequest(
        bufferMinutes: mapValueOfType<int>(json, r'buffer_minutes'),
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        ruleType: mapValueOfType<String>(json, r'rule_type')!,
      );
    }
    return null;
  }

  static List<UpsertAutoRuleRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpsertAutoRuleRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpsertAutoRuleRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpsertAutoRuleRequest> mapFromJson(dynamic json) {
    final map = <String, UpsertAutoRuleRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpsertAutoRuleRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpsertAutoRuleRequest-objects as value to a dart map
  static Map<String, List<UpsertAutoRuleRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpsertAutoRuleRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpsertAutoRuleRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enabled',
    'rule_type',
  };
}
