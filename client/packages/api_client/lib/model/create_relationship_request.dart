//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateRelationshipRequest {
  /// Returns a new [CreateRelationshipRequest] instance.
  CreateRelationshipRequest({
    this.cadenceDays,
    this.communicationStyle,
    required this.name,
    this.notes,
    required this.ring,
  });

  /// Enforced cadence in days (1–3650).
  int? cadenceDays;

  /// Preferred communication style.
  String? communicationStyle;

  /// Display name.
  String name;

  /// Plaintext care notes (encrypted at rest with AES-256-GCM).
  String? notes;

  /// household | close_kin | extended_kin | mentors | professional_network.
  String ring;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateRelationshipRequest &&
          other.cadenceDays == cadenceDays &&
          other.communicationStyle == communicationStyle &&
          other.name == name &&
          other.notes == notes &&
          other.ring == ring;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cadenceDays == null ? 0 : cadenceDays!.hashCode) +
      (communicationStyle == null ? 0 : communicationStyle!.hashCode) +
      (name.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (ring.hashCode);

  @override
  String toString() =>
      'CreateRelationshipRequest[cadenceDays=$cadenceDays, communicationStyle=$communicationStyle, name=$name, notes=$notes, ring=$ring]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.cadenceDays != null) {
      json[r'cadence_days'] = this.cadenceDays;
    } else {
      json[r'cadence_days'] = null;
    }
    if (this.communicationStyle != null) {
      json[r'communication_style'] = this.communicationStyle;
    } else {
      json[r'communication_style'] = null;
    }
    json[r'name'] = this.name;
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    json[r'ring'] = this.ring;
    return json;
  }

  /// Returns a new [CreateRelationshipRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateRelationshipRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateRelationshipRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateRelationshipRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateRelationshipRequest(
        cadenceDays: mapValueOfType<int>(json, r'cadence_days'),
        communicationStyle:
            mapValueOfType<String>(json, r'communication_style'),
        name: mapValueOfType<String>(json, r'name')!,
        notes: mapValueOfType<String>(json, r'notes'),
        ring: mapValueOfType<String>(json, r'ring')!,
      );
    }
    return null;
  }

  static List<CreateRelationshipRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateRelationshipRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateRelationshipRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateRelationshipRequest> mapFromJson(dynamic json) {
    final map = <String, CreateRelationshipRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateRelationshipRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateRelationshipRequest-objects as value to a dart map
  static Map<String, List<CreateRelationshipRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateRelationshipRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateRelationshipRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'ring',
  };
}
