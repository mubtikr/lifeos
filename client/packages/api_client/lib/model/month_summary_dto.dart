//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MonthSummaryDto {
  /// Returns a new [MonthSummaryDto] instance.
  MonthSummaryDto({
    required this.expense,
    required this.income,
    required this.net,
  });

  /// Debits in the reference month.
  String expense;

  /// Credits in the reference month.
  String income;

  /// `income - expense`.
  String net;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthSummaryDto &&
          other.expense == expense &&
          other.income == income &&
          other.net == net;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expense.hashCode) + (income.hashCode) + (net.hashCode);

  @override
  String toString() =>
      'MonthSummaryDto[expense=$expense, income=$income, net=$net]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'expense'] = this.expense;
    json[r'income'] = this.income;
    json[r'net'] = this.net;
    return json;
  }

  /// Returns a new [MonthSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MonthSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MonthSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MonthSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MonthSummaryDto(
        expense: mapValueOfType<String>(json, r'expense')!,
        income: mapValueOfType<String>(json, r'income')!,
        net: mapValueOfType<String>(json, r'net')!,
      );
    }
    return null;
  }

  static List<MonthSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MonthSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MonthSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MonthSummaryDto> mapFromJson(dynamic json) {
    final map = <String, MonthSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MonthSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MonthSummaryDto-objects as value to a dart map
  static Map<String, List<MonthSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MonthSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MonthSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'expense',
    'income',
    'net',
  };
}
