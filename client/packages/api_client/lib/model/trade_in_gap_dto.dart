//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TradeInGapDto {
  /// Returns a new [TradeInGapDto] instance.
  TradeInGapDto({
    required this.bufferAmount,
    required this.bufferPct,
    required this.currentResaleValue,
    required this.gapBeforeBuffer,
    required this.netCashGap,
    required this.targetMedianPrice,
  });

  /// 6% transfer/registration buffer.
  String bufferAmount;

  /// Buffer percentage used.
  String bufferPct;

  /// Current asset resale value.
  String currentResaleValue;

  /// Raw gap before buffer.
  String gapBeforeBuffer;

  /// Net cash gap including buffer.
  String netCashGap;

  /// Target median price.
  String targetMedianPrice;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TradeInGapDto &&
          other.bufferAmount == bufferAmount &&
          other.bufferPct == bufferPct &&
          other.currentResaleValue == currentResaleValue &&
          other.gapBeforeBuffer == gapBeforeBuffer &&
          other.netCashGap == netCashGap &&
          other.targetMedianPrice == targetMedianPrice;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bufferAmount.hashCode) +
      (bufferPct.hashCode) +
      (currentResaleValue.hashCode) +
      (gapBeforeBuffer.hashCode) +
      (netCashGap.hashCode) +
      (targetMedianPrice.hashCode);

  @override
  String toString() =>
      'TradeInGapDto[bufferAmount=$bufferAmount, bufferPct=$bufferPct, currentResaleValue=$currentResaleValue, gapBeforeBuffer=$gapBeforeBuffer, netCashGap=$netCashGap, targetMedianPrice=$targetMedianPrice]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'buffer_amount'] = this.bufferAmount;
    json[r'buffer_pct'] = this.bufferPct;
    json[r'current_resale_value'] = this.currentResaleValue;
    json[r'gap_before_buffer'] = this.gapBeforeBuffer;
    json[r'net_cash_gap'] = this.netCashGap;
    json[r'target_median_price'] = this.targetMedianPrice;
    return json;
  }

  /// Returns a new [TradeInGapDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TradeInGapDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TradeInGapDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TradeInGapDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TradeInGapDto(
        bufferAmount: mapValueOfType<String>(json, r'buffer_amount')!,
        bufferPct: mapValueOfType<String>(json, r'buffer_pct')!,
        currentResaleValue:
            mapValueOfType<String>(json, r'current_resale_value')!,
        gapBeforeBuffer: mapValueOfType<String>(json, r'gap_before_buffer')!,
        netCashGap: mapValueOfType<String>(json, r'net_cash_gap')!,
        targetMedianPrice:
            mapValueOfType<String>(json, r'target_median_price')!,
      );
    }
    return null;
  }

  static List<TradeInGapDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TradeInGapDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TradeInGapDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TradeInGapDto> mapFromJson(dynamic json) {
    final map = <String, TradeInGapDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TradeInGapDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TradeInGapDto-objects as value to a dart map
  static Map<String, List<TradeInGapDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TradeInGapDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TradeInGapDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'buffer_amount',
    'buffer_pct',
    'current_resale_value',
    'gap_before_buffer',
    'net_cash_gap',
    'target_median_price',
  };
}
