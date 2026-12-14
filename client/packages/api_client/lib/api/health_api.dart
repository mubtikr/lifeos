//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HealthApi {
  HealthApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/health/conditions`: store one chronic/temporary condition.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateConditionRequest] createConditionRequest (required):
  Future<Response> createHealthConditionWithHttpInfo(
    CreateConditionRequest createConditionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/conditions';

    // ignore: prefer_final_locals
    Object? postBody = createConditionRequest;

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

  /// `POST /api/v1/health/conditions`: store one chronic/temporary condition.
  ///
  /// Parameters:
  ///
  /// * [CreateConditionRequest] createConditionRequest (required):
  Future<ConditionDto?> createHealthCondition(
    CreateConditionRequest createConditionRequest,
  ) async {
    final response = await createHealthConditionWithHttpInfo(
      createConditionRequest,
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
        'ConditionDto',
      ) as ConditionDto;
    }
    return null;
  }

  /// `DELETE /api/v1/health/conditions/{id}`: remove one condition.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] conditionId (required):
  ///   Condition UUID
  Future<Response> deleteHealthConditionWithHttpInfo(
    String conditionId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/conditions/{condition_id}'
        .replaceAll('{condition_id}', conditionId);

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

  /// `DELETE /api/v1/health/conditions/{id}`: remove one condition.
  ///
  /// Parameters:
  ///
  /// * [String] conditionId (required):
  ///   Condition UUID
  Future<void> deleteHealthCondition(
    String conditionId,
  ) async {
    final response = await deleteHealthConditionWithHttpInfo(
      conditionId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/health/conditions/{id}`: one stored condition.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] conditionId (required):
  ///   Condition UUID
  Future<Response> getHealthConditionWithHttpInfo(
    String conditionId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/conditions/{condition_id}'
        .replaceAll('{condition_id}', conditionId);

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

  /// `GET /api/v1/health/conditions/{id}`: one stored condition.
  ///
  /// Parameters:
  ///
  /// * [String] conditionId (required):
  ///   Condition UUID
  Future<ConditionDto?> getHealthCondition(
    String conditionId,
  ) async {
    final response = await getHealthConditionWithHttpInfo(
      conditionId,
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
        'ConditionDto',
      ) as ConditionDto;
    }
    return null;
  }

  /// `GET /api/v1/health/conditions/contraindications`: structured safety rules for System 2 ranking (AC2).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> healthContraindicationsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/conditions/contraindications';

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

  /// `GET /api/v1/health/conditions/contraindications`: structured safety rules for System 2 ranking (AC2).
  Future<List<ContraindicationDto>?> healthContraindications() async {
    final response = await healthContraindicationsWithHttpInfo();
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
              responseBody, 'List<ContraindicationDto>') as List)
          .cast<ContraindicationDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/integrations/biometrics/ingest`: idempotent batch ingest (AC1). Emits `biometric.synced` once per batch that persists rows.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 06 §2.3-5)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [IngestRequest] ingestRequest (required):
  Future<Response> ingestBiometricsWithHttpInfo(
    String idempotencyKey,
    String xDeviceId,
    IngestRequest ingestRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/integrations/biometrics/ingest';

    // ignore: prefer_final_locals
    Object? postBody = ingestRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    headerParams[r'X-Device-Id'] = parameterToString(xDeviceId);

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

  /// `POST /api/v1/integrations/biometrics/ingest`: idempotent batch ingest (AC1). Emits `biometric.synced` once per batch that persists rows.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 06 §2.3-5)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [IngestRequest] ingestRequest (required):
  Future<IngestResponse?> ingestBiometrics(
    String idempotencyKey,
    String xDeviceId,
    IngestRequest ingestRequest,
  ) async {
    final response = await ingestBiometricsWithHttpInfo(
      idempotencyKey,
      xDeviceId,
      ingestRequest,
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
        'IngestResponse',
      ) as IngestResponse;
    }
    return null;
  }

  /// `GET /api/v1/health/conditions`: this user's conditions, newest first.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listHealthConditionsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/conditions';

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

  /// `GET /api/v1/health/conditions`: this user's conditions, newest first.
  Future<List<ConditionDto>?> listHealthConditions() async {
    final response = await listHealthConditionsWithHttpInfo();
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
              responseBody, 'List<ConditionDto>') as List)
          .cast<ConditionDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `PATCH /api/v1/health/conditions/{id}`: partial update.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] conditionId (required):
  ///   Condition UUID
  ///
  /// * [UpdateConditionRequest] updateConditionRequest (required):
  Future<Response> updateHealthConditionWithHttpInfo(
    String conditionId,
    UpdateConditionRequest updateConditionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/conditions/{condition_id}'
        .replaceAll('{condition_id}', conditionId);

    // ignore: prefer_final_locals
    Object? postBody = updateConditionRequest;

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

  /// `PATCH /api/v1/health/conditions/{id}`: partial update.
  ///
  /// Parameters:
  ///
  /// * [String] conditionId (required):
  ///   Condition UUID
  ///
  /// * [UpdateConditionRequest] updateConditionRequest (required):
  Future<ConditionDto?> updateHealthCondition(
    String conditionId,
    UpdateConditionRequest updateConditionRequest,
  ) async {
    final response = await updateHealthConditionWithHttpInfo(
      conditionId,
      updateConditionRequest,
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
        'ConditionDto',
      ) as ConditionDto;
    }
    return null;
  }
}
