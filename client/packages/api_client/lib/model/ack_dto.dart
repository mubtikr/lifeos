//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AckDto {
  /// Returns a new [AckDto] instance.
  AckDto({
    this.accepted = const [],
    this.rejected = const [],
  });

  /// Accepted platform task ids.
  List<String> accepted;

  /// Refused mutations.
  List<RejectedMutationDto> rejected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AckDto &&
          _deepEquality.equals(other.accepted, accepted) &&
          _deepEquality.equals(other.rejected, rejected);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accepted.hashCode) + (rejected.hashCode);

  @override
  String toString() => 'AckDto[accepted=$accepted, rejected=$rejected]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'accepted'] = this.accepted;
    json[r'rejected'] = this.rejected;
    return json;
  }

  /// Returns a new [AckDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AckDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AckDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AckDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AckDto(
        accepted: json[r'accepted'] is Iterable
            ? (json[r'accepted'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        rejected: RejectedMutationDto.listFromJson(json[r'rejected']),
      );
    }
    return null;
  }

  static List<AckDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AckDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AckDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AckDto> mapFromJson(dynamic json) {
    final map = <String, AckDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AckDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AckDto-objects as value to a dart map
  static Map<String, List<AckDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AckDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AckDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'accepted',
    'rejected',
  };
}
