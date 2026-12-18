//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MemoryStatsDto {
  /// Returns a new [MemoryStatsDto] instance.
  MemoryStatsDto({
    required this.coreTokensLimit,
    required this.coreTokensUsed,
    required this.currentCount,
    required this.historicalCount,
    this.lastUpdatedAt,
    this.modalityCounts = const {},
    this.pillarCounts = const {},
    required this.pinnedCount,
    required this.totalFacts,
  });

  /// Hard Tier-1 token limit.
  int coreTokensLimit;

  /// Tokens used by the latest core block.
  int coreTokensUsed;

  /// Live current-truth facts.
  int currentCount;

  /// Live historical facts.
  int historicalCount;

  /// Most recent update across facts and the core block (RFC 3339).
  String? lastUpdatedAt;

  /// Live fact counts grouped by source modality.
  Map<String, int> modalityCounts;

  /// Live fact counts grouped by pillar key.
  Map<String, int> pillarCounts;

  /// Live facts pinned in the latest core block.
  int pinnedCount;

  /// Live non-deleted facts.
  int totalFacts;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemoryStatsDto &&
          other.coreTokensLimit == coreTokensLimit &&
          other.coreTokensUsed == coreTokensUsed &&
          other.currentCount == currentCount &&
          other.historicalCount == historicalCount &&
          other.lastUpdatedAt == lastUpdatedAt &&
          _deepEquality.equals(other.modalityCounts, modalityCounts) &&
          _deepEquality.equals(other.pillarCounts, pillarCounts) &&
          other.pinnedCount == pinnedCount &&
          other.totalFacts == totalFacts;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (coreTokensLimit.hashCode) +
      (coreTokensUsed.hashCode) +
      (currentCount.hashCode) +
      (historicalCount.hashCode) +
      (lastUpdatedAt == null ? 0 : lastUpdatedAt!.hashCode) +
      (modalityCounts.hashCode) +
      (pillarCounts.hashCode) +
      (pinnedCount.hashCode) +
      (totalFacts.hashCode);

  @override
  String toString() =>
      'MemoryStatsDto[coreTokensLimit=$coreTokensLimit, coreTokensUsed=$coreTokensUsed, currentCount=$currentCount, historicalCount=$historicalCount, lastUpdatedAt=$lastUpdatedAt, modalityCounts=$modalityCounts, pillarCounts=$pillarCounts, pinnedCount=$pinnedCount, totalFacts=$totalFacts]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'core_tokens_limit'] = this.coreTokensLimit;
    json[r'core_tokens_used'] = this.coreTokensUsed;
    json[r'current_count'] = this.currentCount;
    json[r'historical_count'] = this.historicalCount;
    if (this.lastUpdatedAt != null) {
      json[r'last_updated_at'] = this.lastUpdatedAt;
    } else {
      json[r'last_updated_at'] = null;
    }
    json[r'modality_counts'] = this.modalityCounts;
    json[r'pillar_counts'] = this.pillarCounts;
    json[r'pinned_count'] = this.pinnedCount;
    json[r'total_facts'] = this.totalFacts;
    return json;
  }

  /// Returns a new [MemoryStatsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MemoryStatsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MemoryStatsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MemoryStatsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MemoryStatsDto(
        coreTokensLimit: mapValueOfType<int>(json, r'core_tokens_limit')!,
        coreTokensUsed: mapValueOfType<int>(json, r'core_tokens_used')!,
        currentCount: mapValueOfType<int>(json, r'current_count')!,
        historicalCount: mapValueOfType<int>(json, r'historical_count')!,
        lastUpdatedAt: mapValueOfType<String>(json, r'last_updated_at'),
        modalityCounts: mapCastOfType<String, int>(json, r'modality_counts')!,
        pillarCounts: mapCastOfType<String, int>(json, r'pillar_counts')!,
        pinnedCount: mapValueOfType<int>(json, r'pinned_count')!,
        totalFacts: mapValueOfType<int>(json, r'total_facts')!,
      );
    }
    return null;
  }

  static List<MemoryStatsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MemoryStatsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MemoryStatsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MemoryStatsDto> mapFromJson(dynamic json) {
    final map = <String, MemoryStatsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MemoryStatsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MemoryStatsDto-objects as value to a dart map
  static Map<String, List<MemoryStatsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MemoryStatsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MemoryStatsDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'core_tokens_limit',
    'core_tokens_used',
    'current_count',
    'historical_count',
    'modality_counts',
    'pillar_counts',
    'pinned_count',
    'total_facts',
  };
}
