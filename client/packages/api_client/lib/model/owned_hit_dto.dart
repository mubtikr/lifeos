//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OwnedHitDto {
  /// Returns a new [OwnedHitDto] instance.
  OwnedHitDto({
    required this.item,
    required this.lexRank,
    this.snippet,
  });

  /// Matched resource.
  ItemDto item;

  /// Decimal string lexical rank.
  String lexRank;

  /// Best chunk snippet.
  String? snippet;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OwnedHitDto &&
          other.item == item &&
          other.lexRank == lexRank &&
          other.snippet == snippet;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (item.hashCode) +
      (lexRank.hashCode) +
      (snippet == null ? 0 : snippet!.hashCode);

  @override
  String toString() =>
      'OwnedHitDto[item=$item, lexRank=$lexRank, snippet=$snippet]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'item'] = this.item;
    json[r'lex_rank'] = this.lexRank;
    if (this.snippet != null) {
      json[r'snippet'] = this.snippet;
    } else {
      json[r'snippet'] = null;
    }
    return json;
  }

  /// Returns a new [OwnedHitDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OwnedHitDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "OwnedHitDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "OwnedHitDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return OwnedHitDto(
        item: ItemDto.fromJson(json[r'item'])!,
        lexRank: mapValueOfType<String>(json, r'lex_rank')!,
        snippet: mapValueOfType<String>(json, r'snippet'),
      );
    }
    return null;
  }

  static List<OwnedHitDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OwnedHitDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OwnedHitDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OwnedHitDto> mapFromJson(dynamic json) {
    final map = <String, OwnedHitDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OwnedHitDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OwnedHitDto-objects as value to a dart map
  static Map<String, List<OwnedHitDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OwnedHitDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OwnedHitDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'item',
    'lex_rank',
  };
}
