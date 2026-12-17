//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RebalanceResponse {
  /// Returns a new [RebalanceResponse] instance.
  RebalanceResponse({
    this.reason,
    this.shifts = const [],
    required this.triggered,
  });

  /// Human-readable trigger reason when triggered.
  String? reason;

  /// Shifted pending proposals.
  List<RebalanceShiftDto> shifts;

  /// Whether a collision or Readiness < 50% triggered the plan.
  bool triggered;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RebalanceResponse &&
          other.reason == reason &&
          _deepEquality.equals(other.shifts, shifts) &&
          other.triggered == triggered;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (reason == null ? 0 : reason!.hashCode) +
      (shifts.hashCode) +
      (triggered.hashCode);

  @override
  String toString() =>
      'RebalanceResponse[reason=$reason, shifts=$shifts, triggered=$triggered]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    json[r'shifts'] = this.shifts;
    json[r'triggered'] = this.triggered;
    return json;
  }

  /// Returns a new [RebalanceResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RebalanceResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RebalanceResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RebalanceResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RebalanceResponse(
        reason: mapValueOfType<String>(json, r'reason'),
        shifts: RebalanceShiftDto.listFromJson(json[r'shifts']),
        triggered: mapValueOfType<bool>(json, r'triggered')!,
      );
    }
    return null;
  }

  static List<RebalanceResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RebalanceResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RebalanceResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RebalanceResponse> mapFromJson(dynamic json) {
    final map = <String, RebalanceResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RebalanceResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RebalanceResponse-objects as value to a dart map
  static Map<String, List<RebalanceResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RebalanceResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RebalanceResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'shifts',
    'triggered',
  };
}
