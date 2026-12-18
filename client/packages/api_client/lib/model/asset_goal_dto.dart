//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssetGoalDto {
  /// Returns a new [AssetGoalDto] instance.
  AssetGoalDto({
    required this.createdAt,
    this.guardrailReport,
    required this.id,
    this.safeToBuyDate,
    this.safeToBuyVerdict,
    this.targetMedianPrice,
    required this.targetTitle,
    this.tradeInAssetId,
    required this.updatedAt,
  });

  /// Creation instant.
  DateTime createdAt;

  /// Structured guardrail report.
  GuardrailReportDto? guardrailReport;

  /// Goal id.
  String id;

  /// ISO safe-to-buy date when projected.
  String? safeToBuyDate;

  /// `READY` or `BLOCKED_OVEREXTENDED`.
  String? safeToBuyVerdict;

  /// Target median price.
  String? targetMedianPrice;

  /// Target title.
  String targetTitle;

  /// Trade-in asset id.
  String? tradeInAssetId;

  /// Last update instant.
  DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssetGoalDto &&
          other.createdAt == createdAt &&
          other.guardrailReport == guardrailReport &&
          other.id == id &&
          other.safeToBuyDate == safeToBuyDate &&
          other.safeToBuyVerdict == safeToBuyVerdict &&
          other.targetMedianPrice == targetMedianPrice &&
          other.targetTitle == targetTitle &&
          other.tradeInAssetId == tradeInAssetId &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (guardrailReport == null ? 0 : guardrailReport!.hashCode) +
      (id.hashCode) +
      (safeToBuyDate == null ? 0 : safeToBuyDate!.hashCode) +
      (safeToBuyVerdict == null ? 0 : safeToBuyVerdict!.hashCode) +
      (targetMedianPrice == null ? 0 : targetMedianPrice!.hashCode) +
      (targetTitle.hashCode) +
      (tradeInAssetId == null ? 0 : tradeInAssetId!.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'AssetGoalDto[createdAt=$createdAt, guardrailReport=$guardrailReport, id=$id, safeToBuyDate=$safeToBuyDate, safeToBuyVerdict=$safeToBuyVerdict, targetMedianPrice=$targetMedianPrice, targetTitle=$targetTitle, tradeInAssetId=$tradeInAssetId, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.guardrailReport != null) {
      json[r'guardrail_report'] = this.guardrailReport;
    } else {
      json[r'guardrail_report'] = null;
    }
    json[r'id'] = this.id;
    if (this.safeToBuyDate != null) {
      json[r'safe_to_buy_date'] = this.safeToBuyDate;
    } else {
      json[r'safe_to_buy_date'] = null;
    }
    if (this.safeToBuyVerdict != null) {
      json[r'safe_to_buy_verdict'] = this.safeToBuyVerdict;
    } else {
      json[r'safe_to_buy_verdict'] = null;
    }
    if (this.targetMedianPrice != null) {
      json[r'target_median_price'] = this.targetMedianPrice;
    } else {
      json[r'target_median_price'] = null;
    }
    json[r'target_title'] = this.targetTitle;
    if (this.tradeInAssetId != null) {
      json[r'trade_in_asset_id'] = this.tradeInAssetId;
    } else {
      json[r'trade_in_asset_id'] = null;
    }
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [AssetGoalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssetGoalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AssetGoalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AssetGoalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AssetGoalDto(
        createdAt: mapDateTime(json, r'created_at', r'')!,
        guardrailReport: GuardrailReportDto.fromJson(json[r'guardrail_report']),
        id: mapValueOfType<String>(json, r'id')!,
        safeToBuyDate: mapValueOfType<String>(json, r'safe_to_buy_date'),
        safeToBuyVerdict: mapValueOfType<String>(json, r'safe_to_buy_verdict'),
        targetMedianPrice: mapValueOfType<String>(json, r'target_median_price'),
        targetTitle: mapValueOfType<String>(json, r'target_title')!,
        tradeInAssetId: mapValueOfType<String>(json, r'trade_in_asset_id'),
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
      );
    }
    return null;
  }

  static List<AssetGoalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AssetGoalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssetGoalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssetGoalDto> mapFromJson(dynamic json) {
    final map = <String, AssetGoalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssetGoalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssetGoalDto-objects as value to a dart map
  static Map<String, List<AssetGoalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AssetGoalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssetGoalDto.listFromJson(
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
    'id',
    'target_title',
    'updated_at',
  };
}
