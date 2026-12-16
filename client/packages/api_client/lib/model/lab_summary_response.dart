//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LabSummaryResponse {
  /// Returns a new [LabSummaryResponse] instance.
  LabSummaryResponse({
    required this.disclaimer,
    required this.markdown,
  });

  /// Mandatory disclaimer.
  String disclaimer;

  /// Doctor-ready Markdown summary.
  String markdown;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LabSummaryResponse &&
          other.disclaimer == disclaimer &&
          other.markdown == markdown;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (disclaimer.hashCode) + (markdown.hashCode);

  @override
  String toString() =>
      'LabSummaryResponse[disclaimer=$disclaimer, markdown=$markdown]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'disclaimer'] = this.disclaimer;
    json[r'markdown'] = this.markdown;
    return json;
  }

  /// Returns a new [LabSummaryResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LabSummaryResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LabSummaryResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LabSummaryResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LabSummaryResponse(
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        markdown: mapValueOfType<String>(json, r'markdown')!,
      );
    }
    return null;
  }

  static List<LabSummaryResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LabSummaryResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LabSummaryResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LabSummaryResponse> mapFromJson(dynamic json) {
    final map = <String, LabSummaryResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LabSummaryResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LabSummaryResponse-objects as value to a dart map
  static Map<String, List<LabSummaryResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LabSummaryResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LabSummaryResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'disclaimer',
    'markdown',
  };
}
