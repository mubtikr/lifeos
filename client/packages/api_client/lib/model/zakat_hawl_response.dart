//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ZakatHawlResponse {
  /// Returns a new [ZakatHawlResponse] instance.
  ZakatHawlResponse({
    required this.anchorDate,
    required this.asOf,
    required this.completionDate,
    required this.daysRemaining,
    required this.hawlComplete,
    required this.netZakatable,
    required this.nisabEgp,
    this.zakatDue,
    required this.zakatRate,
    required this.zakatable,
  });

  /// User-supplied anchor date.
  DateTime anchorDate;

  /// Evaluation date.
  DateTime asOf;

  /// `anchor_date + 354 days`.
  DateTime completionDate;

  /// Days remaining until completion (`0` once complete).
  int daysRemaining;

  /// True when the lunar year has completed.
  bool hawlComplete;

  /// Exact zakatable net total (decimal string).
  String netZakatable;

  /// User-supplied nisab (decimal string).
  String nisabEgp;

  /// Exact 2.5% due when complete and above nisab (decimal string).
  String? zakatDue;

  /// Applied rate (decimal string `0.025`).
  String zakatRate;

  /// Exact asset breakdown.
  ZakatableAssetsDto zakatable;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZakatHawlResponse &&
          other.anchorDate == anchorDate &&
          other.asOf == asOf &&
          other.completionDate == completionDate &&
          other.daysRemaining == daysRemaining &&
          other.hawlComplete == hawlComplete &&
          other.netZakatable == netZakatable &&
          other.nisabEgp == nisabEgp &&
          other.zakatDue == zakatDue &&
          other.zakatRate == zakatRate &&
          other.zakatable == zakatable;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchorDate.hashCode) +
      (asOf.hashCode) +
      (completionDate.hashCode) +
      (daysRemaining.hashCode) +
      (hawlComplete.hashCode) +
      (netZakatable.hashCode) +
      (nisabEgp.hashCode) +
      (zakatDue == null ? 0 : zakatDue!.hashCode) +
      (zakatRate.hashCode) +
      (zakatable.hashCode);

  @override
  String toString() =>
      'ZakatHawlResponse[anchorDate=$anchorDate, asOf=$asOf, completionDate=$completionDate, daysRemaining=$daysRemaining, hawlComplete=$hawlComplete, netZakatable=$netZakatable, nisabEgp=$nisabEgp, zakatDue=$zakatDue, zakatRate=$zakatRate, zakatable=$zakatable]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'anchor_date'] = _dateFormatter.format(this.anchorDate.toUtc());
    json[r'as_of'] = _dateFormatter.format(this.asOf.toUtc());
    json[r'completion_date'] =
        _dateFormatter.format(this.completionDate.toUtc());
    json[r'days_remaining'] = this.daysRemaining;
    json[r'hawl_complete'] = this.hawlComplete;
    json[r'net_zakatable'] = this.netZakatable;
    json[r'nisab_egp'] = this.nisabEgp;
    if (this.zakatDue != null) {
      json[r'zakat_due'] = this.zakatDue;
    } else {
      json[r'zakat_due'] = null;
    }
    json[r'zakat_rate'] = this.zakatRate;
    json[r'zakatable'] = this.zakatable;
    return json;
  }

  /// Returns a new [ZakatHawlResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ZakatHawlResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ZakatHawlResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ZakatHawlResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ZakatHawlResponse(
        anchorDate: mapDateTime(json, r'anchor_date', r'')!,
        asOf: mapDateTime(json, r'as_of', r'')!,
        completionDate: mapDateTime(json, r'completion_date', r'')!,
        daysRemaining: mapValueOfType<int>(json, r'days_remaining')!,
        hawlComplete: mapValueOfType<bool>(json, r'hawl_complete')!,
        netZakatable: mapValueOfType<String>(json, r'net_zakatable')!,
        nisabEgp: mapValueOfType<String>(json, r'nisab_egp')!,
        zakatDue: mapValueOfType<String>(json, r'zakat_due'),
        zakatRate: mapValueOfType<String>(json, r'zakat_rate')!,
        zakatable: ZakatableAssetsDto.fromJson(json[r'zakatable'])!,
      );
    }
    return null;
  }

  static List<ZakatHawlResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ZakatHawlResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ZakatHawlResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ZakatHawlResponse> mapFromJson(dynamic json) {
    final map = <String, ZakatHawlResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ZakatHawlResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ZakatHawlResponse-objects as value to a dart map
  static Map<String, List<ZakatHawlResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ZakatHawlResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ZakatHawlResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'anchor_date',
    'as_of',
    'completion_date',
    'days_remaining',
    'hawl_complete',
    'net_zakatable',
    'nisab_egp',
    'zakat_rate',
    'zakatable',
  };
}
