//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BulkFactsRequest {
  /// Returns a new [BulkFactsRequest] instance.
  BulkFactsRequest({
    required this.action,
    this.ids = const [],
  });

  /// `pin`, `unpin` or `delete`.
  String action;

  /// Fact ids to act on (1–100).
  List<String> ids;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BulkFactsRequest &&
          other.action == action &&
          _deepEquality.equals(other.ids, ids);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (action.hashCode) + (ids.hashCode);

  @override
  String toString() => 'BulkFactsRequest[action=$action, ids=$ids]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'action'] = this.action;
    json[r'ids'] = this.ids;
    return json;
  }

  /// Returns a new [BulkFactsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BulkFactsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BulkFactsRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BulkFactsRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BulkFactsRequest(
        action: mapValueOfType<String>(json, r'action')!,
        ids: json[r'ids'] is Iterable
            ? (json[r'ids'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<BulkFactsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BulkFactsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BulkFactsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BulkFactsRequest> mapFromJson(dynamic json) {
    final map = <String, BulkFactsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BulkFactsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BulkFactsRequest-objects as value to a dart map
  static Map<String, List<BulkFactsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BulkFactsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BulkFactsRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'action',
    'ids',
  };
}
