//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AccountSummaryDto {
  /// Returns a new [AccountSummaryDto] instance.
  AccountSummaryDto({
    required this.createdAt,
    this.displayName,
    required this.email,
    this.latestExport,
    required this.locale,
    required this.plan,
    required this.timezone,
  });

  /// ISO-8601 account creation timestamp.
  String createdAt;

  /// Optional display name.
  String? displayName;

  /// Login email.
  String email;

  /// Latest ready export metadata, when one exists.
  ExportJobSummaryDto? latestExport;

  /// UI locale.
  String locale;

  /// Subscription plan (`free`).
  String plan;

  /// IANA timezone.
  String timezone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountSummaryDto &&
          other.createdAt == createdAt &&
          other.displayName == displayName &&
          other.email == email &&
          other.latestExport == latestExport &&
          other.locale == locale &&
          other.plan == plan &&
          other.timezone == timezone;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (displayName == null ? 0 : displayName!.hashCode) +
      (email.hashCode) +
      (latestExport == null ? 0 : latestExport!.hashCode) +
      (locale.hashCode) +
      (plan.hashCode) +
      (timezone.hashCode);

  @override
  String toString() =>
      'AccountSummaryDto[createdAt=$createdAt, displayName=$displayName, email=$email, latestExport=$latestExport, locale=$locale, plan=$plan, timezone=$timezone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt;
    if (this.displayName != null) {
      json[r'display_name'] = this.displayName;
    } else {
      json[r'display_name'] = null;
    }
    json[r'email'] = this.email;
    if (this.latestExport != null) {
      json[r'latest_export'] = this.latestExport;
    } else {
      json[r'latest_export'] = null;
    }
    json[r'locale'] = this.locale;
    json[r'plan'] = this.plan;
    json[r'timezone'] = this.timezone;
    return json;
  }

  /// Returns a new [AccountSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AccountSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AccountSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AccountSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AccountSummaryDto(
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        displayName: mapValueOfType<String>(json, r'display_name'),
        email: mapValueOfType<String>(json, r'email')!,
        latestExport: ExportJobSummaryDto.fromJson(json[r'latest_export']),
        locale: mapValueOfType<String>(json, r'locale')!,
        plan: mapValueOfType<String>(json, r'plan')!,
        timezone: mapValueOfType<String>(json, r'timezone')!,
      );
    }
    return null;
  }

  static List<AccountSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AccountSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AccountSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AccountSummaryDto> mapFromJson(dynamic json) {
    final map = <String, AccountSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AccountSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AccountSummaryDto-objects as value to a dart map
  static Map<String, List<AccountSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AccountSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AccountSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'email',
    'locale',
    'plan',
    'timezone',
  };
}
