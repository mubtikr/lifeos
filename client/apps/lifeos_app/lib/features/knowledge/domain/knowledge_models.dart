/// Domain views, enums and pure helpers for the Knowledge Library feature
/// (TASK-402B; T-P3-02; Doc 03 Module 5, Doc 07 §6.3).
///
/// Views keep the encrypted cache JSON round-trip in one place (same pattern
/// as the Deen & Relations models, TASK-401); DTO mapping lives in the
/// gateway so the domain never imports the generated `api_client`.
///
/// New P3-01 fields are optional with safe defaults so the client keeps
/// working against both the legacy and the extended wire contract.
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

/// Outcome status of `POST /knowledge/acquire-research` (T-P3-01 K3).
enum AcquisitionStatus {
  /// At least one tier produced a usable option.
  resolved('resolved'),

  /// The waterfall ran to completion and found nothing (HTTP 200).
  noResults('no_results');

  const AcquisitionStatus(this.wireValue);

  /// Wire string of the structured `status` field.
  final String wireValue;

  /// Parses the wire string, defaulting to [resolved] for legacy bodies.
  static AcquisitionStatus parse(String? raw) {
    if (raw == null) return AcquisitionStatus.resolved;
    final normalized = raw.trim().toLowerCase();
    for (final value in values) {
      if (value.wireValue == normalized) return value;
    }
    return AcquisitionStatus.resolved;
  }
}

/// Lifecycle of a subscription's included-course catalog indexing (K2).
enum CatalogIndexStatus {
  /// Async research has not finished yet.
  pending('pending'),

  /// Included courses are indexed and browsable.
  indexed('indexed'),

  /// Research attempt failed; the user can refresh later.
  failed('failed'),

  /// Research finished but found no included courses.
  empty('empty');

  const CatalogIndexStatus(this.wireValue);

  /// Wire string of `catalog_status`.
  final String wireValue;

  /// Parses the wire string, or null when absent/unknown.
  static CatalogIndexStatus? tryParse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    for (final value in values) {
      if (value.wireValue == normalized) return value;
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

  /// Interactive 4-Tier Acquisition ROI search ("Before you buy").
  valueSearch,
}

/// Client-side (and server-side) ordering options for the owned shelf (K6).
enum KnowledgeSort {
  /// Goal Relevance Score descending, unscored last.
  relevance('relevance'),

  /// Completion percentage descending.
  progress('progress'),

  /// Most recently updated first.
  updated('updated'),

  /// Title A→Z.
  title('title');

  const KnowledgeSort(this.wireValue);

  /// Wire value accepted by `GET /knowledge/items?sort=`.
  final String wireValue;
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
    this.author,
    this.isbn,
    this.url,
    this.coverUrl,
    this.categoryName,
    this.totalPages,
    this.estimatedHours,
    this.chunksCount = 0,
    this.experimentsCount = 0,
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
        author: json['author'] as String?,
        isbn: json['isbn'] as String?,
        url: json['url'] as String?,
        coverUrl: json['cover_url'] as String?,
        categoryName: json['category_name'] as String?,
        totalPages: (json['total_pages'] as num?)?.toInt(),
        estimatedHours: json['estimated_hours'] as String?,
        chunksCount: (json['chunks_count'] as int?) ?? 0,
        experimentsCount: (json['experiments_count'] as int?) ?? 0,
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

  /// Author name when known (K5).
  final String? author;

  /// ISBN-10/13 when known (K5).
  final String? isbn;

  /// Source URL when known (K5).
  final String? url;

  /// Cover image URL when known (K5).
  final String? coverUrl;

  /// Human-readable category name when the backend resolves it (K5).
  final String? categoryName;

  /// Page count for books when known (K5).
  final int? totalPages;

  /// Estimated study hours decimal string when known (K5).
  final String? estimatedHours;

  /// Indexed chunk/note count when reported (K5).
  final int chunksCount;

  /// Extracted experiment count when reported (K5).
  final int experimentsCount;

  /// Whole-number progress percentage (0–100) for the progress bar.
  int get progressWhole {
    final parsed = KnowledgeAmount.tryParse(progressPct);
    if (parsed == null) return 0;
    final rounded = (parsed.scaled.toDouble() / 10000).round();
    if (rounded < 0) return 0;
    if (rounded > 100) return 100;
    return rounded;
  }

