//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerSummaryResponse {
  /// Returns a new [PrayerSummaryResponse] instance.
  PrayerSummaryResponse({
    this.days = const [],
    required this.from,
    required this.missed,
    required this.missedTotal,
    required this.pendingTotal,
    required this.performed,
    required this.performedTotal,
    this.prayers = const [],
    required this.to,
    required this.totalLogs,
  });

  /// Per-day states, oldest first.
  List<PrayerDayResponse> days;

  /// First day of the window.
  DateTime from;

  /// Per-day prayer states logged as missed (latest log per day wins).
  ///
  /// Minimum value: 0
  int missed;

  /// Total missed logs in the range.
  ///
  /// Minimum value: 0
  int missedTotal;

  /// Total unlogged slots in the range.
  ///
  /// Minimum value: 0
  int pendingTotal;

  /// Per-day prayer states logged as performed (latest log per day wins).
  ///
  /// Minimum value: 0
  int performed;

  /// Total performed logs in the range.
  ///
  /// Minimum value: 0
  int performedTotal;

  /// Canonical-order per-prayer breakdown (all five prayers).
  List<PrayerSummaryEntryDto> prayers;

  /// Last day of the window (inclusive).
  DateTime to;

  /// Raw prayer log rows in the window.
  ///
  /// Minimum value: 0
  int totalLogs;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerSummaryResponse &&
          _deepEquality.equals(other.days, days) &&
          other.from == from &&
          other.missed == missed &&
          other.missedTotal == missedTotal &&
          other.pendingTotal == pendingTotal &&
          other.performed == performed &&
          other.performedTotal == performedTotal &&
          _deepEquality.equals(other.prayers, prayers) &&
          other.to == to &&
          other.totalLogs == totalLogs;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (days.hashCode) +
      (from.hashCode) +
      (missed.hashCode) +
      (missedTotal.hashCode) +
      (pendingTotal.hashCode) +
      (performed.hashCode) +
      (performedTotal.hashCode) +
      (prayers.hashCode) +
      (to.hashCode) +
      (totalLogs.hashCode);

  @override
  String toString() =>
      'PrayerSummaryResponse[days=$days, from=$from, missed=$missed, missedTotal=$missedTotal, pendingTotal=$pendingTotal, performed=$performed, performedTotal=$performedTotal, prayers=$prayers, to=$to, totalLogs=$totalLogs]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'days'] = this.days;
    json[r'from'] = _dateFormatter.format(this.from.toUtc());
    json[r'missed'] = this.missed;
    json[r'missed_total'] = this.missedTotal;
    json[r'pending_total'] = this.pendingTotal;
    json[r'performed'] = this.performed;
    json[r'performed_total'] = this.performedTotal;
    json[r'prayers'] = this.prayers;
    json[r'to'] = _dateFormatter.format(this.to.toUtc());
    json[r'total_logs'] = this.totalLogs;
    return json;
  }

  /// Returns a new [PrayerSummaryResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerSummaryResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerSummaryResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerSummaryResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerSummaryResponse(
        days: PrayerDayResponse.listFromJson(json[r'days']),
        from: mapDateTime(json, r'from', r'')!,
        missed: mapValueOfType<int>(json, r'missed')!,
        missedTotal: mapValueOfType<int>(json, r'missed_total')!,
        pendingTotal: mapValueOfType<int>(json, r'pending_total')!,
        performed: mapValueOfType<int>(json, r'performed')!,
        performedTotal: mapValueOfType<int>(json, r'performed_total')!,
        prayers: PrayerSummaryEntryDto.listFromJson(json[r'prayers']),
        to: mapDateTime(json, r'to', r'')!,
        totalLogs: mapValueOfType<int>(json, r'total_logs')!,
      );
    }
    return null;
  }

  static List<PrayerSummaryResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerSummaryResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerSummaryResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerSummaryResponse> mapFromJson(dynamic json) {
    final map = <String, PrayerSummaryResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerSummaryResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerSummaryResponse-objects as value to a dart map
  static Map<String, List<PrayerSummaryResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerSummaryResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerSummaryResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days',
    'from',
    'missed',
    'missed_total',
    'pending_total',
    'performed',
    'performed_total',
    'prayers',
    'to',
    'total_logs',
  };
}
