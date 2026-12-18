/// Knowledge Library API gateway over the authenticated Dio transport
/// (TASK-402B plan D4; extended by T-P3-02 for the P3-01 contract).
///
/// Mirrors the app's established gateway pattern
/// (`DioSpiritualRelationsGateway`): the JWT-bearing Dio carries the session
/// and rotates on 401. Request bodies for the legacy contract still go
/// through the generated `api_client` DTOs; responses are parsed tolerantly
/// field-by-field so the client works with both the legacy contract and the
/// extended P3-01 fields (`author`, `isbn`, `url`, `chunks_count`,
/// `catalog_status`, `last_synced_at`, structured `status` / `search_degraded`
/// / top-N candidates, …).
///
/// Every transport error AND every decode/mapping failure is converted to a
/// [KnowledgeFailure] inside `_guard`, so a contract drift can never leave a
/// controller stuck in loading or leak a raw exception (Doc 01 §8-9).
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'knowledge_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum KnowledgeFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The API rejected the call or returned an unusable body.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,

  /// The search provider is unreachable (HTTP 503 `search_unavailable`).
  searchUnavailable,

  /// An AI/search quota cap was hit (HTTP 429).
  quota,

  /// The request failed validation (HTTP 400/422).
  validation,
}

/// A calm-message failure raised for every transport/contract problem.
///
/// The UI renders its own localized error copy (Doc 01 §8-9.5: never raw
/// stack traces or HTTP codes); this type carries diagnostic detail only.
class KnowledgeFailure implements Exception {
  /// Creates a knowledge failure.
  const KnowledgeFailure(
    this.detail, {
    this.kind = KnowledgeFailureKind.server,
    this.statusCode,
    this.code,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final KnowledgeFailureKind kind;

  /// HTTP status code when the failure came from a response.
  final int? statusCode;

  /// Structured problem code (e.g. `search_unavailable`) when present.
  final String? code;

  @override
  String toString() => 'KnowledgeFailure($detail)';
}

/// The Knowledge endpoints the feature consumes (T-P3-02 wired to P3-01).
abstract interface class KnowledgeGateway {
  /// `GET /api/v1/knowledge/items` with optional `item_type`, `q`,
  /// `primary_category_id`, `sort` and `limit` filters (K6).
  Future<List<KnowledgeItemView>> listItems({
    KnowledgeItemType? itemType,
    String? query,
    String? primaryCategoryId,
    KnowledgeSort? sort,
    int? limit,
  });

  /// `GET /api/v1/knowledge/items/{id}` (K7).
  Future<KnowledgeItemView> getItem(String itemId);

  /// `GET /api/v1/knowledge/subscriptions`.
  Future<List<KnowledgeSubscriptionView>> listSubscriptions();

  /// `GET /api/v1/knowledge/subscriptions/{id}/catalog` (K11).
  Future<List<CatalogCourseView>> subscriptionCatalog(String subscriptionId);

  /// `GET /api/v1/knowledge/experiments`.
  Future<List<KnowledgeExperimentView>> listExperiments();

  /// `POST /api/v1/knowledge/acquire-research` (K3).
  Future<AcquisitionRoiView> acquireResearch(String queryTopic);

  /// `POST /api/v1/knowledge/items` (K5).
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? primaryCategoryId,
    String? progressPct,
    String? isbn,
    String? url,
    String? author,
    int? totalPages,
    String? estimatedHours,
    String? coverUrl,
  });

  /// `PATCH /api/v1/knowledge/items/{id}` (K7).
  Future<KnowledgeItemView> updateItem(
    String itemId, {
    String? title,
    List<String>? topics,
    String? progressPct,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? isbn,
    String? url,
    int? totalPages,
    String? estimatedHours,
  });

  /// `DELETE /api/v1/knowledge/items/{id}` (K7).
  Future<void> deleteItem(String itemId);

  /// `GET /api/v1/knowledge/items/{id}/chunks` (K8; tolerates legacy 404/405).
  Future<List<KnowledgeChunkView>> listChunks(String itemId);

  /// `POST /api/v1/knowledge/items/{id}/chunks` (K8).
  Future<KnowledgeChunkView> addChunk(String itemId, String content);

