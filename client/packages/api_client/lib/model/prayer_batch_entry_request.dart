//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerBatchEntryRequest {
  /// Returns a new [PrayerBatchEntryRequest] instance.
  PrayerBatchEntryRequest({
    this.clientEventId,
    required this.date,
    required this.prayerName,
    required this.status,
  });

  /// Optional producer-generated dedup key; when omitted the entry is a deterministic per-day upsert.
  String? clientEventId;

  /// Calendar day `YYYY-MM-DD`.
  String date;

  /// fajr | dhuhr | asr | maghrib | isha.
  String prayerName;

  /// congregation | ontime | late | missed.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerBatchEntryRequest &&
          other.clientEventId == clientEventId &&
          other.date == date &&
          other.prayerName == prayerName &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientEventId == null ? 0 : clientEventId!.hashCode) +
      (date.hashCode) +
      (prayerName.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'PrayerBatchEntryRequest[clientEventId=$clientEventId, date=$date, prayerName=$prayerName, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.clientEventId != null) {
      json[r'client_event_id'] = this.clientEventId;
    } else {
      json[r'client_event_id'] = null;
    }
    json[r'date'] = this.date;
    json[r'prayer_name'] = this.prayerName;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [PrayerBatchEntryRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerBatchEntryRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerBatchEntryRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerBatchEntryRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerBatchEntryRequest(
        clientEventId: mapValueOfType<String>(json, r'client_event_id'),
        date: mapValueOfType<String>(json, r'date')!,
        prayerName: mapValueOfType<String>(json, r'prayer_name')!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<PrayerBatchEntryRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerBatchEntryRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerBatchEntryRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerBatchEntryRequest> mapFromJson(dynamic json) {
    final map = <String, PrayerBatchEntryRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerBatchEntryRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerBatchEntryRequest-objects as value to a dart map
  static Map<String, List<PrayerBatchEntryRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerBatchEntryRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerBatchEntryRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'prayer_name',
    'status',
  };
}
