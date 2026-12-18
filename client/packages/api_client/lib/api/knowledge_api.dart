//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class KnowledgeApi {
  KnowledgeApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/knowledge/acquire-research`: the 4-tier value-first acquisition waterfall (Doc 03 §5.2-3).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [AcquireResearchRequest] acquireResearchRequest (required):
  Future<Response> knowledgeAcquireResearchWithHttpInfo(
    AcquireResearchRequest acquireResearchRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/acquire-research';

    // ignore: prefer_final_locals
    Object? postBody = acquireResearchRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/acquire-research`: the 4-tier value-first acquisition waterfall (Doc 03 §5.2-3).
  ///
  /// Parameters:
  ///
  /// * [AcquireResearchRequest] acquireResearchRequest (required):
  Future<AcquireResearchResponse?> knowledgeAcquireResearch(
    AcquireResearchRequest acquireResearchRequest,
  ) async {
    final response = await knowledgeAcquireResearchWithHttpInfo(
      acquireResearchRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'AcquireResearchResponse',
      ) as AcquireResearchResponse;
    }
    return null;
  }

  /// `POST /api/v1/knowledge/items/{item_id}/chunks`: append chapter/note text for Tier-1 RAG.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  ///
  /// * [AddChunkRequest] addChunkRequest (required):
  Future<Response> knowledgeAddChunkWithHttpInfo(
    String itemId,
    AddChunkRequest addChunkRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/items/{item_id}/chunks'
        .replaceAll('{item_id}', itemId);

    // ignore: prefer_final_locals
    Object? postBody = addChunkRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/items/{item_id}/chunks`: append chapter/note text for Tier-1 RAG.
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  ///
  /// * [AddChunkRequest] addChunkRequest (required):
  Future<ChunkDto?> knowledgeAddChunk(
    String itemId,
    AddChunkRequest addChunkRequest,
  ) async {
    final response = await knowledgeAddChunkWithHttpInfo(
      itemId,
      addChunkRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ChunkDto',
      ) as ChunkDto;
    }
    return null;
  }

  /// `POST /api/v1/knowledge/experiments`: convert a finished chapter/course into a 7-day experiment [A], Module 3 micro-habit [B] or private ClickUp task [C].
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ConvertExperimentRequest] convertExperimentRequest (required):
  Future<Response> knowledgeConvertExperimentWithHttpInfo(
    ConvertExperimentRequest convertExperimentRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/experiments';

    // ignore: prefer_final_locals
    Object? postBody = convertExperimentRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/experiments`: convert a finished chapter/course into a 7-day experiment [A], Module 3 micro-habit [B] or private ClickUp task [C].
  ///
  /// Parameters:
  ///
  /// * [ConvertExperimentRequest] convertExperimentRequest (required):
  Future<ConvertExperimentResponse?> knowledgeConvertExperiment(
    ConvertExperimentRequest convertExperimentRequest,
  ) async {
    final response = await knowledgeConvertExperimentWithHttpInfo(
      convertExperimentRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ConvertExperimentResponse',
      ) as ConvertExperimentResponse;
    }
    return null;
  }

  /// `POST /api/v1/knowledge/items`: create an owned resource.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateItemRequest] createItemRequest (required):
  Future<Response> knowledgeCreateItemWithHttpInfo(
    CreateItemRequest createItemRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/items';

    // ignore: prefer_final_locals
    Object? postBody = createItemRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/items`: create an owned resource.
  ///
  /// Parameters:
  ///
  /// * [CreateItemRequest] createItemRequest (required):
  Future<ItemDto?> knowledgeCreateItem(
    CreateItemRequest createItemRequest,
  ) async {
    final response = await knowledgeCreateItemWithHttpInfo(
      createItemRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ItemDto',
      ) as ItemDto;
    }
    return null;
  }

  /// `DELETE /api/v1/knowledge/items/{item_id}`: delete an owned resource.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  Future<Response> knowledgeDeleteItemWithHttpInfo(
    String itemId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/knowledge/items/{item_id}'.replaceAll('{item_id}', itemId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `DELETE /api/v1/knowledge/items/{item_id}`: delete an owned resource.
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  Future<void> knowledgeDeleteItem(
    String itemId,
  ) async {
    final response = await knowledgeDeleteItemWithHttpInfo(
      itemId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/knowledge/items/{item_id}`: one owned resource.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  Future<Response> knowledgeGetItemWithHttpInfo(
    String itemId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/knowledge/items/{item_id}'.replaceAll('{item_id}', itemId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/knowledge/items/{item_id}`: one owned resource.
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  Future<ItemDetailDto?> knowledgeGetItem(
    String itemId,
  ) async {
    final response = await knowledgeGetItemWithHttpInfo(
      itemId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ItemDetailDto',
      ) as ItemDetailDto;
    }
    return null;
  }

  /// `GET /api/v1/knowledge/subscriptions/{subscription_id}/catalog`: indexed included courses.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] subscriptionId (required):
  ///   Subscription UUID
  Future<Response> knowledgeGetSubscriptionCatalogWithHttpInfo(
    String subscriptionId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/subscriptions/{subscription_id}/catalog'
        .replaceAll('{subscription_id}', subscriptionId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/knowledge/subscriptions/{subscription_id}/catalog`: indexed included courses.
  ///
  /// Parameters:
  ///
  /// * [String] subscriptionId (required):
  ///   Subscription UUID
  Future<List<CatalogItemDto>?> knowledgeGetSubscriptionCatalog(
    String subscriptionId,
  ) async {
    final response = await knowledgeGetSubscriptionCatalogWithHttpInfo(
      subscriptionId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<CatalogItemDto>') as List)
          .cast<CatalogItemDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/knowledge/items/{item_id}/chunks`: list chapter notes and highlights for one owned resource.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  Future<Response> knowledgeListChunksWithHttpInfo(
    String itemId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/items/{item_id}/chunks'
        .replaceAll('{item_id}', itemId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/knowledge/items/{item_id}/chunks`: list chapter notes and highlights for one owned resource.
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  Future<List<ChunkDto>?> knowledgeListChunks(
    String itemId,
  ) async {
    final response = await knowledgeListChunksWithHttpInfo(
      itemId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<ChunkDto>')
              as List)
          .cast<ChunkDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/knowledge/experiments`: list converted experiments.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> knowledgeListExperimentsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/experiments';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/knowledge/experiments`: list converted experiments.
  Future<List<ExperimentDto>?> knowledgeListExperiments() async {
    final response = await knowledgeListExperimentsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<ExperimentDto>') as List)
          .cast<ExperimentDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/knowledge/items`: list owned resources ranked by Goal Relevance Score.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] q (required):
  ///   Optional free-text search over title, author, ISBN and topics (≤200 chars).
  ///
  /// * [String] itemType (required):
  ///   Optional `book` / `course` / `playlist` / `article` / `skill` filter.
  ///
  /// * [String] primaryCategoryId (required):
  ///   Optional taxonomy category filter.
  ///
  /// * [String] sort (required):
  ///   Sort order: `relevance` (default), `progress`, `updated` or `title`.
  ///
  /// * [String] limit (required):
  ///   Page size 1–100 (default 20).
  ///
  /// * [String] cursor (required):
  ///   Opaque cursor returned as `next_cursor` by the previous page.
  Future<Response> knowledgeListItemsWithHttpInfo(
    String q,
    String itemType,
    String primaryCategoryId,
    String sort,
    String limit,
    String cursor,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/items'
        .replaceAll('{q}', q)
        .replaceAll('{item_type}', itemType)
        .replaceAll('{primary_category_id}', primaryCategoryId)
        .replaceAll('{sort}', sort)
        .replaceAll('{limit}', limit)
        .replaceAll('{cursor}', cursor);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/knowledge/items`: list owned resources ranked by Goal Relevance Score.
  ///
  /// Parameters:
  ///
  /// * [String] q (required):
  ///   Optional free-text search over title, author, ISBN and topics (≤200 chars).
  ///
  /// * [String] itemType (required):
  ///   Optional `book` / `course` / `playlist` / `article` / `skill` filter.
  ///
  /// * [String] primaryCategoryId (required):
  ///   Optional taxonomy category filter.
  ///
  /// * [String] sort (required):
  ///   Sort order: `relevance` (default), `progress`, `updated` or `title`.
  ///
  /// * [String] limit (required):
  ///   Page size 1–100 (default 20).
  ///
  /// * [String] cursor (required):
  ///   Opaque cursor returned as `next_cursor` by the previous page.
  Future<ListItemsResponse?> knowledgeListItems(
    String q,
    String itemType,
    String primaryCategoryId,
    String sort,
    String limit,
    String cursor,
  ) async {
    final response = await knowledgeListItemsWithHttpInfo(
      q,
      itemType,
      primaryCategoryId,
      sort,
      limit,
      cursor,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ListItemsResponse',
      ) as ListItemsResponse;
    }
    return null;
  }

  /// `GET /api/v1/knowledge/subscriptions`: active subscriptions with usage minutes and catalog counts.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> knowledgeListSubscriptionsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/subscriptions';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/knowledge/subscriptions`: active subscriptions with usage minutes and catalog counts.
  Future<List<SubscriptionSummaryDto>?> knowledgeListSubscriptions() async {
    final response = await knowledgeListSubscriptionsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<SubscriptionSummaryDto>') as List)
          .cast<SubscriptionSummaryDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/knowledge/subscriptions`: manual subscription registration.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [RegisterSubscriptionRequest] registerSubscriptionRequest (required):
  Future<Response> knowledgeRegisterSubscriptionWithHttpInfo(
    RegisterSubscriptionRequest registerSubscriptionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/subscriptions';

    // ignore: prefer_final_locals
    Object? postBody = registerSubscriptionRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/subscriptions`: manual subscription registration.
  ///
  /// Parameters:
  ///
  /// * [RegisterSubscriptionRequest] registerSubscriptionRequest (required):
  Future<SubscriptionDto?> knowledgeRegisterSubscription(
    RegisterSubscriptionRequest registerSubscriptionRequest,
  ) async {
    final response = await knowledgeRegisterSubscriptionWithHttpInfo(
      registerSubscriptionRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SubscriptionDto',
      ) as SubscriptionDto;
    }
    return null;
  }

  /// `POST /api/v1/knowledge/subscriptions/{subscription_id}/catalog/retry`: re-queues catalog research for one subscription.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] subscriptionId (required):
  ///   Subscription UUID
  Future<Response> knowledgeRetrySubscriptionCatalogWithHttpInfo(
    String subscriptionId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/knowledge/subscriptions/{subscription_id}/catalog/retry'
            .replaceAll('{subscription_id}', subscriptionId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/subscriptions/{subscription_id}/catalog/retry`: re-queues catalog research for one subscription.
  ///
  /// Parameters:
  ///
  /// * [String] subscriptionId (required):
  ///   Subscription UUID
  Future<void> knowledgeRetrySubscriptionCatalog(
    String subscriptionId,
  ) async {
    final response = await knowledgeRetrySubscriptionCatalogWithHttpInfo(
      subscriptionId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `POST /api/v1/knowledge/subscriptions/sync`: pull-sync recurring charges from the Module 4 finance ledger.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> knowledgeSyncSubscriptionsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/subscriptions/sync';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/knowledge/subscriptions/sync`: pull-sync recurring charges from the Module 4 finance ledger.
  Future<SyncResponse?> knowledgeSyncSubscriptions() async {
    final response = await knowledgeSyncSubscriptionsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SyncResponse',
      ) as SyncResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/knowledge/items/{item_id}`: partial update.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  ///
  /// * [UpdateItemRequest] updateItemRequest (required):
  Future<Response> knowledgeUpdateItemWithHttpInfo(
    String itemId,
    UpdateItemRequest updateItemRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/knowledge/items/{item_id}'.replaceAll('{item_id}', itemId);

    // ignore: prefer_final_locals
    Object? postBody = updateItemRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PATCH',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PATCH /api/v1/knowledge/items/{item_id}`: partial update.
  ///
  /// Parameters:
  ///
  /// * [String] itemId (required):
  ///   Knowledge item UUID
  ///
  /// * [UpdateItemRequest] updateItemRequest (required):
  Future<ItemDto?> knowledgeUpdateItem(
    String itemId,
    UpdateItemRequest updateItemRequest,
  ) async {
    final response = await knowledgeUpdateItemWithHttpInfo(
      itemId,
      updateItemRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ItemDto',
      ) as ItemDto;
    }
    return null;
  }

  /// `PATCH /api/v1/knowledge/subscriptions/{subscription_id}`: edit or cancel a subscription.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] subscriptionId (required):
  ///   Subscription UUID
  ///
  /// * [UpdateSubscriptionRequest] updateSubscriptionRequest (required):
  Future<Response> knowledgeUpdateSubscriptionWithHttpInfo(
    String subscriptionId,
    UpdateSubscriptionRequest updateSubscriptionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/knowledge/subscriptions/{subscription_id}'
        .replaceAll('{subscription_id}', subscriptionId);

    // ignore: prefer_final_locals
    Object? postBody = updateSubscriptionRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PATCH',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PATCH /api/v1/knowledge/subscriptions/{subscription_id}`: edit or cancel a subscription.
  ///
  /// Parameters:
  ///
  /// * [String] subscriptionId (required):
  ///   Subscription UUID
  ///
  /// * [UpdateSubscriptionRequest] updateSubscriptionRequest (required):
  Future<SubscriptionDto?> knowledgeUpdateSubscription(
    String subscriptionId,
    UpdateSubscriptionRequest updateSubscriptionRequest,
  ) async {
    final response = await knowledgeUpdateSubscriptionWithHttpInfo(
      subscriptionId,
      updateSubscriptionRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SubscriptionDto',
      ) as SubscriptionDto;
    }
    return null;
  }
}