  /// `POST /api/v1/knowledge/experiments`.
  Future<ConversionResultView> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  });

  /// `POST /api/v1/knowledge/subscriptions`.
  Future<KnowledgeSubscriptionView> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  });

  /// `PATCH /api/v1/knowledge/subscriptions/{id}` (K9).
  Future<KnowledgeSubscriptionView> updateSubscription(
    String subscriptionId, {
    String? providerName,
    String? cost,
    String? currency,
    BillingCycle? billingCycle,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    bool? active,
  });

  /// `POST /api/v1/knowledge/subscriptions/sync` (K1).
  Future<SubscriptionSyncResult> syncSubscriptions();
}

/// Dio-backed implementation of [KnowledgeGateway].
class DioKnowledgeGateway implements KnowledgeGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioKnowledgeGateway(this._dio);

  final Dio _dio;

  @override
  Future<List<KnowledgeItemView>> listItems({
    KnowledgeItemType? itemType,
    String? query,
    String? primaryCategoryId,
    KnowledgeSort? sort,
    int? limit,
  }) => _guard(
    () => _dio.get<Object>(
      '/api/v1/knowledge/items',
      queryParameters: {
        if (itemType != null) 'item_type': itemType.wireValue,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (primaryCategoryId != null) 'primary_category_id': primaryCategoryId,
        if (sort != null) 'sort': sort.wireValue,
        if (limit != null) 'limit': limit,
      },
    ),
    (data) {
      final list = _asList(data, keys: const ['items']);
      return List.unmodifiable([
        for (final raw in list) _mapItemJson(raw),
      ]);
    },
  );

  @override
  Future<KnowledgeItemView> getItem(String itemId) => _guard(
    () => _dio.get<Object>('/api/v1/knowledge/items/$itemId'),
    (data) {
      final map = _asMap(data);
      final nested = map['item'];
      return _mapItemJson(nested is Map ? nested : map);
    },
  );

  @override
  Future<List<KnowledgeSubscriptionView>> listSubscriptions() => _guard(
    () => _dio.get<Object>('/api/v1/knowledge/subscriptions'),
    (data) {
      final list = _asList(data, keys: const ['subscriptions', 'items']);
      return List.unmodifiable([
        for (final raw in list) _mapSubscriptionSummary(raw),
      ]);
    },
  );

  @override
  Future<List<CatalogCourseView>> subscriptionCatalog(
    String subscriptionId,
  ) => _guard(
    () => _dio.get<Object>(
      '/api/v1/knowledge/subscriptions/$subscriptionId/catalog',
    ),
    (data) {
      final list = _asList(data, keys: const ['items', 'catalog']);
      return List.unmodifiable([for (final raw in list) _mapCourseJson(raw)]);
    },
  );

  @override
  Future<List<KnowledgeExperimentView>> listExperiments() => _guard(
    () => _dio.get<Object>('/api/v1/knowledge/experiments'),
    (data) {
      final list = _asList(data, keys: const ['experiments', 'items']);
      return List.unmodifiable([
        for (final raw in list) _mapExperimentJson(raw),
      ]);
    },
  );

  @override
  Future<AcquisitionRoiView> acquireResearch(String queryTopic) async {
    try {
      return await _guard(
        () => _dio.post<Object>(
          '/api/v1/knowledge/acquire-research',
          data: AcquireResearchRequest(queryTopic: queryTopic).toJson(),
        ),
        (data) => _mapRoiJson(data, queryTopic),
      );
    } on KnowledgeFailure catch (failure) {
      // 404 from the legacy contract ("acquisition option") and structured
      // 422 `no_results` both mean the waterfall found nothing — never a
      // connection error.
      if (failure.statusCode == 404) {
        return AcquisitionRoiView.noResults(queryTopic);
      }
      if (failure.code == 'no_results') {
        return AcquisitionRoiView.noResults(queryTopic);
      }
      if (failure.statusCode == 503 || failure.code == 'search_unavailable') {
        throw KnowledgeFailure(
          failure.detail,
          kind: KnowledgeFailureKind.searchUnavailable,
          statusCode: failure.statusCode ?? 503,
          code: failure.code ?? 'search_unavailable',
        );
      }
      rethrow;
    }
  }

  @override
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? primaryCategoryId,
    String? progressPct,
    String? isbn,
    String? url,
    String? author,
    int? totalPages,
    String? estimatedHours,
    String? coverUrl,
  }) => _guard(
    () {
      final body = CreateItemRequest(
        title: title,
        itemType: itemType.wireValue,
        topics: topics ?? const [],
        primaryCategoryId: primaryCategoryId,
        progressPct: progressPct,
        isbn: isbn,
        url: url,
        author: author,
        totalPages: totalPages,
        estimatedHours: estimatedHours,
        coverUrl: coverUrl,
      ).toJson();
      // Extended P3-01 fields are only sent when present so the legacy
      // contract body stays byte-identical for plain intake.
      for (final key in const [
        'isbn',
        'url',
        'author',
        'total_pages',
        'estimated_hours',
        'cover_url',
      ]) {
        if (body[key] == null) body.remove(key);
      }
      return _dio.post<Object>('/api/v1/knowledge/items', data: body);
    },
    (data) {
      final map = _asMap(data);
      final nested = map['item'];
      return _mapItemJson(nested is Map ? nested : map);
    },
  );

  @override
  Future<KnowledgeItemView> updateItem(
    String itemId, {
    String? title,
    List<String>? topics,
    String? progressPct,
    String? primaryCategoryId,
    bool clearPrimaryCategory = false,
    String? author,
    String? isbn,
    String? url,
    int? totalPages,
    String? estimatedHours,
  }) {
    final body = <String, dynamic>{
      if (title != null) 'title': title,
      if (topics != null) 'topics': topics,
      if (progressPct != null) 'progress_pct': progressPct,
      if (primaryCategoryId != null) 'primary_category_id': primaryCategoryId,
      if (clearPrimaryCategory) 'clear_primary_category': true,
      if (author != null) 'author': author,
      if (isbn != null) 'isbn': isbn,
      if (url != null) 'url': url,
      if (totalPages != null) 'total_pages': totalPages,
      if (estimatedHours != null) 'estimated_hours': estimatedHours,
    };
    if (body.isEmpty) {
      return Future.error(
        const KnowledgeFailure(
          'update item requires at least one field',
          kind: KnowledgeFailureKind.validation,
        ),
      );
    }
    return _guard(
      () => _dio.patch<Object>('/api/v1/knowledge/items/$itemId', data: body),
      (data) {
        final map = _asMap(data);
        final nested = map['item'];
        return _mapItemJson(nested is Map ? nested : map);
      },
    );
  }

  @override
  Future<void> deleteItem(String itemId) => _guard(
    () => _dio.delete<Object>('/api/v1/knowledge/items/$itemId'),
    (_) {},
  );

  @override
  Future<List<KnowledgeChunkView>> listChunks(String itemId) async {
    try {
      return await _guard(
        () => _dio.get<Object>('/api/v1/knowledge/items/$itemId/chunks'),
        (data) {
          final list = _asList(data, keys: const ['chunks', 'items']);
          return List.unmodifiable([
            for (final raw in list) _mapChunkJson(raw),
          ]);
        },
      );
    } on KnowledgeFailure catch (failure) {
      // Legacy backends without the GET route answer 404/405; treat that as
      // "no notes endpoint yet" instead of an error face.
      if (failure.statusCode == 404 || failure.statusCode == 405) {
        return const [];
      }
      rethrow;
    }
  }

  @override
  Future<KnowledgeChunkView> addChunk(String itemId, String content) => _guard(
    () => _dio.post<Object>(
      '/api/v1/knowledge/items/$itemId/chunks',
      data: AddChunkRequest(content: content).toJson(),
    ),
    (data) {
      final map = _asMap(data);
      final nested = map['chunk'];
      return _mapChunkJson(nested is Map ? nested : map);
    },
  );

  @override
  Future<ConversionResultView> convertExperiment({
    required String knowledgeItemId,
    required ConvertTarget target,
    required String title,
    String? notes,
  }) => _guard(
    () => _dio.post<Object>(
      '/api/v1/knowledge/experiments',
      data: ConvertExperimentRequest(
        knowledgeItemId: knowledgeItemId,
        target: target.wireValue,
        title: title,
        // The Rust DTO declares `notes: String` with `#[serde(default)]`;
        // an explicit JSON null fails deserialization, so an absent note is
        // always sent as the empty string (TASK-402B local review finding 1).
        notes: notes ?? '',
      ).toJson(),
    ),
    (data) {
      final map = _asMap(data);
      final experiment = _mapExperimentJson(map['experiment'] ?? map);
      final linked = _stringOrNull(map['linked_entity_id']);
      return ConversionResultView(
        experiment: experiment,
        linkedEntityId: linked ?? experiment.linkedEntityId,
      );
    },
  );

  @override
  Future<KnowledgeSubscriptionView> registerSubscription({
    required String providerName,
    required BillingCycle billingCycle,
    required String cost,
    required String currency,
    String? nextRenewalDate,
  }) => _guard(
    () => _dio.post<Object>(
      '/api/v1/knowledge/subscriptions',
      data: RegisterSubscriptionRequest(
        providerName: providerName,
        billingCycle: billingCycle.wireValue,
        cost: cost,
        currency: currency,
        nextRenewalDate: nextRenewalDate,
      ).toJson(),
    ),
    (data) => _mapSubscriptionJson(data, catalogItemCount: 0),
  );

  @override
  Future<KnowledgeSubscriptionView> updateSubscription(
    String subscriptionId, {
    String? providerName,
    String? cost,
    String? currency,
    BillingCycle? billingCycle,
    String? nextRenewalDate,
    bool clearNextRenewalDate = false,
    bool? active,
  }) {
    final body = <String, dynamic>{
      if (providerName != null) 'provider_name': providerName,
      if (cost != null) 'cost': cost,
      if (currency != null) 'currency': currency,
      if (billingCycle != null) 'billing_cycle': billingCycle.wireValue,
      if (nextRenewalDate != null) 'next_renewal_date': nextRenewalDate,
      if (clearNextRenewalDate) 'next_renewal_date': null,
      if (active != null) 'active': active,
    };
    if (body.isEmpty) {
      return Future.error(
        const KnowledgeFailure(
          'update subscription requires at least one field',
          kind: KnowledgeFailureKind.validation,
        ),
      );
    }
    return _guard(
      () => _dio.patch<Object>(
        '/api/v1/knowledge/subscriptions/$subscriptionId',
        data: body,
      ),
      _mapSubscriptionSummaryOrSelf,
    );
  }

  @override
  Future<SubscriptionSyncResult> syncSubscriptions() => _guard(
    () => _dio.post<Object>('/api/v1/knowledge/subscriptions/sync'),
    (data) {
      final map = _asMap(data);
      return SubscriptionSyncResult(
        detected: _intOrNull(map['detected']) ?? 0,
        created: _intOrNull(map['created']) ?? 0,
      );
    },
  );

  // ------------------------------------------------------------- mapping

  KnowledgeItemView _mapItemJson(Object? raw) {
    final map = _asMap(raw);
    final id = _stringOrNull(map['id']) ?? '';
    final title = _stringOrNull(map['title']) ?? '';
    if (id.isEmpty || title.isEmpty) {
      throw const KnowledgeFailure('item is missing id or title');
    }
    return KnowledgeItemView(
      id: id,
      title: title,
      itemType:
          KnowledgeItemType.tryParse(_stringOrNull(map['item_type']) ?? '') ??
          KnowledgeItemType.book,
      topics: _stringList(map['topics']),
      progressPct: _decimalText(map['progress_pct']) ?? '0',
      goalRelevanceScore: _decimalText(map['goal_relevance_score']),
      primaryCategoryId: _stringOrNull(map['primary_category_id']),
      createdAt: _stringOrNull(map['created_at']) ?? '',
      updatedAt: _stringOrNull(map['updated_at']) ?? '',
      author: _stringOrNull(map['author']),
      isbn: _stringOrNull(map['isbn']),
      url: _stringOrNull(map['url']) ?? _stringOrNull(map['source_url']),
      coverUrl: _stringOrNull(map['cover_url']),
      categoryName: _stringOrNull(map['category_name']),
      totalPages: _intOrNull(map['total_pages']),
      estimatedHours: _decimalText(map['estimated_hours']),
      chunksCount:
          _intOrNull(map['chunks_count']) ??
          (map['chunks'] is List ? (map['chunks'] as List).length : 0),
      experimentsCount: _intOrNull(map['experiments_count']) ?? 0,
    );
  }

  KnowledgeSubscriptionView _mapSubscriptionSummary(Object? raw) {
    final map = _asMap(raw);
    final nested = map['subscription'];
    final subscriptionMap = nested is Map
        ? nested.cast<String, dynamic>()
        : map;
    final catalogRaw = map['catalog_items'];
    final catalogCount = catalogRaw is List
        ? catalogRaw.length
        : _intOrNull(catalogRaw) ??
              _intOrNull(subscriptionMap['catalog_items']) ??
              0;
    return _mapSubscriptionJson(
      subscriptionMap,
      catalogItemCount: catalogCount,
      summary: nested is Map ? map : null,
    );
  }

  KnowledgeSubscriptionView _mapSubscriptionSummaryOrSelf(Object? raw) {
    final map = _asMap(raw);
    if (map['subscription'] is Map) return _mapSubscriptionSummary(map);
    return _mapSubscriptionJson(map);
  }

  KnowledgeSubscriptionView _mapSubscriptionJson(
    Object? raw, {
    int? catalogItemCount,
    Map<String, dynamic>? summary,
  }) {
    final map = _asMap(raw);
    final id = _stringOrNull(map['id']) ?? '';
    if (id.isEmpty) {
      throw const KnowledgeFailure('subscription is missing id');
    }
    return KnowledgeSubscriptionView(
      id: id,
      providerName: _stringOrNull(map['provider_name']) ?? '',
      billingCycle:
          BillingCycle.tryParse(
            _stringOrNull(map['billing_cycle']) ?? '',
          ) ??
          BillingCycle.monthly,
      cost: _decimalText(map['cost']) ?? '0',
      currency: _stringOrNull(map['currency']) ?? 'EGP',
      active: _boolOrNull(map['active']) ?? true,
      last30dUsageMin: _decimalText(map['last_30d_usage_min']),
      nextRenewalDate: _stringOrNull(map['next_renewal_date']),
      catalogItemCount:
          catalogItemCount ?? _intOrNull(map['catalog_items']) ?? 0,
      lastSyncedAt:
          _stringOrNull(summary?['last_synced_at']) ??
          _stringOrNull(map['last_synced_at']),
      catalogStatus: CatalogIndexStatus.tryParse(
        _stringOrNull(summary?['catalog_status']) ??
            _stringOrNull(map['catalog_status']),
      ),
      catalogIndexedAt:
          _stringOrNull(summary?['catalog_indexed_at']) ??
          _stringOrNull(map['catalog_indexed_at']),
      usageSource:
          _stringOrNull(summary?['usage_source']) ??
          _stringOrNull(map['usage_source']),
    );
  }

  KnowledgeExperimentView _mapExperimentJson(Object? raw) {
    final map = _asMap(raw);
    final id = _stringOrNull(map['id']) ?? '';
    if (id.isEmpty) {
      throw const KnowledgeFailure('experiment is missing id');
    }
    return KnowledgeExperimentView(
      id: id,
      knowledgeItemId: _stringOrNull(map['knowledge_item_id']) ?? '',
      experimentType: _stringOrNull(map['experiment_type']) ?? '',
      status: _stringOrNull(map['status']) ?? '',
      linkedEntityId: _stringOrNull(map['linked_entity_id']),
    );
  }

  KnowledgeChunkView _mapChunkJson(Object? raw) {
    final map = _asMap(raw);
    final id = _stringOrNull(map['id']) ?? '';
    final content = _stringOrNull(map['content']) ?? '';
    if (id.isEmpty && content.isEmpty) {
      throw const KnowledgeFailure('chunk is missing id and content');
    }
    return KnowledgeChunkView(
      id: id,
      content: content,
      createdAt: _stringOrNull(map['created_at']) ?? '',
    );
  }

  CatalogCourseView _mapCourseJson(Object? raw) {
    final map = _asMap(raw);
    final id = _stringOrNull(map['id']) ?? '';
    final title = _stringOrNull(map['course_title']) ?? '';
    if (id.isEmpty || title.isEmpty) {
      throw const KnowledgeFailure('catalog item is missing id or title');
    }
    final providerUrl = _stringOrNull(map['provider_url']);
    return CatalogCourseView(
      id: id,
      courseTitle: title,
      topics: _stringList(map['topics']),
      url: _stringOrNull(map['url']) ?? providerUrl,
      goalRelevanceScore: _decimalText(map['goal_relevance_score']),
      durationMin: _intOrNull(map['duration_min']),
      indexedAt: _stringOrNull(map['indexed_at']),
      providerUrl: providerUrl,
      isStale: _boolOrNull(map['is_stale']) ?? false,
    );
  }

  AcquisitionRoiView _mapRoiJson(Object? data, String fallbackQuery) {
    final map = _asMap(data);
    final query = _stringOrNull(map['query_topic']) ?? fallbackQuery;
    final recommendationId = _stringOrNull(map['recommendation_id']) ?? '';
    final status = AcquisitionStatus.parse(_stringOrNull(map['status']));
    final searchDegraded =
        _boolOrNull(map['search_degraded']) ??
        _boolOrNull(map['degraded']) ??
        false;
    final tierResolved = _stringOrNull(map['tier_resolved']) ?? '';

    final ownedHits = <OwnedHitView>[];
    for (final raw in _listOrEmpty(map['owned_hits'])) {
      final hit = _asMap(raw);
      final itemRaw = hit['item'] ?? hit;
      ownedHits.add(
        OwnedHitView(
          item: _mapItemJson(itemRaw),
          snippet: _stringOrNull(hit['snippet']),
        ),
      );
    }

    final subscriptionHits = <CatalogHitView>[];
    for (final raw in _listOrEmpty(map['subscription_hits'])) {
      final hit = _asMap(raw);
      final itemRaw = hit['item'] ?? hit;
      final course = _mapCourseJson(itemRaw);
      subscriptionHits.add(
        CatalogHitView(
          providerName: _stringOrNull(hit['provider_name']) ?? '',
          cost: _decimalText(hit['cost']) ?? '0',
          currency: _stringOrNull(hit['currency']) ?? 'EGP',
          courseTitle: course.courseTitle,
          topics: course.topics,
          url: course.bestUrl,
        ),
      );
    }

    FreeOptionView? mapFree(Object? raw) {
      if (raw is! Map) return null;
      final option = raw.cast<String, dynamic>();
      final title = _stringOrNull(option['title']) ?? '';
      final url = _stringOrNull(option['url']) ?? '';
      if (title.isEmpty && url.isEmpty) return null;
      return FreeOptionView(
        title: title,
        url: url,
        snippet: _stringOrNull(option['snippet']) ?? '',
      );
    }

    PaidOptionView? mapPaid(Object? raw) {
      if (raw is! Map) return null;
      final option = raw.cast<String, dynamic>();
      final title = _stringOrNull(option['title']) ?? '';
      final url = _stringOrNull(option['url']) ?? '';
      if (title.isEmpty && url.isEmpty) return null;
      return PaidOptionView(
        title: title,
        url: url,
        price: _stringOrNull(option['price']),
        snippet: _stringOrNull(option['snippet']) ?? '',
      );
    }

    final freeOption = mapFree(map['free_option']);
    final cleanedFree = <FreeOptionView>[];
    for (final raw in _listOrEmpty(map['free_options'])) {
      final option = mapFree(raw);
      if (option != null) cleanedFree.add(option);
    }
    final paidOption = mapPaid(map['paid_option']);
    final cleanedPaid = <PaidOptionView>[];
    for (final raw in _listOrEmpty(map['paid_options'])) {
      final option = mapPaid(raw);
      if (option != null) cleanedPaid.add(option);
    }

    final skipped = <String>[];
    for (final raw in _listOrEmpty(map['skipped_tiers'])) {
      if (raw is String && raw.trim().isNotEmpty) {
        skipped.add(raw.trim());
      } else if (raw is Map) {
        final entry = raw.cast<String, dynamic>();
        final tier = _stringOrNull(entry['tier']) ?? '';
        final reason = _stringOrNull(entry['reason']) ?? '';
        final label = [
          tier,
          reason,
        ].where((part) => part.isNotEmpty).join(' — ');
        if (label.isNotEmpty) skipped.add(label);
      }
    }

    final budgetMap = map['budget'];
    String? budgetRemaining;
    String? budgetCurrency;
    if (budgetMap is Map) {
      final budget = budgetMap.cast<String, dynamic>();
      budgetRemaining = _decimalText(budget['remaining']);
      budgetCurrency = _stringOrNull(budget['currency']);
    }
    budgetRemaining ??= _decimalText(map['budget_remaining']);
    budgetCurrency ??= _stringOrNull(map['budget_currency']);

    final hasOptions =
        ownedHits.isNotEmpty ||
        subscriptionHits.isNotEmpty ||
        freeOption != null ||
        cleanedFree.isNotEmpty ||
        paidOption != null ||
        cleanedPaid.isNotEmpty;

    if (status == AcquisitionStatus.noResults ||
        (tierResolved.isEmpty && !hasOptions)) {
      return AcquisitionRoiView.noResults(
        query,
        recommendationId: recommendationId,
        searchDegraded: searchDegraded,
      );
    }

    return AcquisitionRoiView(
      queryTopic: query,
      recommendationId: recommendationId,
      tierResolved: tierResolved,
      ownedHits: List.unmodifiable(ownedHits),
      subscriptionHits: List.unmodifiable(subscriptionHits),
      freeOption:
          freeOption ?? (cleanedFree.isEmpty ? null : cleanedFree.first),
      paidOption:
          paidOption ?? (cleanedPaid.isEmpty ? null : cleanedPaid.first),
      budgetRemaining: budgetRemaining,
      budgetCurrency: budgetCurrency,
      budgetOk: _boolOrNull(map['budget_ok']),
      status: status,
      searchDegraded: searchDegraded,
      skippedTiers: List.unmodifiable(skipped),
      freeCandidates: List.unmodifiable(
        cleanedFree.isEmpty ? const <FreeOptionView>[] : cleanedFree.sublist(1),
      ),
      paidCandidates: List.unmodifiable(
        cleanedPaid.isEmpty ? const <PaidOptionView>[] : cleanedPaid.sublist(1),
      ),
      resolutionReason: _stringOrNull(map['resolution_reason']),
    );
  }

  // -------------------------------------------------------------- helpers

  Future<T> _guard<T>(
    Future<Response<Object>> Function() call,
    T Function(Object? data) decode,
  ) async {
    final Response<Object> response;
    try {
      response = await call();
    } on DioException catch (error) {
      final response = error.response;
      final statusCode = response?.statusCode;
      final code = _problemCode(response?.data);
      final kind = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => KnowledgeFailureKind.offline,
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => _kindForStatus(
          statusCode,
          code,
        ),
        DioExceptionType.unknown => KnowledgeFailureKind.offline,
      };
      throw KnowledgeFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
        statusCode: statusCode,
        code: code,
      );
    } on KnowledgeFailure {
      rethrow;
    } on Object catch (error) {
      throw KnowledgeFailure(
        'unexpected: $error',
        kind: KnowledgeFailureKind.unexpected,
      );
    }
    try {
      return decode(response.data);
    } on KnowledgeFailure {
      rethrow;
    } on Object catch (error) {
      throw KnowledgeFailure(
        'unexpected decode: $error',
        kind: KnowledgeFailureKind.unexpected,
      );
    }
  }

  KnowledgeFailureKind _kindForStatus(int? statusCode, String? code) {
    if (code == 'search_unavailable') {
      return KnowledgeFailureKind.searchUnavailable;
    }
    if (statusCode == 429) return KnowledgeFailureKind.quota;
    if (statusCode == 400 || statusCode == 422) {
      return KnowledgeFailureKind.validation;
    }
    return KnowledgeFailureKind.server;
  }

  String? _problemCode(Object? data) {
    if (data is Map) {
      final code = data['code'];
      if (code is String && code.trim().isNotEmpty) return code.trim();
      final detail = data['detail'];
      if (detail is String && detail.contains('search_unavailable')) {
        return 'search_unavailable';
      }
      if (detail is String && detail.contains('no_results')) {
        return 'no_results';
      }
    }
    return null;
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const KnowledgeFailure('expected a JSON object body');
  }

  List<Object?> _asList(Object? data, {List<String> keys = const []}) {
    if (data is List) return data.cast<Object?>();
    if (data is Map) {
      for (final key in keys) {
        final value = data[key];
        if (value is List) return value.cast<Object?>();
      }
    }
    throw const KnowledgeFailure('expected a JSON array body');
  }

  List<Object?> _listOrEmpty(Object? raw) =>
      raw is List ? raw.cast<Object?>() : const [];

  String? _stringOrNull(Object? raw) {
    if (raw == null) return null;
    if (raw is String) return raw;
    if (raw is num || raw is bool) return raw.toString();
    return null;
  }

  String? _decimalText(Object? raw) {
    if (raw == null) return null;
    if (raw is String) return raw;
    if (raw is num) return raw.toString();
    return null;
  }

  int? _intOrNull(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  bool? _boolOrNull(Object? raw) {
    if (raw is bool) return raw;
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }

  List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return List.unmodifiable([
      for (final entry in raw)
        if (entry is String) entry,
    ]);
  }
}

/// Application-wide Knowledge gateway.
@Riverpod(keepAlive: true)
KnowledgeGateway knowledgeGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioKnowledgeGateway(ref.watch(dioProvider));
}
