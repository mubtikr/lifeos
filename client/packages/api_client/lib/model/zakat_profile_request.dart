//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ZakatProfileRequest {
  /// Returns a new [ZakatProfileRequest] instance.
  ZakatProfileRequest({
    required this.anchorDate,
    required this.nisabEgp,
  });

  /// Hawl anchor day `YYYY-MM-DD`.
  String anchorDate;

  /// Positive nisab threshold in EGP, exact decimal string.
  String nisabEgp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZakatProfileRequest &&
          other.anchorDate == anchorDate &&
          other.nisabEgp == nisabEgp;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchorDate.hashCode) + (nisabEgp.hashCode);

  @override
  String toString() =>
      'ZakatProfileRequest[anchorDate=$anchorDate, nisabEgp=$nisabEgp]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'anchor_date'] = this.anchorDate;
    json[r'nisab_egp'] = this.nisabEgp;
    return json;
  }

  /// Returns a new [ZakatProfileRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ZakatProfileRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ZakatProfileRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ZakatProfileRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ZakatProfileRequest(
        anchorDate: mapValueOfType<String>(json, r'anchor_date')!,
        nisabEgp: mapValueOfType<String>(json, r'nisab_egp')!,
      );
    }
    return null;
  }

  static List<ZakatProfileRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ZakatProfileRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ZakatProfileRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ZakatProfileRequest> mapFromJson(dynamic json) {
    final map = <String, ZakatProfileRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ZakatProfileRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ZakatProfileRequest-objects as value to a dart map
  static Map<String, List<ZakatProfileRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ZakatProfileRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ZakatProfileRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'anchor_date',
    'nisab_egp',
  };
}
