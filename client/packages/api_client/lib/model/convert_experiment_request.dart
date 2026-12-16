//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConvertExperimentRequest {
  /// Returns a new [ConvertExperimentRequest] instance.
  ConvertExperimentRequest({
    required this.knowledgeItemId,
    this.notes,
    required this.target,
    required this.title,
  });

  /// Source owned resource.
  String knowledgeItemId;

  /// Optional notes (ClickUp task body).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? notes;

  /// `seven_day_experiment`, `micro_habit` or `clickup_task`.
  String target;

  /// Action title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConvertExperimentRequest &&
          other.knowledgeItemId == knowledgeItemId &&
          other.notes == notes &&
          other.target == target &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (knowledgeItemId.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (target.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'ConvertExperimentRequest[knowledgeItemId=$knowledgeItemId, notes=$notes, target=$target, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'knowledge_item_id'] = this.knowledgeItemId;
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    json[r'target'] = this.target;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [ConvertExperimentRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConvertExperimentRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ConvertExperimentRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ConvertExperimentRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ConvertExperimentRequest(
        knowledgeItemId: mapValueOfType<String>(json, r'knowledge_item_id')!,
        notes: mapValueOfType<String>(json, r'notes'),
        target: mapValueOfType<String>(json, r'target')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<ConvertExperimentRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConvertExperimentRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConvertExperimentRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConvertExperimentRequest> mapFromJson(dynamic json) {
    final map = <String, ConvertExperimentRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConvertExperimentRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConvertExperimentRequest-objects as value to a dart map
  static Map<String, List<ConvertExperimentRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConvertExperimentRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConvertExperimentRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'knowledge_item_id',
    'target',
    'title',
  };
}
