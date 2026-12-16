/// Knowledge Library API gateway over the authenticated Dio transport
/// (TASK-402B plan D4).
///
/// Mirrors the app's established gateway pattern
/// (`DioSpiritualRelationsGateway`): the JWT-bearing Dio carries the session
/// and rotates on 401, while the generated `api_client` DTOs own the wire
/// deserialization (`*Dto.fromJson` / `*Dto.listFromJson`, never hand-edited
/// — Doc 07 §1.10). Contract paths already carry `/api/v1` and match the
/// merged TASK-402A contract.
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
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final KnowledgeFailureKind kind;

  @override
  String toString() => 'KnowledgeFailure($detail)';
}

/// The Knowledge endpoints the feature consumes.
abstract interface class KnowledgeGateway {
  /// `GET /api/v1/knowledge/items` (optional `item_type` filter).
  Future<List<KnowledgeItemView>> listItems({KnowledgeItemType? itemType});

  /// `GET /api/v1/knowledge/subscriptions`.
  Future<List<KnowledgeSubscriptionView>> listSubscriptions();

  /// `GET /api/v1/knowledge/subscriptions/{id}/catalog`.
  Future<List<CatalogCourseView>> subscriptionCatalog(String subscriptionId);

  /// `GET /api/v1/knowledge/experiments`.
  Future<List<KnowledgeExperimentView>> listExperiments();

  /// `POST /api/v1/knowledge/acquire-research`.
  Future<AcquisitionRoiView> acquireResearch(String queryTopic);

  /// `POST /api/v1/knowledge/items`.
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? primaryCategoryId,
    String? progressPct,
  });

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
}

