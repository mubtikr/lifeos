//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachChatRequest {
  /// Returns a new [CoachChatRequest] instance.
  CoachChatRequest({
    this.goalPillar,
    required this.message,
    this.modelOverride,
  });

  /// Active goal pillar used to scope MCP tool injection.
  String? goalPillar;

  /// User message (PII is redacted server-side before any outbound call).
  String message;

  /// Optional ZDR model override (`deepseek-v4.1-flash` is the default).
  String? modelOverride;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachChatRequest &&
          other.goalPillar == goalPillar &&
          other.message == message &&
          other.modelOverride == modelOverride;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (goalPillar == null ? 0 : goalPillar!.hashCode) +
      (message.hashCode) +
      (modelOverride == null ? 0 : modelOverride!.hashCode);

  @override
  String toString() =>
      'CoachChatRequest[goalPillar=$goalPillar, message=$message, modelOverride=$modelOverride]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.goalPillar != null) {
      json[r'goal_pillar'] = this.goalPillar;
    } else {
      json[r'goal_pillar'] = null;
    }
    json[r'message'] = this.message;
    if (this.modelOverride != null) {
      json[r'model_override'] = this.modelOverride;
    } else {
      json[r'model_override'] = null;
    }
    return json;
  }

  /// Returns a new [CoachChatRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachChatRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachChatRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachChatRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachChatRequest(
        goalPillar: mapValueOfType<String>(json, r'goal_pillar'),
        message: mapValueOfType<String>(json, r'message')!,
        modelOverride: mapValueOfType<String>(json, r'model_override'),
      );
    }
    return null;
  }

  static List<CoachChatRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachChatRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachChatRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachChatRequest> mapFromJson(dynamic json) {
    final map = <String, CoachChatRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachChatRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachChatRequest-objects as value to a dart map
  static Map<String, List<CoachChatRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachChatRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachChatRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'message',
  };
}
