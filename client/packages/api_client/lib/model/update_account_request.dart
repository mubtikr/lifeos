//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateAccountRequest {
  /// Returns a new [UpdateAccountRequest] instance.
  UpdateAccountRequest({
    this.accountType,
    this.currency,
    this.name,
  });

  /// New whitelisted type.
  String? accountType;

  /// New denomination (rejected with 422 `currency_immutable` when the account has rows).
  String? currency;

  /// New display name (1-80 trimmed chars).
  String? name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateAccountRequest &&
          other.accountType == accountType &&
          other.currency == currency &&
          other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountType == null ? 0 : accountType!.hashCode) +
      (currency == null ? 0 : currency!.hashCode) +
      (name == null ? 0 : name!.hashCode);

  @override
  String toString() =>
      'UpdateAccountRequest[accountType=$accountType, currency=$currency, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountType != null) {
      json[r'account_type'] = this.accountType;
    } else {
      json[r'account_type'] = null;
    }
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateAccountRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateAccountRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateAccountRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateAccountRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateAccountRequest(
        accountType: mapValueOfType<String>(json, r'account_type'),
        currency: mapValueOfType<String>(json, r'currency'),
        name: mapValueOfType<String>(json, r'name'),
      );
    }
    return null;
  }

  static List<UpdateAccountRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateAccountRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateAccountRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateAccountRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateAccountRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateAccountRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateAccountRequest-objects as value to a dart map
  static Map<String, List<UpdateAccountRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateAccountRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateAccountRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
