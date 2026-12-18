//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BriefingDto {
  /// Returns a new [BriefingDto] instance.
  BriefingDto({
    required this.cached,
    this.cards = const [],
    required this.date,
    required this.generatedAt,
    required this.message,
  });

  /// True when served from the daily cache without an LLM call.
  bool cached;

  /// Structured inline cards.
  List<CoachCardDto> cards;

  /// Calendar day the briefing belongs to (`YYYY-MM-DD`).
  String date;

  /// RFC 3339 time the cached row was last generated/refreshed.
  String generatedAt;

  /// Fast-tier briefing prose.
  String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BriefingDto &&
          other.cached == cached &&
          _deepEquality.equals(other.cards, cards) &&
          other.date == date &&
          other.generatedAt == generatedAt &&
          other.message == message;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cached.hashCode) +
      (cards.hashCode) +
      (date.hashCode) +
      (generatedAt.hashCode) +
      (message.hashCode);

  @override
  String toString() =>
      'BriefingDto[cached=$cached, cards=$cards, date=$date, generatedAt=$generatedAt, message=$message]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'cached'] = this.cached;
    json[r'cards'] = this.cards;
    json[r'date'] = this.date;
    json[r'generated_at'] = this.generatedAt;
    json[r'message'] = this.message;
    return json;
  }

  /// Returns a new [BriefingDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BriefingDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BriefingDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BriefingDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BriefingDto(
        cached: mapValueOfType<bool>(json, r'cached')!,
        cards: CoachCardDto.listFromJson(json[r'cards']),
        date: mapValueOfType<String>(json, r'date')!,
        generatedAt: mapValueOfType<String>(json, r'generated_at')!,
        message: mapValueOfType<String>(json, r'message')!,
      );
    }
    return null;
  }

  static List<BriefingDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BriefingDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BriefingDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BriefingDto> mapFromJson(dynamic json) {
    final map = <String, BriefingDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BriefingDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BriefingDto-objects as value to a dart map
  static Map<String, List<BriefingDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BriefingDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BriefingDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'cached',
    'cards',
    'date',
    'generated_at',
    'message',
  };
}
