//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReconcileRequest {
  /// Returns a new [ReconcileRequest] instance.
  ReconcileRequest({
    required this.actualBalance,
    this.note,
  });

  /// Actual balance observed by the user (decimal string, non-negative).
  String actualBalance;

  /// Optional audit note.
  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReconcileRequest &&
          other.actualBalance == actualBalance &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (actualBalance.hashCode) + (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'ReconcileRequest[actualBalance=$actualBalance, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'actual_balance'] = this.actualBalance;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [ReconcileRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReconcileRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ReconcileRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ReconcileRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ReconcileRequest(
        actualBalance: mapValueOfType<String>(json, r'actual_balance')!,
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<ReconcileRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReconcileRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReconcileRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReconcileRequest> mapFromJson(dynamic json) {
    final map = <String, ReconcileRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReconcileRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReconcileRequest-objects as value to a dart map
  static Map<String, List<ReconcileRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReconcileRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReconcileRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'actual_balance',
  };
}
