//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShortcutIntentParametersDto {
  /// Returns a new [ShortcutIntentParametersDto] instance.
  ShortcutIntentParametersDto({
    required this.rawText,
    required this.sender,
    required this.timestamp,
  });

  /// Raw message text binding.
  String rawText;

  /// Sender binding.
  String sender;

  /// Timestamp binding hint.
  String timestamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutIntentParametersDto &&
          other.rawText == rawText &&
          other.sender == sender &&
          other.timestamp == timestamp;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (rawText.hashCode) + (sender.hashCode) + (timestamp.hashCode);

  @override
  String toString() =>
      'ShortcutIntentParametersDto[rawText=$rawText, sender=$sender, timestamp=$timestamp]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'rawText'] = this.rawText;
    json[r'sender'] = this.sender;
    json[r'timestamp'] = this.timestamp;
    return json;
  }

  /// Returns a new [ShortcutIntentParametersDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShortcutIntentParametersDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShortcutIntentParametersDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShortcutIntentParametersDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShortcutIntentParametersDto(
        rawText: mapValueOfType<String>(json, r'rawText')!,
        sender: mapValueOfType<String>(json, r'sender')!,
        timestamp: mapValueOfType<String>(json, r'timestamp')!,
      );
    }
    return null;
  }

  static List<ShortcutIntentParametersDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShortcutIntentParametersDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShortcutIntentParametersDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShortcutIntentParametersDto> mapFromJson(dynamic json) {
    final map = <String, ShortcutIntentParametersDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShortcutIntentParametersDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShortcutIntentParametersDto-objects as value to a dart map
  static Map<String, List<ShortcutIntentParametersDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShortcutIntentParametersDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShortcutIntentParametersDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'rawText',
    'sender',
    'timestamp',
  };
}