/// Dio-backed implementation of [KnowledgeGateway].
class DioKnowledgeGateway implements KnowledgeGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioKnowledgeGateway(this._dio);

  final Dio _dio;

  @override
  Future<List<KnowledgeItemView>> listItems({
    KnowledgeItemType? itemType,
  }) => _guard(
    () => _dio.get<Object>(
      '/api/v1/knowledge/items',
      queryParameters: {
        if (itemType != null) 'item_type': itemType.wireValue,
      },
    ),
    (data) => [
      for (final dto in ItemDto.listFromJson(data)) _mapItem(dto),
    ],
  );

  @override
  Future<List<KnowledgeSubscriptionView>> listSubscriptions() => _guard(
    () => _dio.get<Object>('/api/v1/knowledge/subscriptions'),
    (data) => [
      for (final dto in SubscriptionSummaryDto.listFromJson(data))
        _mapSubscriptionSummary(dto),
    ],
  );

  @override
  Future<List<CatalogCourseView>> subscriptionCatalog(
    String subscriptionId,
  ) => _guard(
    () => _dio.get<Object>(
      '/api/v1/knowledge/subscriptions/$subscriptionId/catalog',
    ),
    (data) => [
      for (final dto in CatalogItemDto.listFromJson(data)) _mapCourse(dto),
    ],
  );

  @override
  Future<List<KnowledgeExperimentView>> listExperiments() => _guard(
    () => _dio.get<Object>('/api/v1/knowledge/experiments'),
    (data) => [
      for (final dto in ExperimentDto.listFromJson(data)) _mapExperiment(dto),
    ],
  );

  @override
  Future<AcquisitionRoiView> acquireResearch(String queryTopic) => _guard(
    () => _dio.post<Object>(
      '/api/v1/knowledge/acquire-research',
      data: AcquireResearchRequest(queryTopic: queryTopic).toJson(),
    ),
    (data) {
      final parsed = AcquireResearchResponse.fromJson(_asMap(data));
      if (parsed == null) {
        throw const KnowledgeFailure('acquire research returned no body');
      }
      return _mapRoi(parsed);
    },
  );

  @override
  Future<KnowledgeItemView> createItem({
    required String title,
    required KnowledgeItemType itemType,
    List<String>? topics,
    String? primaryCategoryId,
    String? progressPct,
  }) => _guard(
    () => _dio.post<Object>(
      '/api/v1/knowledge/items',
      data: CreateItemRequest(
        title: title,
        itemType: itemType.wireValue,
        topics: topics ?? const [],
        primaryCategoryId: primaryCategoryId,
        progressPct: progressPct,
      ).toJson(),
    ),
    (data) {
      final parsed = ItemDto.fromJson(_asMap(data));
      if (parsed == null) {
        throw const KnowledgeFailure('create item returned no body');
      }
      return _mapItem(parsed);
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
      final parsed = ConvertExperimentResponse.fromJson(_asMap(data));
      if (parsed == null) {
        throw const KnowledgeFailure('convert experiment returned no body');
      }
      return ConversionResultView(
        experiment: _mapExperiment(parsed.experiment),
        linkedEntityId: parsed.linkedEntityId,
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
    (data) {
      final parsed = SubscriptionDto.fromJson(_asMap(data));
      if (parsed == null) {
        throw const KnowledgeFailure('register subscription returned no body');
      }
      return _mapSubscription(parsed, catalogItemCount: 0);
    },
  );

  KnowledgeItemView _mapItem(ItemDto dto) => KnowledgeItemView(
    id: dto.id,
    title: dto.title,
    itemType:
        KnowledgeItemType.tryParse(dto.itemType) ?? KnowledgeItemType.book,
    topics: List.unmodifiable(dto.topics),
    progressPct: dto.progressPct,
    goalRelevanceScore: dto.goalRelevanceScore,
    primaryCategoryId: dto.primaryCategoryId,
    createdAt: dto.createdAt,
    updatedAt: dto.updatedAt,
  );

  KnowledgeSubscriptionView _mapSubscription(
    SubscriptionDto dto, {
    required int catalogItemCount,
  }) => KnowledgeSubscriptionView(
    id: dto.id,
    providerName: dto.providerName,
    billingCycle:
        BillingCycle.tryParse(dto.billingCycle) ?? BillingCycle.monthly,
    cost: dto.cost,
    currency: dto.currency,
    active: dto.active,
    last30dUsageMin: dto.last30dUsageMin,
    nextRenewalDate: dto.nextRenewalDate,
    catalogItemCount: catalogItemCount,
  );

  KnowledgeSubscriptionView _mapSubscriptionSummary(
    SubscriptionSummaryDto dto,
  ) => _mapSubscription(dto.subscription, catalogItemCount: dto.catalogItems);

  KnowledgeExperimentView _mapExperiment(ExperimentDto dto) =>
      KnowledgeExperimentView(
        id: dto.id,
        knowledgeItemId: dto.knowledgeItemId,
        experimentType: dto.experimentType,
        status: dto.status,
        linkedEntityId: dto.linkedEntityId,
      );

  CatalogCourseView _mapCourse(CatalogItemDto dto) => CatalogCourseView(
    id: dto.id,
    courseTitle: dto.courseTitle,
    topics: List.unmodifiable(dto.topics),
    url: dto.url,
  );

  AcquisitionRoiView _mapRoi(AcquireResearchResponse dto) => AcquisitionRoiView(
    queryTopic: dto.queryTopic,
    recommendationId: dto.recommendationId,
    tierResolved: dto.tierResolved,
    ownedHits: List.unmodifiable([
      for (final hit in dto.ownedHits)
        OwnedHitView(item: _mapItem(hit.item), snippet: hit.snippet),
    ]),
    subscriptionHits: List.unmodifiable([
      for (final hit in dto.subscriptionHits)
        CatalogHitView(
          providerName: hit.providerName,
          cost: hit.cost,
          currency: hit.currency,
          courseTitle: hit.item.courseTitle,
          topics: List.unmodifiable(hit.item.topics),
          url: hit.item.url,
        ),
    ]),
    freeOption: dto.freeOption == null
        ? null
        : FreeOptionView(
            title: dto.freeOption!.title,
            url: dto.freeOption!.url,
            snippet: dto.freeOption!.snippet,
          ),
    paidOption: dto.paidOption == null
        ? null
        : PaidOptionView(
            title: dto.paidOption!.title,
            url: dto.paidOption!.url,
            price: dto.paidOption!.price,
            snippet: dto.paidOption!.snippet,
          ),
    budgetRemaining: dto.budget?.remaining,
    budgetCurrency: dto.budget?.currency,
    budgetOk: dto.budgetOk,
  );

  Future<T> _guard<T>(
    Future<Response<Object>> Function() call,
    T Function(Object? data) decode,
  ) async {
    final Response<Object> response;
    try {
      response = await call();
    } on DioException catch (error) {
      final kind = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => KnowledgeFailureKind.offline,
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => KnowledgeFailureKind.server,
        DioExceptionType.unknown => KnowledgeFailureKind.offline,
      };
      throw KnowledgeFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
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

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const KnowledgeFailure('expected a JSON object body');
  }
}

/// Application-wide Knowledge gateway.
@Riverpod(keepAlive: true)
KnowledgeGateway knowledgeGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioKnowledgeGateway(ref.watch(dioProvider));
}
