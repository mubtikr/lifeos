//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyReviewRunDto {
  /// Returns a new [WeeklyReviewRunDto] instance.
  WeeklyReviewRunDto({
    this.review,
    required this.status,
  });

  /// The generated review when `status` is `completed`.
  WeeklyReviewDto? review;

  /// `completed` or `deferred` (above 85% of the 5-hour window — AC2).
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeeklyReviewRunDto &&
          other.review == review &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (review == null ? 0 : review!.hashCode) + (status.hashCode);

  @override
  String toString() => 'WeeklyReviewRunDto[review=$review, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.review != null) {
      json[r'review'] = this.review;
    } else {
      json[r'review'] = null;
    }
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [WeeklyReviewRunDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyReviewRunDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WeeklyReviewRunDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WeeklyReviewRunDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WeeklyReviewRunDto(
        review: WeeklyReviewDto.fromJson(json[r'review']),
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<WeeklyReviewRunDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WeeklyReviewRunDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyReviewRunDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyReviewRunDto> mapFromJson(dynamic json) {
    final map = <String, WeeklyReviewRunDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyReviewRunDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyReviewRunDto-objects as value to a dart map
  static Map<String, List<WeeklyReviewRunDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WeeklyReviewRunDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyReviewRunDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
  };
}
