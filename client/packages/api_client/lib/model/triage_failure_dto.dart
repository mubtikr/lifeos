//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TriageFailureDto {
  /// Returns a new [TriageFailureDto] instance.
  TriageFailureDto({
    required this.code,
    required this.transactionId,
  });

  /// Stable failure code.
  String code;

  /// Target transaction.
  String transactionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TriageFailureDto &&
          other.code == code &&
          other.transactionId == transactionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (transactionId.hashCode);

  @override
  String toString() =>
      'TriageFailureDto[code=$code, transactionId=$transactionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'transaction_id'] = this.transactionId;
    return json;
  }

  /// Returns a new [TriageFailureDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TriageFailureDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TriageFailureDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TriageFailureDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TriageFailureDto(
        code: mapValueOfType<String>(json, r'code')!,
        transactionId: mapValueOfType<String>(json, r'transaction_id')!,
      );
    }
    return null;
  }

  static List<TriageFailureDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TriageFailureDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TriageFailureDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TriageFailureDto> mapFromJson(dynamic json) {
    final map = <String, TriageFailureDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TriageFailureDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TriageFailureDto-objects as value to a dart map
  static Map<String, List<TriageFailureDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TriageFailureDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TriageFailureDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'transaction_id',
  };
}