  /// Returns a copy with the given fields replaced.
  KnowledgeItemView copyWith({
    String? title,
    KnowledgeItemType? itemType,
    List<String>? topics,
    String? progressPct,
    String? goalRelevanceScore,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? isbn,
    String? url,
    String? categoryName,
    int? chunksCount,
    int? experimentsCount,
    String? updatedAt,
  }) => KnowledgeItemView(
    id: id,
    title: title ?? this.title,
    itemType: itemType ?? this.itemType,
    topics: topics ?? this.topics,
    progressPct: progressPct ?? this.progressPct,
    goalRelevanceScore: goalRelevanceScore ?? this.goalRelevanceScore,
    primaryCategoryId: clearPrimaryCategory
        ? null
        : primaryCategoryId ?? this.primaryCategoryId,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    author: author ?? this.author,
    isbn: isbn ?? this.isbn,
    url: url ?? this.url,
    coverUrl: coverUrl,
    categoryName: categoryName ?? this.categoryName,
    totalPages: totalPages,
    estimatedHours: estimatedHours,
    chunksCount: chunksCount ?? this.chunksCount,
    experimentsCount: experimentsCount ?? this.experimentsCount,
  );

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
    if (author != null) 'author': author,
    if (isbn != null) 'isbn': isbn,
    if (url != null) 'url': url,
    if (coverUrl != null) 'cover_url': coverUrl,
    if (categoryName != null) 'category_name': categoryName,
    if (totalPages != null) 'total_pages': totalPages,
    if (estimatedHours != null) 'estimated_hours': estimatedHours,
    'chunks_count': chunksCount,
    'experiments_count': experimentsCount,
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
    this.lastSyncedAt,
    this.catalogStatus,
    this.catalogIndexedAt,
    this.usageSource,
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
        lastSyncedAt: json['last_synced_at'] as String?,
        catalogStatus: CatalogIndexStatus.tryParse(
          json['catalog_status'] as String?,
        ),
        catalogIndexedAt: json['catalog_indexed_at'] as String?,
        usageSource: json['usage_source'] as String?,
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

  /// RFC 3339 timestamp of the last Finance sync (K2).
  final String? lastSyncedAt;

  /// Catalog indexing lifecycle reported by the backend (K2).
  final CatalogIndexStatus? catalogStatus;

  /// RFC 3339 timestamp of the last catalog index (K2).
  final String? catalogIndexedAt;

  /// Where usage minutes came from (e.g. `finance`, `telemetry`) (K2).
  final String? usageSource;

  /// Best-known catalog status: the explicit wire value when present, else
  /// derived from [catalogItemCount] for legacy payloads.
  CatalogIndexStatus? get effectiveCatalogStatus =>
      catalogStatus ??
      (catalogItemCount > 0 ? CatalogIndexStatus.indexed : null);

  /// Returns a copy with the given fields replaced.
  KnowledgeSubscriptionView copyWith({
    String? providerName,
    BillingCycle? billingCycle,
    String? cost,
    String? currency,
    bool? active,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    int? catalogItemCount,
    CatalogIndexStatus? catalogStatus,
    String? lastSyncedAt,
    String? catalogIndexedAt,
    String? usageSource,
  }) => KnowledgeSubscriptionView(
    id: id,
    providerName: providerName ?? this.providerName,
    billingCycle: billingCycle ?? this.billingCycle,
    cost: cost ?? this.cost,
    currency: currency ?? this.currency,
    active: active ?? this.active,
    last30dUsageMin: last30dUsageMin,
    nextRenewalDate: clearNextRenewalDate
        ? null
        : nextRenewalDate ?? this.nextRenewalDate,
    catalogItemCount: catalogItemCount ?? this.catalogItemCount,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    catalogStatus: catalogStatus ?? this.catalogStatus,
    catalogIndexedAt: catalogIndexedAt ?? this.catalogIndexedAt,
    usageSource: usageSource ?? this.usageSource,
  );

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
    if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
    if (catalogStatus != null) 'catalog_status': catalogStatus!.wireValue,
    if (catalogIndexedAt != null) 'catalog_indexed_at': catalogIndexedAt,
    if (usageSource != null) 'usage_source': usageSource,
  };
}

/// One indexed chunk/note attached to an owned resource (K8).
@immutable
class KnowledgeChunkView {
  /// Creates a chunk view.
  const KnowledgeChunkView({
    required this.id,
    required this.content,
    required this.createdAt,
  });

  /// Restores a cached/chunk view.
  factory KnowledgeChunkView.fromJson(Map<String, Object?> json) =>
      KnowledgeChunkView(
        id: (json['id'] as String?) ?? '',
        content: (json['content'] as String?) ?? '',
        createdAt: (json['created_at'] as String?) ?? '',
      );

  /// Primary key.
  final String id;

  /// Chunk body (chapter text or saved note).
  final String content;

  /// RFC 3339 creation instant.
  final String createdAt;

