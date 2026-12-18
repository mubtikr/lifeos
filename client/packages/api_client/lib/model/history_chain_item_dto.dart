//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HistoryChainItemDto {
  /// Returns a new [HistoryChainItemDto] instance.
  HistoryChainItemDto({
    required this.factText,
    required this.id,
    required this.relation,
    required this.validFrom,
    this.validUntil,
  });

  /// Fact content.
  String factText;

  /// Fact id.
  String id;

  /// `superseded` for historical nodes, `current` for the latest node.
  String relation;

  /// RFC 3339 valid-time start.
  String validFrom;

  /// RFC 3339 valid-time end (`None` for current truth).
  String? validUntil;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HistoryChainItemDto &&
          other.factText == factText &&
          other.id == id &&
          other.relation == relation &&
          other.validFrom == validFrom &&
          other.validUntil == validUntil;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (factText.hashCode) +
      (id.hashCode) +
      (relation.hashCode) +
      (validFrom.hashCode) +
      (validUntil == null ? 0 : validUntil!.hashCode);

  @override
  String toString() =>
      'HistoryChainItemDto[factText=$factText, id=$id, relation=$relation, validFrom=$validFrom, validUntil=$validUntil]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'fact_text'] = this.factText;
    json[r'id'] = this.id;
    json[r'relation'] = this.relation;
    json[r'valid_from'] = this.validFrom;
    if (this.validUntil != null) {
      json[r'valid_until'] = this.validUntil;
    } else {
      json[r'valid_until'] = null;
    }
    return json;
  }

  /// Returns a new [HistoryChainItemDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HistoryChainItemDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HistoryChainItemDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HistoryChainItemDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HistoryChainItemDto(
        factText: mapValueOfType<String>(json, r'fact_text')!,
        id: mapValueOfType<String>(json, r'id')!,
        relation: mapValueOfType<String>(json, r'relation')!,
        validFrom: mapValueOfType<String>(json, r'valid_from')!,
        validUntil: mapValueOfType<String>(json, r'valid_until'),
      );
    }
    return null;
  }

  static List<HistoryChainItemDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HistoryChainItemDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HistoryChainItemDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HistoryChainItemDto> mapFromJson(dynamic json) {
    final map = <String, HistoryChainItemDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HistoryChainItemDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HistoryChainItemDto-objects as value to a dart map
  static Map<String, List<HistoryChainItemDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HistoryChainItemDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HistoryChainItemDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'fact_text',
    'id',
    'relation',
    'valid_from',
  };
}
