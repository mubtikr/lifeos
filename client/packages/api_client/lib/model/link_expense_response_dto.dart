//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LinkExpenseResponseDto {
  /// Returns a new [LinkExpenseResponseDto] instance.
  LinkExpenseResponseDto({
    required this.expenseType,
    required this.transactionId,
  });

  /// Persisted expense type.
  String expenseType;

  /// Linked transaction id.
  String transactionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LinkExpenseResponseDto &&
          other.expenseType == expenseType &&
          other.transactionId == transactionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expenseType.hashCode) + (transactionId.hashCode);

  @override
  String toString() =>
      'LinkExpenseResponseDto[expenseType=$expenseType, transactionId=$transactionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'expense_type'] = this.expenseType;
    json[r'transaction_id'] = this.transactionId;
    return json;
  }

  /// Returns a new [LinkExpenseResponseDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LinkExpenseResponseDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LinkExpenseResponseDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LinkExpenseResponseDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LinkExpenseResponseDto(
        expenseType: mapValueOfType<String>(json, r'expense_type')!,
        transactionId: mapValueOfType<String>(json, r'transaction_id')!,
      );
    }
    return null;
  }

  static List<LinkExpenseResponseDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LinkExpenseResponseDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LinkExpenseResponseDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LinkExpenseResponseDto> mapFromJson(dynamic json) {
    final map = <String, LinkExpenseResponseDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LinkExpenseResponseDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LinkExpenseResponseDto-objects as value to a dart map
  static Map<String, List<LinkExpenseResponseDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LinkExpenseResponseDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LinkExpenseResponseDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'expense_type',
    'transaction_id',
  };
}
