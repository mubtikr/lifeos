//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CaptureRequest {
  /// Returns a new [CaptureRequest] instance.
  CaptureRequest({
    this.accountId,
    this.fxRate,
    required this.source_,
  });

  /// Explicit account override.
  String? accountId;

  /// EGP-per-unit rate when the amount currency differs from the account.
  String? fxRate;

  /// The capture source.
  CaptureSource source_;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaptureRequest &&
          other.accountId == accountId &&
          other.fxRate == fxRate &&
          other.source_ == source_;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId == null ? 0 : accountId!.hashCode) +
      (fxRate == null ? 0 : fxRate!.hashCode) +
      (source_.hashCode);

  @override
  String toString() =>
      'CaptureRequest[accountId=$accountId, fxRate=$fxRate, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    if (this.fxRate != null) {
      json[r'fx_rate'] = this.fxRate;
    } else {
      json[r'fx_rate'] = null;
    }
    json[r'source'] = this.source_;
    return json;
  }

  /// Returns a new [CaptureRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CaptureRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CaptureRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CaptureRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CaptureRequest(
        accountId: mapValueOfType<String>(json, r'account_id'),
        fxRate: mapValueOfType<String>(json, r'fx_rate'),
        source_: CaptureSource.fromJson(json[r'source'])!,
      );
    }
    return null;
  }

  static List<CaptureRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CaptureRequest> mapFromJson(dynamic json) {
    final map = <String, CaptureRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CaptureRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CaptureRequest-objects as value to a dart map
  static Map<String, List<CaptureRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CaptureRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CaptureRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'source',
  };
}
