//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EditFactRequest {
  /// Returns a new [EditFactRequest] instance.
  EditFactRequest({
    this.clearPillar,
    this.factText,
    this.importance,
    this.pillarKey,
  });

  /// When true, clears `pillar_key` (unless `pillar_key` is present).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? clearPillar;

  /// New fact text.
  String? factText;

  /// New importance decimal string in `0..=1`.
  String? importance;

  /// New pillar key.
  String? pillarKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EditFactRequest &&
          other.clearPillar == clearPillar &&
          other.factText == factText &&
          other.importance == importance &&
          other.pillarKey == pillarKey;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clearPillar == null ? 0 : clearPillar!.hashCode) +
      (factText == null ? 0 : factText!.hashCode) +
      (importance == null ? 0 : importance!.hashCode) +
      (pillarKey == null ? 0 : pillarKey!.hashCode);

  @override
  String toString() =>
      'EditFactRequest[clearPillar=$clearPillar, factText=$factText, importance=$importance, pillarKey=$pillarKey]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.clearPillar != null) {
      json[r'clear_pillar'] = this.clearPillar;
    } else {
      json[r'clear_pillar'] = null;
    }
    if (this.factText != null) {
      json[r'fact_text'] = this.factText;
    } else {
      json[r'fact_text'] = null;
    }
    if (this.importance != null) {
      json[r'importance'] = this.importance;
    } else {
      json[r'importance'] = null;
    }
    if (this.pillarKey != null) {
      json[r'pillar_key'] = this.pillarKey;
    } else {
      json[r'pillar_key'] = null;
    }
    return json;
  }

  /// Returns a new [EditFactRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EditFactRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "EditFactRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "EditFactRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return EditFactRequest(
        clearPillar: mapValueOfType<bool>(json, r'clear_pillar'),
        factText: mapValueOfType<String>(json, r'fact_text'),
        importance: mapValueOfType<String>(json, r'importance'),
        pillarKey: mapValueOfType<String>(json, r'pillar_key'),
      );
    }
    return null;
  }

  static List<EditFactRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <EditFactRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EditFactRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EditFactRequest> mapFromJson(dynamic json) {
    final map = <String, EditFactRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EditFactRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EditFactRequest-objects as value to a dart map
  static Map<String, List<EditFactRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<EditFactRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EditFactRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
