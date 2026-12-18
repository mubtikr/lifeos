//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerBatchItemDto {
  /// Returns a new [PrayerBatchItemDto] instance.
  PrayerBatchItemDto({
    this.error,
    required this.index,
    this.log,
    required this.persisted,
  });

  /// Validation error message, when the entry failed.
  String? error;

  /// Index into the request `entries`.
  ///
  /// Minimum value: 0
  int index;

  /// The stored row, when the entry succeeded.
  PrayerLogDto? log;

  /// True when the entry was applied (new or updated).
  bool persisted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerBatchItemDto &&
          other.error == error &&
          other.index == index &&
          other.log == log &&
          other.persisted == persisted;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (error == null ? 0 : error!.hashCode) +
      (index.hashCode) +
      (log == null ? 0 : log!.hashCode) +
      (persisted.hashCode);

  @override
  String toString() =>
      'PrayerBatchItemDto[error=$error, index=$index, log=$log, persisted=$persisted]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.error != null) {
      json[r'error'] = this.error;
    } else {
      json[r'error'] = null;
    }
    json[r'index'] = this.index;
    if (this.log != null) {
      json[r'log'] = this.log;
    } else {
      json[r'log'] = null;
    }
    json[r'persisted'] = this.persisted;
    return json;
  }

  /// Returns a new [PrayerBatchItemDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerBatchItemDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerBatchItemDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerBatchItemDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerBatchItemDto(
        error: mapValueOfType<String>(json, r'error'),
        index: mapValueOfType<int>(json, r'index')!,
        log: PrayerLogDto.fromJson(json[r'log']),
        persisted: mapValueOfType<bool>(json, r'persisted')!,
      );
    }
    return null;
  }

  static List<PrayerBatchItemDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerBatchItemDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerBatchItemDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerBatchItemDto> mapFromJson(dynamic json) {
    final map = <String, PrayerBatchItemDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerBatchItemDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerBatchItemDto-objects as value to a dart map
  static Map<String, List<PrayerBatchItemDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerBatchItemDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerBatchItemDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'index',
    'persisted',
  };
}
