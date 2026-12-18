//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DriftEventResponse {
  /// Returns a new [DriftEventResponse] instance.
  DriftEventResponse({
    required this.event,
    required this.persisted,
  });

  /// The stored (or replayed) drift event.
  DriftEventDto event;

  /// True only for the call that inserted the row.
  bool persisted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriftEventResponse &&
          other.event == event &&
          other.persisted == persisted;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (event.hashCode) + (persisted.hashCode);

  @override
  String toString() => 'DriftEventResponse[event=$event, persisted=$persisted]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'event'] = this.event;
    json[r'persisted'] = this.persisted;
    return json;
  }

  /// Returns a new [DriftEventResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DriftEventResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DriftEventResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DriftEventResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DriftEventResponse(
        event: DriftEventDto.fromJson(json[r'event'])!,
        persisted: mapValueOfType<bool>(json, r'persisted')!,
      );
    }
    return null;
  }

  static List<DriftEventResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DriftEventResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DriftEventResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DriftEventResponse> mapFromJson(dynamic json) {
    final map = <String, DriftEventResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DriftEventResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DriftEventResponse-objects as value to a dart map
  static Map<String, List<DriftEventResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DriftEventResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DriftEventResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'event',
    'persisted',
  };
}
