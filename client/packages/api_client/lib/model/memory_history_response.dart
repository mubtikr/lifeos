//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MemoryHistoryResponse {
  /// Returns a new [MemoryHistoryResponse] instance.
  MemoryHistoryResponse({
    this.chain = const [],
    this.supersededBy,
    this.supersedes,
  });

  /// Supersession chain ordered oldest first.
  List<HistoryChainItemDto> chain;

  /// Successor that superseded the requested fact, if any.
  String? supersededBy;

  /// Direct predecessor superseded by the requested fact, if any.
  String? supersedes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemoryHistoryResponse &&
          _deepEquality.equals(other.chain, chain) &&
          other.supersededBy == supersededBy &&
          other.supersedes == supersedes;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (chain.hashCode) +
      (supersededBy == null ? 0 : supersededBy!.hashCode) +
      (supersedes == null ? 0 : supersedes!.hashCode);

  @override
  String toString() =>
      'MemoryHistoryResponse[chain=$chain, supersededBy=$supersededBy, supersedes=$supersedes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'chain'] = this.chain;
    if (this.supersededBy != null) {
      json[r'superseded_by'] = this.supersededBy;
    } else {
      json[r'superseded_by'] = null;
    }
    if (this.supersedes != null) {
      json[r'supersedes'] = this.supersedes;
    } else {
      json[r'supersedes'] = null;
    }
    return json;
  }

  /// Returns a new [MemoryHistoryResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MemoryHistoryResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MemoryHistoryResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MemoryHistoryResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MemoryHistoryResponse(
        chain: HistoryChainItemDto.listFromJson(json[r'chain']),
        supersededBy: mapValueOfType<String>(json, r'superseded_by'),
        supersedes: mapValueOfType<String>(json, r'supersedes'),
      );
    }
    return null;
  }

  static List<MemoryHistoryResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MemoryHistoryResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MemoryHistoryResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MemoryHistoryResponse> mapFromJson(dynamic json) {
    final map = <String, MemoryHistoryResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MemoryHistoryResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MemoryHistoryResponse-objects as value to a dart map
  static Map<String, List<MemoryHistoryResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MemoryHistoryResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MemoryHistoryResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'chain',
  };
}
