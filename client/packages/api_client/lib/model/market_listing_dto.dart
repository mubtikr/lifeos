//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MarketListingDto {
  /// Returns a new [MarketListingDto] instance.
  MarketListingDto({
    this.description,
    required this.rawPrice,
    this.source_,
    required this.title,
    this.url,
  });

  /// Listing description (often carries \"مقدم/قسط\" junk markers).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? description;

  /// Raw price as string or number.
  String rawPrice;

  /// Source label (dubizzle, facebook marketplace, ...).
  String? source_;

  /// Listing title.
  String title;

  /// Clickable source URL.
  String? url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarketListingDto &&
          other.description == description &&
          other.rawPrice == rawPrice &&
          other.source_ == source_ &&
          other.title == title &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (description == null ? 0 : description!.hashCode) +
      (rawPrice.hashCode) +
      (source_ == null ? 0 : source_!.hashCode) +
      (title.hashCode) +
      (url == null ? 0 : url!.hashCode);

  @override
  String toString() =>
      'MarketListingDto[description=$description, rawPrice=$rawPrice, source_=$source_, title=$title, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.description != null) {
      json[r'description'] = this.description;
    } else {
      json[r'description'] = null;
    }
    json[r'raw_price'] = this.rawPrice;
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    json[r'title'] = this.title;
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    return json;
  }

  /// Returns a new [MarketListingDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MarketListingDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MarketListingDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MarketListingDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MarketListingDto(
        description: mapValueOfType<String>(json, r'description'),
        rawPrice: mapValueOfType<String>(json, r'raw_price')!,
        source_: mapValueOfType<String>(json, r'source'),
        title: mapValueOfType<String>(json, r'title')!,
        url: mapValueOfType<String>(json, r'url'),
      );
    }
    return null;
  }

  static List<MarketListingDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MarketListingDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MarketListingDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MarketListingDto> mapFromJson(dynamic json) {
    final map = <String, MarketListingDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MarketListingDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MarketListingDto-objects as value to a dart map
  static Map<String, List<MarketListingDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MarketListingDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MarketListingDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'raw_price',
    'title',
  };
}
