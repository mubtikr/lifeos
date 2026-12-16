//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegimenLogDto {
  /// Returns a new [RegimenLogDto] instance.
  RegimenLogDto({
    required this.clientEventId,
    required this.id,
    this.notes,
    required this.regimenId,
    required this.scheduledFor,
    required this.shiftedByConflict,
    required this.status,
    this.takenAt,
  });

  /// Idempotency key.
  String clientEventId;

  /// Primary key.
  String id;

  /// Notes.
  String? notes;

  /// Owning regimen.
  String regimenId;

  /// Scheduled instant.
  String scheduledFor;

  /// True when a conflict shifted this slot.
  bool shiftedByConflict;

  /// `taken` | `skipped` | `late` | `missed`.
  String status;

  /// Actual intake instant.
  String? takenAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegimenLogDto &&
          other.clientEventId == clientEventId &&
          other.id == id &&
          other.notes == notes &&
          other.regimenId == regimenId &&
          other.scheduledFor == scheduledFor &&
          other.shiftedByConflict == shiftedByConflict &&
          other.status == status &&
          other.takenAt == takenAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientEventId.hashCode) +
      (id.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (regimenId.hashCode) +
      (scheduledFor.hashCode) +
      (shiftedByConflict.hashCode) +
      (status.hashCode) +
      (takenAt == null ? 0 : takenAt!.hashCode);

  @override
  String toString() =>
      'RegimenLogDto[clientEventId=$clientEventId, id=$id, notes=$notes, regimenId=$regimenId, scheduledFor=$scheduledFor, shiftedByConflict=$shiftedByConflict, status=$status, takenAt=$takenAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'client_event_id'] = this.clientEventId;
    json[r'id'] = this.id;
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    json[r'regimen_id'] = this.regimenId;
    json[r'scheduled_for'] = this.scheduledFor;
    json[r'shifted_by_conflict'] = this.shiftedByConflict;
    json[r'status'] = this.status;
    if (this.takenAt != null) {
      json[r'taken_at'] = this.takenAt;
    } else {
      json[r'taken_at'] = null;
    }
    return json;
  }

  /// Returns a new [RegimenLogDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegimenLogDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RegimenLogDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RegimenLogDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RegimenLogDto(
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        id: mapValueOfType<String>(json, r'id')!,
        notes: mapValueOfType<String>(json, r'notes'),
        regimenId: mapValueOfType<String>(json, r'regimen_id')!,
        scheduledFor: mapValueOfType<String>(json, r'scheduled_for')!,
        shiftedByConflict: mapValueOfType<bool>(json, r'shifted_by_conflict')!,
        status: mapValueOfType<String>(json, r'status')!,
        takenAt: mapValueOfType<String>(json, r'taken_at'),
      );
    }
    return null;
  }

  static List<RegimenLogDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegimenLogDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegimenLogDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegimenLogDto> mapFromJson(dynamic json) {
    final map = <String, RegimenLogDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegimenLogDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegimenLogDto-objects as value to a dart map
  static Map<String, List<RegimenLogDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegimenLogDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegimenLogDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'client_event_id',
    'id',
    'regimen_id',
    'scheduled_for',
    'shifted_by_conflict',
    'status',
  };
}