  /// Serializes for local caches/tests.
  Map<String, Object?> toJson() => {
    'id': id,
    'content': content,
    'created_at': createdAt,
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
    this.goalRelevanceScore,
    this.durationMin,
    this.indexedAt,
    this.providerUrl,
    this.isStale = false,
  });

  /// Primary key.
  final String id;

  /// Included course title.
  final String courseTitle;

  /// Topic tags.
  final List<String> topics;

  /// Course URL when indexed.
  final String? url;

  /// Goal Relevance Score decimal string when scored (K11).
  final String? goalRelevanceScore;

  /// Course duration in minutes when indexed (K11).
  final int? durationMin;

  /// RFC 3339 timestamp of the last catalog index for this row (K11).
  final String? indexedAt;

  /// Provider landing page URL when indexed (K11).
  final String? providerUrl;

  /// True when the catalog row is stale and being re-researched (K11).
  final bool isStale;

  /// Best link for the course: the course URL, falling back to the provider.
  String? get bestUrl => url ?? providerUrl;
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
    this.status = AcquisitionStatus.resolved,
    this.searchDegraded = false,
    this.skippedTiers = const [],
    this.freeCandidates = const [],
    this.paidCandidates = const [],
    this.resolutionReason,
  });

  /// Builds the structured empty outcome (HTTP 200 `no_results`).
  factory AcquisitionRoiView.noResults(
    String queryTopic, {
    String recommendationId = '',
    bool searchDegraded = false,
  }) => AcquisitionRoiView(
    queryTopic: queryTopic,
    recommendationId: recommendationId,
    tierResolved: '',
    ownedHits: const [],
    subscriptionHits: const [],
    freeOption: null,
    paidOption: null,
    budgetRemaining: null,
    budgetCurrency: null,
    budgetOk: null,
    status: AcquisitionStatus.noResults,
    searchDegraded: searchDegraded,
  );

  /// Query topic as asked.
  final String queryTopic;

  /// Persisted recommendation id (may be empty on legacy/empty payloads).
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

  /// Structured outcome status (`resolved` or `no_results`).
  final AcquisitionStatus status;

  /// True when one or more web providers were degraded during research.
  final bool searchDegraded;

  /// Tiers the waterfall skipped, with reasons (e.g. `tier_3 — budget`).
  final List<String> skippedTiers;

  /// Additional Tier-3 candidates beyond [freeOption] (top-N, K3).
  final List<FreeOptionView> freeCandidates;

  /// Additional Tier-4 candidates beyond [paidOption] (top-N, K3).
  final List<PaidOptionView> paidCandidates;

  /// Backend explanation for the chosen tier when provided.
  final String? resolutionReason;

  /// Parsed resolved tier, or null when unknown/empty.
  KnowledgeTier? get resolvedTier => KnowledgeTier.tryParse(tierResolved);

  /// True when the waterfall completed with no option.
  bool get isNoResults => status == AcquisitionStatus.noResults;

  /// Every free alternative, primary first, de-duplicated by URL/title.
  List<FreeOptionView> get allFreeOptions {
    final seen = <String>{};
    return [
      for (final option in [?freeOption, ...freeCandidates])
        if (seen.add('${option.url}|${option.title}')) option,
    ];
  }

  /// Every paid option, primary first, de-duplicated by URL/title.
  List<PaidOptionView> get allPaidOptions {
    final seen = <String>{};
    return [
      for (final option in [?paidOption, ...paidCandidates])
        if (seen.add('${option.url}|${option.title}')) option,
    ];
  }
}

/// Outcome of `POST /knowledge/subscriptions/sync` (K1).
@immutable
class SubscriptionSyncResult {
  /// Creates a sync result.
  const SubscriptionSyncResult({required this.detected, required this.created});

  /// Recurring merchant groups detected in Finance.
  final int detected;

  /// Newly created subscription rows.
  final int created;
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

/// Orders [items] by the chosen [sort] (K6 in-library sorting).
List<KnowledgeItemView> sortKnowledgeItems(
  Iterable<KnowledgeItemView> items,
  KnowledgeSort sort,
) {
  if (sort == KnowledgeSort.relevance) return sortByGoalRelevance(items);
  final sorted = [...items]
    ..sort((a, b) {
      switch (sort) {
        case KnowledgeSort.progress:
          final progressA =
              KnowledgeAmount.tryParse(a.progressPct) ?? KnowledgeAmount.zero;
          final progressB =
              KnowledgeAmount.tryParse(b.progressPct) ?? KnowledgeAmount.zero;
          final byProgress = progressB.compareTo(progressA);
          if (byProgress != 0) return byProgress;
        case KnowledgeSort.updated:
          final byUpdated = b.updatedAt.compareTo(a.updatedAt);
          if (byUpdated != 0) return byUpdated;
        case KnowledgeSort.title:
          final byTitle = a.title.toLowerCase().compareTo(
            b.title.toLowerCase(),
          );
          if (byTitle != 0) return byTitle;
        case KnowledgeSort.relevance:
          break;
      }
      final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      if (byTitle != 0) return byTitle;
      return a.id.compareTo(b.id);
    });
  return List.unmodifiable(sorted);
}
