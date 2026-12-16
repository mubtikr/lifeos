//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FloorBreachDto {
  /// Returns a new [FloorBreachDto] instance.
  FloorBreachDto({
    this.cadenceDays,
    required this.daysOverdue,
    this.lastContactAt,
    required this.name,
    required this.relationshipId,
    required this.ring,
  });

  /// Enforced cadence in days.
  int? cadenceDays;

  /// Days past cadence.
  int daysOverdue;

  /// Last logged touch, when any.
  DateTime? lastContactAt;

  /// Display name.
  String name;

  /// Relationship primary key.
  String relationshipId;

  /// household | close_kin (floor-guarded rings only).
  String ring;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloorBreachDto &&
          other.cadenceDays == cadenceDays &&
          other.daysOverdue == daysOverdue &&
          other.lastContactAt == lastContactAt &&
          other.name == name &&
          other.relationshipId == relationshipId &&
          other.ring == ring;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cadenceDays == null ? 0 : cadenceDays!.hashCode) +
      (daysOverdue.hashCode) +
      (lastContactAt == null ? 0 : lastContactAt!.hashCode) +
      (name.hashCode) +
      (relationshipId.hashCode) +
      (ring.hashCode);

  @override
  String toString() =>
      'FloorBreachDto[cadenceDays=$cadenceDays, daysOverdue=$daysOverdue, lastContactAt=$lastContactAt, name=$name, relationshipId=$relationshipId, ring=$ring]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.cadenceDays != null) {
      json[r'cadence_days'] = this.cadenceDays;
    } else {
      json[r'cadence_days'] = null;
    }
    json[r'days_overdue'] = this.daysOverdue;
    if (this.lastContactAt != null) {
      json[r'last_contact_at'] = this.lastContactAt!.toUtc().toIso8601String();
    } else {
      json[r'last_contact_at'] = null;
    }
    json[r'name'] = this.name;
    json[r'relationship_id'] = this.relationshipId;
    json[r'ring'] = this.ring;
    return json;
  }

  /// Returns a new [FloorBreachDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FloorBreachDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FloorBreachDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FloorBreachDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FloorBreachDto(
        cadenceDays: mapValueOfType<int>(json, r'cadence_days'),
        daysOverdue: mapValueOfType<int>(json, r'days_overdue')!,
        lastContactAt: mapDateTime(json, r'last_contact_at', r''),
        name: mapValueOfType<String>(json, r'name')!,
        relationshipId: mapValueOfType<String>(json, r'relationship_id')!,
        ring: mapValueOfType<String>(json, r'ring')!,
      );
    }
    return null;
  }

  static List<FloorBreachDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FloorBreachDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FloorBreachDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FloorBreachDto> mapFromJson(dynamic json) {
    final map = <String, FloorBreachDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FloorBreachDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FloorBreachDto-objects as value to a dart map
  static Map<String, List<FloorBreachDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FloorBreachDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FloorBreachDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days_overdue',
    'name',
    'relationship_id',
    'ring',
  };
}
