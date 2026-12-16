/// Domain views, enums and pure helpers for the Knowledge Library feature
/// (TASK-402B; Doc 03 Module 5, Doc 07 §6.3).
///
/// Views keep the encrypted cache JSON round-trip in one place (same pattern
/// as the Deen & Relations models, TASK-401); DTO mapping lives in the
/// gateway so the domain never imports the generated `api_client`.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:meta/meta.dart';

/// Resource kinds Module 5 catalogs (Doc 03 §5.2-1; backend
/// `domain/src/knowledge/item.rs` wire strings).
enum KnowledgeItemType {
  /// Physical or digital book.
  book('book'),

  /// Purchased or included course.
  course('course'),

  /// Saved video/audio playlist.
  playlist('playlist'),

  /// Saved article or paper.
  article('article'),

  /// Verified skill.
  skill('skill');

  const KnowledgeItemType(this.wireValue);

  /// Wire string accepted by `GET/POST /knowledge/items`.
  final String wireValue;

  /// Parses the wire string, or null when unknown.
  static KnowledgeItemType? tryParse(String raw) {
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// Subscription billing cadence (backend `domain/src/knowledge/subscription.rs`).
enum BillingCycle {
  /// Billed every week.
  weekly('weekly', 52),

  /// Billed every month.
  monthly('monthly', 12),

  /// Billed every quarter.
  quarterly('quarterly', 4),

  /// Billed every year.
  yearly('yearly', 1);

  const BillingCycle(this.wireValue, this.renewalsPerYear);

  /// Wire string accepted by `POST /knowledge/subscriptions`.
  final String wireValue;

  /// Renewals per year used by the annual-savings math.
  final int renewalsPerYear;

  /// Parses the wire string, or null when unknown.
  static BillingCycle? tryParse(String raw) {
    for (final value in values) {
      if (value.wireValue == raw.trim().toLowerCase()) return value;
    }
    return null;
  }
}

/// Conversion targets accepted by `POST /knowledge/experiments`
/// (`interface/src/knowledge/dto.rs`: `seven_day_experiment`, `micro_habit`
/// or `clickup_task`).
enum ConvertTarget {
  /// Doc 03 §5.2-16 (A) 7-day behavioral experiment.
  sevenDayExperiment('seven_day_experiment'),

  /// Doc 03 §5.2-17 (B) capacity-capped micro-habit.
  microHabit('micro_habit'),

  /// Doc 03 §5.2-18 (C) private ClickUp task.
  clickUpTask('clickup_task');

  const ConvertTarget(this.wireValue);

  /// Wire string sent as `target`.
  final String wireValue;

  /// Parses the wire string, or null when unknown.
  static ConvertTarget? tryParse(String raw) {
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// The four tiers of the Value-First Acquisition Waterfall (Doc 03 §5.2-10 to
/// 13; backend `domain/src/knowledge/waterfall.rs` wire strings).
enum KnowledgeTier {
  /// Tier 1 — owned inventory.
  tier1Owned('tier_1_owned'),

  /// Tier 2 — active subscription included courses (0 EGP extra cost).
  tier2ActiveSubscription('tier_2_active_subscription'),

  /// Tier 3 — high-quality free alternative web search.
  tier3FreeAlternatives('tier_3_free_alternatives'),

  /// Tier 4 — cheapest quality regional paid option.
  tier4CheapestPaid('tier_4_cheapest_paid');

  const KnowledgeTier(this.wireValue);

  /// Wire string stored in `acquisition_recommendations.tier_resolved`.
  final String wireValue;

  /// Parses the wire string, or null when unknown.
  static KnowledgeTier? tryParse(String raw) {
    for (final value in values) {
      if (value.wireValue == raw.trim()) return value;
    }
    return null;
  }
}

/// The three clean sub-tabs of the Knowledge Library (Doc 07 §6.3-43).
enum KnowledgeTab {
  /// Owned books, courses and skills ranked by Goal Relevance Score.
  owned,

  /// Active subscriptions synced from Finance with usage and renewal audit.
  activeSubscriptions,

  /// Interactive 4-Tier Acquisition ROI search.
  valueSearch,
}

/// Display-only reference minutes for the 30-day usage meter (a fully
/// utilised learning subscription ring reads 100 % at 240 min / 30 days).
/// The backend's near-zero audit threshold lives in `knowledge_audit.dart`.
const int usageMeterReferenceMinutes = 240;

/// 0–100 percentage for the 30-day usage meter of [usageMinutes30d].
double usageMeterPercent(String? usageMinutes30d) {
  final minutes =
      KnowledgeAmount.tryParse(usageMinutes30d) ?? KnowledgeAmount.zero;
  if (!minutes.isPositive) return 0;
  final reference = KnowledgeAmount.fromInt(usageMeterReferenceMinutes);
  final percent = minutes.scaled.toDouble() / reference.scaled.toDouble() * 100;
  return percent.clamp(0, 100).toDouble();
}

/// One owned resource on the Knowledge Library shelf.
@immutable
class KnowledgeItemView {
  /// Creates an owned resource view.
  const KnowledgeItemView({
    required this.id,
    required this.title,
    required this.itemType,
    required this.topics,
    required this.progressPct,
    required this.goalRelevanceScore,
    required this.primaryCategoryId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Restores a cached view.
  factory KnowledgeItemView.fromJson(Map<String, Object?> json) =>
      KnowledgeItemView(
        id: (json['id'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        itemType:
            KnowledgeItemType.tryParse((json['item_type'] as String?) ?? '') ??
            KnowledgeItemType.book,
        topics: [
          for (final topic in (json['topics'] as List?) ?? const [])
            if (topic is String) topic,
        ],
        progressPct: (json['progress_pct'] as String?) ?? '0',
        goalRelevanceScore: json['goal_relevance_score'] as String?,
        primaryCategoryId: json['primary_category_id'] as String?,
        createdAt: (json['created_at'] as String?) ?? '',
        updatedAt: (json['updated_at'] as String?) ?? '',
      );

  /// Primary key.
  final String id;

  /// Resource title.
  final String title;

  /// Resource kind.
  final KnowledgeItemType itemType;

  /// Topic tags.
  final List<String> topics;

  /// Completion percentage decimal string (0–100).
  final String progressPct;

  /// Goal Relevance Score decimal string (0.1–1.0), null before first score.
  final String? goalRelevanceScore;

  /// Optional taxonomy category id.
  final String? primaryCategoryId;

  /// RFC 3339 creation instant.
  final String createdAt;

  /// RFC 3339 update instant.
  final String updatedAt;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'item_type': itemType.wireValue,
    'topics': topics,
    'progress_pct': progressPct,
    if (goalRelevanceScore != null) 'goal_relevance_score': goalRelevanceScore,
    if (primaryCategoryId != null) 'primary_category_id': primaryCategoryId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

/// One active subscription summary with its indexed included-course count.
@immutable
class KnowledgeSubscriptionView {
  /// Creates a subscription view.
  const KnowledgeSubscriptionView({
    required this.id,
    required this.providerName,
    required this.billingCycle,
    required this.cost,
    required this.currency,
    required this.active,
    required this.last30dUsageMin,
    required this.nextRenewalDate,
    required this.catalogItemCount,
  });

  /// Restores a cached view.
  factory KnowledgeSubscriptionView.fromJson(Map<String, Object?> json) =>
      KnowledgeSubscriptionView(
        id: (json['id'] as String?) ?? '',
        providerName: (json['provider_name'] as String?) ?? '',
        billingCycle:
            BillingCycle.tryParse((json['billing_cycle'] as String?) ?? '') ??
            BillingCycle.monthly,
        cost: (json['cost'] as String?) ?? '0',
        currency: (json['currency'] as String?) ?? 'EGP',
        active: (json['active'] as bool?) ?? true,
        last30dUsageMin: json['last_30d_usage_min'] as String?,
        nextRenewalDate: json['next_renewal_date'] as String?,
        catalogItemCount: (json['catalog_items'] as int?) ?? 0,
      );

  /// Primary key.
  final String id;

  /// Platform name (e.g. Coursera, almentor.net).
  final String providerName;

  /// Billing cadence.
  final BillingCycle billingCycle;

  /// Cost per cycle decimal string.
  final String cost;

  /// ISO-4217 currency code.
  final String currency;

  /// Whether the subscription is active.
  final bool active;

  /// Minutes used over the past 30 days, null when telemetry is absent.
  final String? last30dUsageMin;

  /// Next renewal date `YYYY-MM-DD`, null when unknown.
  final String? nextRenewalDate;

  /// Count of indexed included courses for this subscription.
  final int catalogItemCount;

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'provider_name': providerName,
    'billing_cycle': billingCycle.wireValue,
    'cost': cost,
    'currency': currency,
    'active': active,
    if (last30dUsageMin != null) 'last_30d_usage_min': last30dUsageMin,
    if (nextRenewalDate != null) 'next_renewal_date': nextRenewalDate,
    'catalog_items': catalogItemCount,
  };
}

/// One extracted experiment (Doc 01 §5-21.4 "Extracted Experiments").
@immutable
class KnowledgeExperimentView {
  /// Creates an experiment view.
  const KnowledgeExperimentView({
    required this.id,
    required this.knowledgeItemId,
    required this.experimentType,
    required this.status,
    required this.linkedEntityId,
  });

  /// Restores a cached view.
  factory KnowledgeExperimentView.fromJson(Map<String, Object?> json) =>
      KnowledgeExperimentView(
        id: (json['id'] as String?) ?? '',
        knowledgeItemId: (json['knowledge_item_id'] as String?) ?? '',
        experimentType: (json['experiment_type'] as String?) ?? '',
        status: (json['status'] as String?) ?? '',
        linkedEntityId: json['linked_entity_id'] as String?,
      );

  /// Primary key.
  final String id;

  /// Source owned resource id.
  final String knowledgeItemId;

  /// Conversion target wire string.
  final String experimentType;

  /// Row status.
  final String status;

  /// Linked habit/task id when created.
  final String? linkedEntityId;

  /// Parsed conversion target, or null when unknown.
  ConvertTarget? get target => ConvertTarget.tryParse(experimentType);

  /// Serializes for the encrypted cache.
  Map<String, Object?> toJson() => {
    'id': id,
    'knowledge_item_id': knowledgeItemId,
    'experiment_type': experimentType,
    'status': status,
    if (linkedEntityId != null) 'linked_entity_id': linkedEntityId,
  };
}

/// One included course in a subscription's indexed catalog.
@immutable
class CatalogCourseView {
  /// Creates a catalog course view.
  const CatalogCourseView({
    required this.id,
    required this.courseTitle,
    required this.topics,
    required this.url,
  });

  /// Primary key.
  final String id;

  /// Included course title.
  final String courseTitle;

  /// Topic tags.
  final List<String> topics;

  /// Course URL when indexed.
  final String? url;
}

/// One Tier-1 owned hit from the acquisition waterfall.
@immutable
class OwnedHitView {
  /// Creates an owned hit view.
  const OwnedHitView({required this.item, required this.snippet});

  /// Matched owned resource.
  final KnowledgeItemView item;

  /// Best chunk snippet when available.
  final String? snippet;
}

/// One Tier-2 included-course hit from the acquisition waterfall.
@immutable
class CatalogHitView {
  /// Creates a Tier-2 catalog hit view.
  const CatalogHitView({
    required this.providerName,
    required this.cost,
    required this.currency,
    required this.courseTitle,
    required this.topics,
    required this.url,
  });

  /// Subscription provider.
  final String providerName;

  /// Subscription per-cycle cost decimal string.
  final String cost;

  /// Currency.
  final String currency;

  /// Included course title.
  final String courseTitle;

  /// Topic tags.
  final List<String> topics;

  /// Course URL when indexed.
  final String? url;
}

/// Tier-3 best free alternative.
@immutable
class FreeOptionView {
  /// Creates a free-option view.
  const FreeOptionView({
    required this.title,
    required this.url,
    required this.snippet,
  });

  /// Result title.
  final String title;

  /// Result URL.
  final String url;

  /// Result snippet.
  final String snippet;
}

/// Tier-4 best-price paid option.
@immutable
class PaidOptionView {
  /// Creates a paid-option view.
  const PaidOptionView({
    required this.title,
    required this.url,
    required this.price,
    required this.snippet,
  });

  /// Result title.
  final String title;

  /// Result URL.
  final String url;

  /// Exact price label when the snippet names one.
  final String? price;

  /// Result snippet.
  final String snippet;
}

/// The 4-Tier Acquisition ROI Card payload of `POST /knowledge/acquire-research`.
@immutable
class AcquisitionRoiView {
  /// Creates an ROI view.
  const AcquisitionRoiView({
    required this.queryTopic,
    required this.recommendationId,
    required this.tierResolved,
    required this.ownedHits,
    required this.subscriptionHits,
    required this.freeOption,
    required this.paidOption,
    required this.budgetRemaining,
    required this.budgetCurrency,
    required this.budgetOk,
  });

  /// Query topic as asked.
  final String queryTopic;

  /// Persisted recommendation id.
  final String recommendationId;

  /// Resolved tier wire string.
  final String tierResolved;

  /// Tier-1 owned hits.
  final List<OwnedHitView> ownedHits;

  /// Tier-2 included-course hits.
  final List<CatalogHitView> subscriptionHits;

  /// Tier-3 best free alternative.
  final FreeOptionView? freeOption;

  /// Tier-4 paid option (never present when Tiers 1–2 resolved).
  final PaidOptionView? paidOption;

  /// Module 4 remaining budget decimal string when Tier 4 ran.
  final String? budgetRemaining;

  /// ISO-4217 code of the remaining budget.
  final String? budgetCurrency;

  /// Budget verdict when Tier 4 ran.
  final bool? budgetOk;

  /// Parsed resolved tier, or null when unknown.
  KnowledgeTier? get resolvedTier => KnowledgeTier.tryParse(tierResolved);
}

/// The result of `POST /knowledge/experiments`.
@immutable
class ConversionResultView {
  /// Creates a conversion result view.
  const ConversionResultView({required this.experiment, this.linkedEntityId});

  /// Persisted experiment.
  final KnowledgeExperimentView experiment;

  /// Linked habit/task id when created.
  final String? linkedEntityId;
}

/// Orders owned resources by Goal Relevance Score descending, unscored last,
/// then most recently updated first, then title and id for determinism
/// (Doc 07 §6.3-44 "sorted by Goal Relevance Score").
List<KnowledgeItemView> sortByGoalRelevance(
  Iterable<KnowledgeItemView> items,
) {
  final sorted = [...items]
    ..sort((a, b) {
      final scoreA = KnowledgeAmount.tryParse(a.goalRelevanceScore);
      final scoreB = KnowledgeAmount.tryParse(b.goalRelevanceScore);
      if (scoreA == null && scoreB != null) return 1;
      if (scoreA != null && scoreB == null) return -1;
      if (scoreA != null && scoreB != null) {
        final byScore = scoreB.compareTo(scoreA);
        if (byScore != 0) return byScore;
      }
      final byUpdated = b.updatedAt.compareTo(a.updatedAt);
      if (byUpdated != 0) return byUpdated;
      final byTitle = a.title.compareTo(b.title);
      if (byTitle != 0) return byTitle;
      return a.id.compareTo(b.id);
    });
  return List.unmodifiable(sorted);
}
