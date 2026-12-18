//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcquireResearchResponse {
  /// Returns a new [AcquireResearchResponse] instance.
  AcquireResearchResponse({
    this.budget,
    this.budgetOk,
    this.candidates = const [],
    required this.createdAt,
    this.freeOption,
    this.ownedHits = const [],
    this.paidOption,
    required this.queryTopic,
    required this.recommendationId,
    this.resolutionReason,
    required this.searchDegraded,
    this.skippedTiers = const [],
    required this.status,
    this.subscriptionHits = const [],
    this.tierResolved,
  });

  /// Module 4 remaining budget when Tier 4 ran.
  BudgetDto? budget;

  /// Budget verdict when Tier 4 ran.
  bool? budgetOk;

  /// Top-N web candidates (Tier 3/4 hits).
  List<AcquisitionCandidateDto> candidates;

  /// When the recommendation row was persisted.
  String createdAt;

  /// Tier-3 best free alternative.
  SearchHitDto? freeOption;

  /// Tier-1 owned hits.
  List<OwnedHitDto> ownedHits;

  /// Tier-4 paid option (never present when Tiers 1–2 resolved).
  PaidOptionDto? paidOption;

  /// Query topic as asked.
  String queryTopic;

  /// Persisted recommendation id.
  String recommendationId;

  /// Why the waterfall resolved or returned no results.
  String? resolutionReason;

  /// True when a degraded/fallback search provider answered.
  bool searchDegraded;

  /// Tiers bypassed or evaluated empty.
  List<SkippedTierDto> skippedTiers;

  /// `resolved` or `no_results` (HTTP 200 for both; provider failure stays 503).
  String status;

  /// Tier-2 included-course hits.
  List<CatalogHitDto> subscriptionHits;

  /// Resolved tier wire string; absent for `no_results`.
  String? tierResolved;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcquireResearchResponse &&
          other.budget == budget &&
          other.budgetOk == budgetOk &&
          _deepEquality.equals(other.candidates, candidates) &&
          other.createdAt == createdAt &&
          other.freeOption == freeOption &&
          _deepEquality.equals(other.ownedHits, ownedHits) &&
          other.paidOption == paidOption &&
          other.queryTopic == queryTopic &&
          other.recommendationId == recommendationId &&
          other.resolutionReason == resolutionReason &&
          other.searchDegraded == searchDegraded &&
          _deepEquality.equals(other.skippedTiers, skippedTiers) &&
          other.status == status &&
          _deepEquality.equals(other.subscriptionHits, subscriptionHits) &&
          other.tierResolved == tierResolved;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (budget == null ? 0 : budget!.hashCode) +
      (budgetOk == null ? 0 : budgetOk!.hashCode) +
      (candidates.hashCode) +
      (createdAt.hashCode) +
      (freeOption == null ? 0 : freeOption!.hashCode) +
      (ownedHits.hashCode) +
      (paidOption == null ? 0 : paidOption!.hashCode) +
      (queryTopic.hashCode) +
      (recommendationId.hashCode) +
      (resolutionReason == null ? 0 : resolutionReason!.hashCode) +
      (searchDegraded.hashCode) +
      (skippedTiers.hashCode) +
      (status.hashCode) +
      (subscriptionHits.hashCode) +
      (tierResolved == null ? 0 : tierResolved!.hashCode);

  @override
  String toString() =>
      'AcquireResearchResponse[budget=$budget, budgetOk=$budgetOk, candidates=$candidates, createdAt=$createdAt, freeOption=$freeOption, ownedHits=$ownedHits, paidOption=$paidOption, queryTopic=$queryTopic, recommendationId=$recommendationId, resolutionReason=$resolutionReason, searchDegraded=$searchDegraded, skippedTiers=$skippedTiers, status=$status, subscriptionHits=$subscriptionHits, tierResolved=$tierResolved]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.budget != null) {
      json[r'budget'] = this.budget;
    } else {
      json[r'budget'] = null;
    }
    if (this.budgetOk != null) {
      json[r'budget_ok'] = this.budgetOk;
    } else {
      json[r'budget_ok'] = null;
    }
    json[r'candidates'] = this.candidates;
    json[r'created_at'] = this.createdAt;
    if (this.freeOption != null) {
      json[r'free_option'] = this.freeOption;
    } else {
      json[r'free_option'] = null;
    }
    json[r'owned_hits'] = this.ownedHits;
    if (this.paidOption != null) {
      json[r'paid_option'] = this.paidOption;
    } else {
      json[r'paid_option'] = null;
    }
    json[r'query_topic'] = this.queryTopic;
    json[r'recommendation_id'] = this.recommendationId;
    if (this.resolutionReason != null) {
      json[r'resolution_reason'] = this.resolutionReason;
    } else {
      json[r'resolution_reason'] = null;
    }
    json[r'search_degraded'] = this.searchDegraded;
    json[r'skipped_tiers'] = this.skippedTiers;
    json[r'status'] = this.status;
    json[r'subscription_hits'] = this.subscriptionHits;
    if (this.tierResolved != null) {
      json[r'tier_resolved'] = this.tierResolved;
    } else {
      json[r'tier_resolved'] = null;
    }
    return json;
  }

  /// Returns a new [AcquireResearchResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcquireResearchResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AcquireResearchResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AcquireResearchResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AcquireResearchResponse(
        budget: BudgetDto.fromJson(json[r'budget']),
        budgetOk: mapValueOfType<bool>(json, r'budget_ok'),
        candidates: AcquisitionCandidateDto.listFromJson(json[r'candidates']),
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        freeOption: SearchHitDto.fromJson(json[r'free_option']),
        ownedHits: OwnedHitDto.listFromJson(json[r'owned_hits']),
        paidOption: PaidOptionDto.fromJson(json[r'paid_option']),
        queryTopic: mapValueOfType<String>(json, r'query_topic')!,
        recommendationId: mapValueOfType<String>(json, r'recommendation_id')!,
        resolutionReason: mapValueOfType<String>(json, r'resolution_reason'),
        searchDegraded: mapValueOfType<bool>(json, r'search_degraded')!,
        skippedTiers: SkippedTierDto.listFromJson(json[r'skipped_tiers']),
        status: mapValueOfType<String>(json, r'status')!,
        subscriptionHits:
            CatalogHitDto.listFromJson(json[r'subscription_hits']),
        tierResolved: mapValueOfType<String>(json, r'tier_resolved'),
      );
    }
    return null;
  }

  static List<AcquireResearchResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcquireResearchResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcquireResearchResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcquireResearchResponse> mapFromJson(dynamic json) {
    final map = <String, AcquireResearchResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcquireResearchResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcquireResearchResponse-objects as value to a dart map
  static Map<String, List<AcquireResearchResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcquireResearchResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcquireResearchResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'candidates',
    'created_at',
    'owned_hits',
    'query_topic',
    'recommendation_id',
    'search_degraded',
    'skipped_tiers',
    'status',
    'subscription_hits',
  };
}
