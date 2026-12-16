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
    this.freeOption,
    this.ownedHits = const [],
    this.paidOption,
    required this.queryTopic,
    required this.recommendationId,
    this.subscriptionHits = const [],
    required this.tierResolved,
  });

  /// Module 4 remaining budget when Tier 4 ran.
  BudgetDto? budget;

  /// Budget verdict when Tier 4 ran.
  bool? budgetOk;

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

  /// Tier-2 included-course hits.
  List<CatalogHitDto> subscriptionHits;

  /// Resolved tier wire string.
  String tierResolved;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcquireResearchResponse &&
          other.budget == budget &&
          other.budgetOk == budgetOk &&
          other.freeOption == freeOption &&
          _deepEquality.equals(other.ownedHits, ownedHits) &&
          other.paidOption == paidOption &&
          other.queryTopic == queryTopic &&
          other.recommendationId == recommendationId &&
          _deepEquality.equals(other.subscriptionHits, subscriptionHits) &&
          other.tierResolved == tierResolved;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (budget == null ? 0 : budget!.hashCode) +
      (budgetOk == null ? 0 : budgetOk!.hashCode) +
      (freeOption == null ? 0 : freeOption!.hashCode) +
      (ownedHits.hashCode) +
      (paidOption == null ? 0 : paidOption!.hashCode) +
      (queryTopic.hashCode) +
      (recommendationId.hashCode) +
      (subscriptionHits.hashCode) +
      (tierResolved.hashCode);

  @override
  String toString() =>
      'AcquireResearchResponse[budget=$budget, budgetOk=$budgetOk, freeOption=$freeOption, ownedHits=$ownedHits, paidOption=$paidOption, queryTopic=$queryTopic, recommendationId=$recommendationId, subscriptionHits=$subscriptionHits, tierResolved=$tierResolved]';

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
    json[r'subscription_hits'] = this.subscriptionHits;
    json[r'tier_resolved'] = this.tierResolved;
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
        freeOption: SearchHitDto.fromJson(json[r'free_option']),
        ownedHits: OwnedHitDto.listFromJson(json[r'owned_hits']),
        paidOption: PaidOptionDto.fromJson(json[r'paid_option']),
        queryTopic: mapValueOfType<String>(json, r'query_topic')!,
        recommendationId: mapValueOfType<String>(json, r'recommendation_id')!,
        subscriptionHits:
            CatalogHitDto.listFromJson(json[r'subscription_hits']),
        tierResolved: mapValueOfType<String>(json, r'tier_resolved')!,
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
    'owned_hits',
    'query_topic',
    'recommendation_id',
    'subscription_hits',
    'tier_resolved',
  };
}
