//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RebalanceRequest {
  /// Returns a new [RebalanceRequest] instance.
  RebalanceRequest({
    this.date,
  });

  /// Optional `YYYY-MM-DD` local day inside the 7-day horizon (defaults to the next 24 hours from now).
  String? date;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is RebalanceRequest && other.date == date;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date == null ? 0 : date!.hashCode);

  @override
  String toString() => 'RebalanceRequest[date=$date]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.date != null) {
      json[r'date'] = this.date;
    } else {
      json[r'date'] = null;
    }
    return json;
  }

  /// Returns a new [RebalanceRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RebalanceRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RebalanceRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RebalanceRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RebalanceRequest(
        date: mapValueOfType<String>(json, r'date'),
      );
    }
    return null;
  }

  static List<RebalanceRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RebalanceRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RebalanceRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RebalanceRequest> mapFromJson(dynamic json) {
    final map = <String, RebalanceRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RebalanceRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RebalanceRequest-objects as value to a dart map
  static Map<String, List<RebalanceRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RebalanceRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RebalanceRequest.listFromJson(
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
