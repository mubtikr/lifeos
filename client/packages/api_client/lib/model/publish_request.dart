//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublishRequest {
  /// Returns a new [PublishRequest] instance.
  PublishRequest({
    required this.payload,
    required this.type,
  });

  Object? payload;

  /// Envelope type, e.g. `laser.sync`.
  String type;

  @override
  bool operator ==(Object other) => identical(this, other) || other is PublishRequest &&
    other.payload == payload &&
    other.type == type;

  @override
  int get hashCode =>
    // ignore: unnecessary_parenthesis
    (payload == null ? 0 : payload!.hashCode) +
    (type.hashCode);

  @override
  String toString() => 'PublishRequest[payload=$payload, type=$type]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.payload != null) {
      json[r'payload'] = this.payload;
    } else {
      json[r'payload'] = null;
    }
      json[r'type'] = this.type;
    return json;
  }

  /// Returns a new [PublishRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublishRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key), 'Required key "PublishRequest[$key]" is missing from JSON.');
          assert(json[key] != null, 'Required key "PublishRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PublishRequest(
        payload: mapValueOfType<Object>(json, r'payload'),
        type: mapValueOfType<String>(json, r'type')!,
      );
    }
    return null;
  }

  static List<PublishRequest> listFromJson(dynamic json, {bool growable = false,}) {
    final result = <PublishRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublishRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublishRequest> mapFromJson(dynamic json) {
    final map = <String, PublishRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublishRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublishRequest-objects as value to a dart map
  static Map<String, List<PublishRequest>> mapListFromJson(dynamic json, {bool growable = false,}) {
    final map = <String, List<PublishRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublishRequest.listFromJson(entry.value, growable: growable,);
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'payload',
    'type',
  };
}

