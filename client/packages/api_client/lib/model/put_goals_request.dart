//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PutGoalsRequest {
  /// Returns a new [PutGoalsRequest] instance.
  PutGoalsRequest({
    this.bossFights = const [],
    this.dailyLevers = const [],
  });

  /// 1–3 Boss Fights.
  List<BossFightRequest> bossFights;

  /// At most two starter micro-habits.
  List<DailyLeverRequest> dailyLevers;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PutGoalsRequest &&
          _deepEquality.equals(other.bossFights, bossFights) &&
          _deepEquality.equals(other.dailyLevers, dailyLevers);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bossFights.hashCode) + (dailyLevers.hashCode);

  @override
  String toString() =>
      'PutGoalsRequest[bossFights=$bossFights, dailyLevers=$dailyLevers]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'boss_fights'] = this.bossFights;
    json[r'daily_levers'] = this.dailyLevers;
    return json;
  }

  /// Returns a new [PutGoalsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PutGoalsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PutGoalsRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PutGoalsRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PutGoalsRequest(
        bossFights: BossFightRequest.listFromJson(json[r'boss_fights']),
        dailyLevers: DailyLeverRequest.listFromJson(json[r'daily_levers']),
      );
    }
    return null;
  }

  static List<PutGoalsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PutGoalsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PutGoalsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PutGoalsRequest> mapFromJson(dynamic json) {
    final map = <String, PutGoalsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PutGoalsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PutGoalsRequest-objects as value to a dart map
  static Map<String, List<PutGoalsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PutGoalsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PutGoalsRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'boss_fights',
  };
}
