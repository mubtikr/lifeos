//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BriefDto {
  /// Returns a new [BriefDto] instance.
  BriefDto({
    this.briefLines = const [],
    this.lastContactAt,
    this.lastConversation,
    this.openPromises = const [],
    required this.personId,
    required this.personName,
    this.recentFacts = const [],
    required this.role,
    required this.roleLabel,
  });

  /// Three HUD lines.
  List<String> briefLines;

  /// Last contact instant.
  DateTime? lastContactAt;

  /// Last conversation summary.
  String? lastConversation;

  /// Open promises both directions.
  List<CommitmentDto> openPromises;

  /// Person id.
  String personId;

  /// Person name.
  String personName;

  /// Recent facts.
  List<String> recentFacts;

  /// Relationship ring.
  String role;

  /// Human role label.
  String roleLabel;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BriefDto &&
          _deepEquality.equals(other.briefLines, briefLines) &&
          other.lastContactAt == lastContactAt &&
          other.lastConversation == lastConversation &&
          _deepEquality.equals(other.openPromises, openPromises) &&
          other.personId == personId &&
          other.personName == personName &&
          _deepEquality.equals(other.recentFacts, recentFacts) &&
          other.role == role &&
          other.roleLabel == roleLabel;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (briefLines.hashCode) +
      (lastContactAt == null ? 0 : lastContactAt!.hashCode) +
      (lastConversation == null ? 0 : lastConversation!.hashCode) +
      (openPromises.hashCode) +
      (personId.hashCode) +
      (personName.hashCode) +
      (recentFacts.hashCode) +
      (role.hashCode) +
      (roleLabel.hashCode);

  @override
  String toString() =>
      'BriefDto[briefLines=$briefLines, lastContactAt=$lastContactAt, lastConversation=$lastConversation, openPromises=$openPromises, personId=$personId, personName=$personName, recentFacts=$recentFacts, role=$role, roleLabel=$roleLabel]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'brief_lines'] = this.briefLines;
    if (this.lastContactAt != null) {
      json[r'last_contact_at'] = this.lastContactAt!.toUtc().toIso8601String();
    } else {
      json[r'last_contact_at'] = null;
    }
    if (this.lastConversation != null) {
      json[r'last_conversation'] = this.lastConversation;
    } else {
      json[r'last_conversation'] = null;
    }
    json[r'open_promises'] = this.openPromises;
    json[r'person_id'] = this.personId;
    json[r'person_name'] = this.personName;
    json[r'recent_facts'] = this.recentFacts;
    json[r'role'] = this.role;
    json[r'role_label'] = this.roleLabel;
    return json;
  }

  /// Returns a new [BriefDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BriefDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BriefDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BriefDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BriefDto(
        briefLines: json[r'brief_lines'] is Iterable
            ? (json[r'brief_lines'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        lastContactAt: mapDateTime(json, r'last_contact_at', r''),
        lastConversation: mapValueOfType<String>(json, r'last_conversation'),
        openPromises: CommitmentDto.listFromJson(json[r'open_promises']),
        personId: mapValueOfType<String>(json, r'person_id')!,
        personName: mapValueOfType<String>(json, r'person_name')!,
        recentFacts: json[r'recent_facts'] is Iterable
            ? (json[r'recent_facts'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        role: mapValueOfType<String>(json, r'role')!,
        roleLabel: mapValueOfType<String>(json, r'role_label')!,
      );
    }
    return null;
  }

  static List<BriefDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BriefDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BriefDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BriefDto> mapFromJson(dynamic json) {
    final map = <String, BriefDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BriefDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BriefDto-objects as value to a dart map
  static Map<String, List<BriefDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BriefDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BriefDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'brief_lines',
    'open_promises',
    'person_id',
    'person_name',
    'recent_facts',
    'role',
    'role_label',
  };
}
