//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ZakatProfileResponse {
  /// Returns a new [ZakatProfileResponse] instance.
  ZakatProfileResponse({
    this.anchorDate,
    required this.asOf,
    this.completionDate,
    this.daysRemaining,
    this.hawlComplete,
    this.nisabEgp,
    required this.saved,
    this.updatedAt,
  });

  /// Saved anchor day.
  DateTime? anchorDate;

  /// Evaluation day used for the derived Hawl fields.
  DateTime asOf;

  /// `anchor_date + 354 days`.
  DateTime? completionDate;

  /// Days remaining until completion (`0` once complete).
  int? daysRemaining;

  /// True when the Hawl has completed as of `as_of`.
  bool? hawlComplete;

  /// Saved nisab threshold (decimal string).
  String? nisabEgp;

  /// True when a profile is saved.
  bool saved;

  /// Last write instant (RFC 3339).
  String? updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZakatProfileResponse &&
          other.anchorDate == anchorDate &&
          other.asOf == asOf &&
          other.completionDate == completionDate &&
          other.daysRemaining == daysRemaining &&
          other.hawlComplete == hawlComplete &&
          other.nisabEgp == nisabEgp &&
          other.saved == saved &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchorDate == null ? 0 : anchorDate!.hashCode) +
      (asOf.hashCode) +
      (completionDate == null ? 0 : completionDate!.hashCode) +
      (daysRemaining == null ? 0 : daysRemaining!.hashCode) +
      (hawlComplete == null ? 0 : hawlComplete!.hashCode) +
      (nisabEgp == null ? 0 : nisabEgp!.hashCode) +
      (saved.hashCode) +
      (updatedAt == null ? 0 : updatedAt!.hashCode);

  @override
  String toString() =>
      'ZakatProfileResponse[anchorDate=$anchorDate, asOf=$asOf, completionDate=$completionDate, daysRemaining=$daysRemaining, hawlComplete=$hawlComplete, nisabEgp=$nisabEgp, saved=$saved, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.anchorDate != null) {
      json[r'anchor_date'] = _dateFormatter.format(this.anchorDate!.toUtc());
    } else {
      json[r'anchor_date'] = null;
    }
    json[r'as_of'] = _dateFormatter.format(this.asOf.toUtc());
    if (this.completionDate != null) {
      json[r'completion_date'] =
          _dateFormatter.format(this.completionDate!.toUtc());
    } else {
      json[r'completion_date'] = null;
    }
    if (this.daysRemaining != null) {
      json[r'days_remaining'] = this.daysRemaining;
    } else {
      json[r'days_remaining'] = null;
    }
    if (this.hawlComplete != null) {
      json[r'hawl_complete'] = this.hawlComplete;
    } else {
      json[r'hawl_complete'] = null;
    }
    if (this.nisabEgp != null) {
      json[r'nisab_egp'] = this.nisabEgp;
    } else {
      json[r'nisab_egp'] = null;
    }
    json[r'saved'] = this.saved;
    if (this.updatedAt != null) {
      json[r'updated_at'] = this.updatedAt;
    } else {
      json[r'updated_at'] = null;
    }
    return json;
  }

  /// Returns a new [ZakatProfileResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ZakatProfileResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ZakatProfileResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ZakatProfileResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ZakatProfileResponse(
        anchorDate: mapDateTime(json, r'anchor_date', r''),
        asOf: mapDateTime(json, r'as_of', r'')!,
        completionDate: mapDateTime(json, r'completion_date', r''),
        daysRemaining: mapValueOfType<int>(json, r'days_remaining'),
        hawlComplete: mapValueOfType<bool>(json, r'hawl_complete'),
        nisabEgp: mapValueOfType<String>(json, r'nisab_egp'),
        saved: mapValueOfType<bool>(json, r'saved')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at'),
      );
    }
    return null;
  }

  static List<ZakatProfileResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ZakatProfileResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ZakatProfileResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ZakatProfileResponse> mapFromJson(dynamic json) {
    final map = <String, ZakatProfileResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ZakatProfileResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ZakatProfileResponse-objects as value to a dart map
  static Map<String, List<ZakatProfileResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ZakatProfileResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ZakatProfileResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'as_of',
    'saved',
  };
}
