//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MemoryApi {
  MemoryApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `DELETE /api/v1/memory/facts/{id}`: forget one fact.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<Response> memoryDeleteFactWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/memory/facts/{id}`: forget one fact.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<void> memoryDeleteFact(
    String id,
  ) async {
    final response = await memoryDeleteFactWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `PATCH /api/v1/memory/facts/{id}`: edit text, pillar or importance.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  ///
  /// * [EditFactRequest] editFactRequest (required):
  Future<Response> memoryEditFactWithHttpInfo(
    String id,
    EditFactRequest editFactRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = editFactRequest;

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

  /// `PATCH /api/v1/memory/facts/{id}`: edit text, pillar or importance.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  ///
  /// * [EditFactRequest] editFactRequest (required):
  Future<FactDto?> memoryEditFact(
    String id,
    EditFactRequest editFactRequest,
  ) async {
    final response = await memoryEditFactWithHttpInfo(
      id,
      editFactRequest,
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
        'FactDto',
      ) as FactDto;
    }
    return null;
  }

  /// `GET /api/v1/memory/facts/{id}`: one fact with provenance and pin flag.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<Response> memoryGetFactWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts/{id}'.replaceAll('{id}', id);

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

  /// `GET /api/v1/memory/facts/{id}`: one fact with provenance and pin flag.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<FactDto?> memoryGetFact(
    String id,
  ) async {
    final response = await memoryGetFactWithHttpInfo(
      id,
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
        'FactDto',
      ) as FactDto;
    }
    return null;
  }

  /// `POST /api/v1/memory/facts`: ingest one fact (validated, embedded locally).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [IngestFactRequest] ingestFactRequest (required):
  Future<Response> memoryIngestFactWithHttpInfo(
    IngestFactRequest ingestFactRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts';

    // ignore: prefer_final_locals
    Object? postBody = ingestFactRequest;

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

  /// `POST /api/v1/memory/facts`: ingest one fact (validated, embedded locally).
  ///
  /// Parameters:
  ///
  /// * [IngestFactRequest] ingestFactRequest (required):
  Future<FactDto?> memoryIngestFact(
    IngestFactRequest ingestFactRequest,
  ) async {
    final response = await memoryIngestFactWithHttpInfo(
      ingestFactRequest,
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
        'FactDto',
      ) as FactDto;
    }
    return null;
  }

  /// `GET /api/v1/memory/facts`: hybrid search / list, current truth by default.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] query (required):
  ///   Optional hybrid search query (vector + lexical RRF when present).
  ///
  /// * [String] scope (required):
  ///   `current` (default, `valid_until IS NULL`) or `historical`.
  ///
  /// * [String] pillarKey (required):
  ///   Optional pillar filter.
  ///
  /// * [String] sourceModality (required):
  ///   Optional provenance modality filter.
  ///
  /// * [int] limit (required):
  ///   Optional page size (1–100, default 50).
  Future<Response> memoryListFactsWithHttpInfo(
    String query,
    String scope,
    String pillarKey,
    String sourceModality,
    int limit,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts'
        .replaceAll('{query}', query)
        .replaceAll('{scope}', scope)
        .replaceAll('{pillar_key}', pillarKey)
        .replaceAll('{source_modality}', sourceModality)
        .replaceAll('{limit}', limit.toString());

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

  /// `GET /api/v1/memory/facts`: hybrid search / list, current truth by default.
  ///
  /// Parameters:
  ///
  /// * [String] query (required):
  ///   Optional hybrid search query (vector + lexical RRF when present).
  ///
  /// * [String] scope (required):
  ///   `current` (default, `valid_until IS NULL`) or `historical`.
  ///
  /// * [String] pillarKey (required):
  ///   Optional pillar filter.
  ///
  /// * [String] sourceModality (required):
  ///   Optional provenance modality filter.
  ///
  /// * [int] limit (required):
  ///   Optional page size (1–100, default 50).
  Future<List<FactDto>?> memoryListFacts(
    String query,
    String scope,
    String pillarKey,
    String sourceModality,
    int limit,
  ) async {
    final response = await memoryListFactsWithHttpInfo(
      query,
      scope,
      pillarKey,
      sourceModality,
      limit,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<FactDto>')
              as List)
          .cast<FactDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/memory/facts/{id}/pin`: 1-tap Tier-1 pin (≤ 800 tokens).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<Response> memoryPinFactWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts/{id}/pin'.replaceAll('{id}', id);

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

  /// `POST /api/v1/memory/facts/{id}/pin`: 1-tap Tier-1 pin (≤ 800 tokens).
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<FactDto?> memoryPinFact(
    String id,
  ) async {
    final response = await memoryPinFactWithHttpInfo(
      id,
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
        'FactDto',
      ) as FactDto;
    }
    return null;
  }

  /// `DELETE /api/v1/memory/facts/{id}/pin`: remove a fact from the core block.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<Response> memoryUnpinFactWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory/facts/{id}/pin'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/memory/facts/{id}/pin`: remove a fact from the core block.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Fact id
  Future<FactDto?> memoryUnpinFact(
    String id,
  ) async {
    final response = await memoryUnpinFactWithHttpInfo(
      id,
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
        'FactDto',
      ) as FactDto;
    }
    return null;
  }
}
