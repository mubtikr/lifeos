//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuotaWindowDto {
  /// Returns a new [QuotaWindowDto] instance.
  QuotaWindowDto({
    required this.capTokens,
    this.resetsAt,
    required this.usedPct,
    required this.usedTokens,
    required this.window,
  });

  /// Window token cap.
  ///
  /// Minimum value: 0
  int capTokens;

  /// Instant the oldest usage rolls out, when known.
  DateTime? resetsAt;

  /// Usage percentage (`0..=100+`).
  double usedPct;

  /// Tokens used in the window.
  ///
  /// Minimum value: 0
  int usedTokens;

  /// Window label (`5h`, `week`, `month`).
  String window;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuotaWindowDto &&
          other.capTokens == capTokens &&
          other.resetsAt == resetsAt &&
          other.usedPct == usedPct &&
          other.usedTokens == usedTokens &&
          other.window == window;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (capTokens.hashCode) +
      (resetsAt == null ? 0 : resetsAt!.hashCode) +
      (usedPct.hashCode) +
      (usedTokens.hashCode) +
      (window.hashCode);

  @override
  String toString() =>
      'QuotaWindowDto[capTokens=$capTokens, resetsAt=$resetsAt, usedPct=$usedPct, usedTokens=$usedTokens, window=$window]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'cap_tokens'] = this.capTokens;
    if (this.resetsAt != null) {
      json[r'resets_at'] = this.resetsAt!.toUtc().toIso8601String();
    } else {
      json[r'resets_at'] = null;
    }
    json[r'used_pct'] = this.usedPct;
    json[r'used_tokens'] = this.usedTokens;
    json[r'window'] = this.window;
    return json;
  }

  /// Returns a new [QuotaWindowDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuotaWindowDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "QuotaWindowDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "QuotaWindowDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return QuotaWindowDto(
        capTokens: mapValueOfType<int>(json, r'cap_tokens')!,
        resetsAt: mapDateTime(json, r'resets_at', r''),
        usedPct: mapValueOfType<double>(json, r'used_pct')!,
        usedTokens: mapValueOfType<int>(json, r'used_tokens')!,
        window: mapValueOfType<String>(json, r'window')!,
      );
    }
    return null;
  }

  static List<QuotaWindowDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <QuotaWindowDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuotaWindowDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuotaWindowDto> mapFromJson(dynamic json) {
    final map = <String, QuotaWindowDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuotaWindowDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuotaWindowDto-objects as value to a dart map
  static Map<String, List<QuotaWindowDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<QuotaWindowDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuotaWindowDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'cap_tokens',
    'used_pct',
    'used_tokens',
    'window',
  };
}
