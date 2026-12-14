//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpsertAnchorRequest {
  /// Returns a new [UpsertAnchorRequest] instance.
  UpsertAnchorRequest({
    this.date,
    this.energyRating,
    this.focusRating,
    this.photoR2Key,
    required this.sentence,
  });

  /// The day (`YYYY-MM-DD`); defaults to today in the user's timezone.
  DateTime? date;

  /// Energy Level, 1–5.
  int? energyRating;

  /// Focus Integrity, 1–5.
  int? focusRating;

  /// Object-storage key from `/memory-anchors/photo-upload`.
  String? photoR2Key;

  /// The single distinguishing sentence.
  String sentence;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpsertAnchorRequest &&
          other.date == date &&
          other.energyRating == energyRating &&
          other.focusRating == focusRating &&
          other.photoR2Key == photoR2Key &&
          other.sentence == sentence;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date == null ? 0 : date!.hashCode) +
      (energyRating == null ? 0 : energyRating!.hashCode) +
      (focusRating == null ? 0 : focusRating!.hashCode) +
      (photoR2Key == null ? 0 : photoR2Key!.hashCode) +
      (sentence.hashCode);

  @override
  String toString() =>
      'UpsertAnchorRequest[date=$date, energyRating=$energyRating, focusRating=$focusRating, photoR2Key=$photoR2Key, sentence=$sentence]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.date != null) {
      json[r'date'] = _dateFormatter.format(this.date!.toUtc());
    } else {
      json[r'date'] = null;
    }
    if (this.energyRating != null) {
      json[r'energy_rating'] = this.energyRating;
    } else {
      json[r'energy_rating'] = null;
    }
    if (this.focusRating != null) {
      json[r'focus_rating'] = this.focusRating;
    } else {
      json[r'focus_rating'] = null;
    }
    if (this.photoR2Key != null) {
      json[r'photo_r2_key'] = this.photoR2Key;
    } else {
      json[r'photo_r2_key'] = null;
    }
    json[r'sentence'] = this.sentence;
    return json;
  }

  /// Returns a new [UpsertAnchorRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpsertAnchorRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpsertAnchorRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpsertAnchorRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpsertAnchorRequest(
        date: mapDateTime(json, r'date', r''),
        energyRating: mapValueOfType<int>(json, r'energy_rating'),
        focusRating: mapValueOfType<int>(json, r'focus_rating'),
        photoR2Key: mapValueOfType<String>(json, r'photo_r2_key'),
        sentence: mapValueOfType<String>(json, r'sentence')!,
      );
    }
    return null;
  }

  static List<UpsertAnchorRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpsertAnchorRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpsertAnchorRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpsertAnchorRequest> mapFromJson(dynamic json) {
    final map = <String, UpsertAnchorRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpsertAnchorRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpsertAnchorRequest-objects as value to a dart map
  static Map<String, List<UpsertAnchorRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpsertAnchorRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpsertAnchorRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'sentence',
  };
}
