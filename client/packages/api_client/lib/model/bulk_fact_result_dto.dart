//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BulkFactResultDto {
  /// Returns a new [BulkFactResultDto] instance.
  BulkFactResultDto({
    this.code,
    this.detail,
    required this.id,
    this.limitTokens,
    required this.success,
    this.usedTokens,
  });

  /// Machine code when this item failed.
  String? code;

  /// Detail when this item failed.
  String? detail;

  /// Requested fact id.
  String id;

  /// Hard Tier-1 limit on `memory_core_budget` failure.
  int? limitTokens;

  /// Whether the action succeeded for this id.
  bool success;

  /// Attempted token count on `memory_core_budget` failure.
  int? usedTokens;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BulkFactResultDto &&
          other.code == code &&
          other.detail == detail &&
          other.id == id &&
          other.limitTokens == limitTokens &&
          other.success == success &&
          other.usedTokens == usedTokens;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code == null ? 0 : code!.hashCode) +
      (detail == null ? 0 : detail!.hashCode) +
      (id.hashCode) +
      (limitTokens == null ? 0 : limitTokens!.hashCode) +
      (success.hashCode) +
      (usedTokens == null ? 0 : usedTokens!.hashCode);

  @override
  String toString() =>
      'BulkFactResultDto[code=$code, detail=$detail, id=$id, limitTokens=$limitTokens, success=$success, usedTokens=$usedTokens]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.code != null) {
      json[r'code'] = this.code;
    } else {
      json[r'code'] = null;
    }
    if (this.detail != null) {
      json[r'detail'] = this.detail;
    } else {
      json[r'detail'] = null;
    }
    json[r'id'] = this.id;
    if (this.limitTokens != null) {
      json[r'limit_tokens'] = this.limitTokens;
    } else {
      json[r'limit_tokens'] = null;
    }
    json[r'success'] = this.success;
    if (this.usedTokens != null) {
      json[r'used_tokens'] = this.usedTokens;
    } else {
      json[r'used_tokens'] = null;
    }
    return json;
  }

  /// Returns a new [BulkFactResultDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BulkFactResultDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BulkFactResultDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BulkFactResultDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BulkFactResultDto(
        code: mapValueOfType<String>(json, r'code'),
        detail: mapValueOfType<String>(json, r'detail'),
        id: mapValueOfType<String>(json, r'id')!,
        limitTokens: mapValueOfType<int>(json, r'limit_tokens'),
        success: mapValueOfType<bool>(json, r'success')!,
        usedTokens: mapValueOfType<int>(json, r'used_tokens'),
      );
    }
    return null;
  }

  static List<BulkFactResultDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BulkFactResultDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BulkFactResultDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BulkFactResultDto> mapFromJson(dynamic json) {
    final map = <String, BulkFactResultDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BulkFactResultDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BulkFactResultDto-objects as value to a dart map
  static Map<String, List<BulkFactResultDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BulkFactResultDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BulkFactResultDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'success',
  };
}
