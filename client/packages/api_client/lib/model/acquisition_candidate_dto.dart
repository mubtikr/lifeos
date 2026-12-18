//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcquisitionCandidateDto {
  /// Returns a new [AcquisitionCandidateDto] instance.
  AcquisitionCandidateDto({
    required this.kind,
    this.price,
    required this.snippet,
    required this.title,
    required this.url,
  });

  /// `free_alternative` or `paid`.
  String kind;

  /// Exact price label when one was parsed.
  String? price;

  /// Candidate snippet.
  String snippet;

  /// Candidate title.
  String title;

  /// Candidate URL.
  String url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcquisitionCandidateDto &&
          other.kind == kind &&
          other.price == price &&
          other.snippet == snippet &&
          other.title == title &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (price == null ? 0 : price!.hashCode) +
      (snippet.hashCode) +
      (title.hashCode) +
      (url.hashCode);

  @override
  String toString() =>
      'AcquisitionCandidateDto[kind=$kind, price=$price, snippet=$snippet, title=$title, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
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

  /// Returns a new [AcquisitionCandidateDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcquisitionCandidateDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AcquisitionCandidateDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AcquisitionCandidateDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AcquisitionCandidateDto(
        kind: mapValueOfType<String>(json, r'kind')!,
        price: mapValueOfType<String>(json, r'price'),
        snippet: mapValueOfType<String>(json, r'snippet')!,
        title: mapValueOfType<String>(json, r'title')!,
        url: mapValueOfType<String>(json, r'url')!,
      );
    }
    return null;
  }

  static List<AcquisitionCandidateDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcquisitionCandidateDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcquisitionCandidateDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcquisitionCandidateDto> mapFromJson(dynamic json) {
    final map = <String, AcquisitionCandidateDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcquisitionCandidateDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcquisitionCandidateDto-objects as value to a dart map
  static Map<String, List<AcquisitionCandidateDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcquisitionCandidateDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcquisitionCandidateDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'snippet',
    'title',
    'url',
  };
}
