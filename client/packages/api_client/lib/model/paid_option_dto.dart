//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PaidOptionDto {
  /// Returns a new [PaidOptionDto] instance.
  PaidOptionDto({
    this.price,
    required this.snippet,
    required this.title,
    required this.url,
  });

  /// Exact price label in EGP/USD when the snippet names one.
  String? price;

  /// Snippet.
  String snippet;

  /// Title.
  String title;

  /// URL.
  String url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaidOptionDto &&
          other.price == price &&
          other.snippet == snippet &&
          other.title == title &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (price == null ? 0 : price!.hashCode) +
      (snippet.hashCode) +
      (title.hashCode) +
      (url.hashCode);

  @override
  String toString() =>
      'PaidOptionDto[price=$price, snippet=$snippet, title=$title, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.price != null) {
      json[r'price'] = this.price;
    } else {
      json[r'price'] = null;
    }
    json[r'snippet'] = this.snippet;
    json[r'title'] = this.title;
    json[r'url'] = this.url;
    return json;
  }

  /// Returns a new [PaidOptionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PaidOptionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PaidOptionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PaidOptionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PaidOptionDto(
        price: mapValueOfType<String>(json, r'price'),
        snippet: mapValueOfType<String>(json, r'snippet')!,
        title: mapValueOfType<String>(json, r'title')!,
        url: mapValueOfType<String>(json, r'url')!,
      );
    }
    return null;
  }

  static List<PaidOptionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PaidOptionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PaidOptionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PaidOptionDto> mapFromJson(dynamic json) {
    final map = <String, PaidOptionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PaidOptionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PaidOptionDto-objects as value to a dart map
  static Map<String, List<PaidOptionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PaidOptionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PaidOptionDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'snippet',
    'title',
    'url',
  };
}
