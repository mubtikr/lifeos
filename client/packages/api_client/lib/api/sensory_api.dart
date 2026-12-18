//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SensoryApi {
  SensoryApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/people/{id}/brief` (5-second pre-meeting recall).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Relationship id
  Future<Response> personBriefWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/people/{id}/brief'.replaceAll('{id}', id);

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

  /// `GET /api/v1/people/{id}/brief` (5-second pre-meeting recall).
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Relationship id
  Future<BriefDto?> personBrief(
    String id,
  ) async {
    final response = await personBriefWithHttpInfo(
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
        'BriefDto',
      ) as BriefDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/proposals/{id}/approve`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Sensory proposal id
  Future<Response> sensoryApproveProposalWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/sensory/proposals/{id}/approve'.replaceAll('{id}', id);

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

  /// `POST /api/v1/sensory/proposals/{id}/approve`.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Sensory proposal id
  Future<SensoryProposalDto?> sensoryApproveProposal(
    String id,
  ) async {
    final response = await sensoryApproveProposalWithHttpInfo(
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
        'SensoryProposalDto',
      ) as SensoryProposalDto;
    }
    return null;
  }

  /// `GET /api/v1/sensory/dashboard`.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> sensoryDashboardWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/dashboard';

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

  /// `GET /api/v1/sensory/dashboard`.
  Future<SensoryDashboardDto?> sensoryDashboard() async {
    final response = await sensoryDashboardWithHttpInfo();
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
        'SensoryDashboardDto',
      ) as SensoryDashboardDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/forget-last-5-minutes`.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> sensoryForgetLastFiveMinutesWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/forget-last-5-minutes';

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

  /// `POST /api/v1/sensory/forget-last-5-minutes`.
  Future<PrivacyActionDto?> sensoryForgetLastFiveMinutes() async {
    final response = await sensoryForgetLastFiveMinutesWithHttpInfo();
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
        'PrivacyActionDto',
      ) as PrivacyActionDto;
    }
    return null;
  }

  /// `GET /api/v1/sensory/preferences`.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> sensoryGetPreferencesWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/preferences';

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

  /// `GET /api/v1/sensory/preferences`.
  Future<SensoryPreferencesDto?> sensoryGetPreferences() async {
    final response = await sensoryGetPreferencesWithHttpInfo();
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
        'SensoryPreferencesDto',
      ) as SensoryPreferencesDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/ingest` (chunked Opus REST ingest, idempotent).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [IngestRequest] ingestRequest (required):
  Future<Response> sensoryIngestWithHttpInfo(
    IngestRequest ingestRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/ingest';

    // ignore: prefer_final_locals
    Object? postBody = ingestRequest;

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

  /// `POST /api/v1/sensory/ingest` (chunked Opus REST ingest, idempotent).
  ///
  /// Parameters:
  ///
  /// * [IngestRequest] ingestRequest (required):
  Future<IngestOutcomeDto?> sensoryIngest(
    IngestRequest ingestRequest,
  ) async {
    final response = await sensoryIngestWithHttpInfo(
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
        'IngestOutcomeDto',
      ) as IngestOutcomeDto;
    }
    return null;
  }

  /// `GET /api/v1/sensory/ingest/ws` (authenticated WS ingest).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> sensoryIngestWsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/ingest/ws';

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

  /// `GET /api/v1/sensory/ingest/ws` (authenticated WS ingest).
  Future<void> sensoryIngestWs() async {
    final response = await sensoryIngestWsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/sensory/commitments`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId:
  ///   Filter by person
  ///
  /// * [String] direction:
  ///   owed_by_me or waiting_for
  Future<Response> sensoryListCommitmentsWithHttpInfo({
    String? relationshipId,
    String? direction,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/commitments';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (relationshipId != null) {
      queryParams.addAll(_queryParams('', 'relationship_id', relationshipId));
    }
    if (direction != null) {
      queryParams.addAll(_queryParams('', 'direction', direction));
    }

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

  /// `GET /api/v1/sensory/commitments`.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId:
  ///   Filter by person
  ///
  /// * [String] direction:
  ///   owed_by_me or waiting_for
  Future<List<CommitmentDto>?> sensoryListCommitments({
    String? relationshipId,
    String? direction,
  }) async {
    final response = await sensoryListCommitmentsWithHttpInfo(
      relationshipId: relationshipId,
      direction: direction,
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
              responseBody, 'List<CommitmentDto>') as List)
          .cast<CommitmentDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/sensory/proposals`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] status:
  ///   Filter by status
  Future<Response> sensoryListProposalsWithHttpInfo({
    String? status,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/proposals';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
    }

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

  /// `GET /api/v1/sensory/proposals`.
  ///
  /// Parameters:
  ///
  /// * [String] status:
  ///   Filter by status
  Future<List<SensoryProposalDto>?> sensoryListProposals({
    String? status,
  }) async {
    final response = await sensoryListProposalsWithHttpInfo(
      status: status,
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
              responseBody, 'List<SensoryProposalDto>') as List)
          .cast<SensoryProposalDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/sensory/livekit/token`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [LiveKitTokenRequest] liveKitTokenRequest (required):
  Future<Response> sensoryLivekitTokenWithHttpInfo(
    LiveKitTokenRequest liveKitTokenRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/livekit/token';

    // ignore: prefer_final_locals
    Object? postBody = liveKitTokenRequest;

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

  /// `POST /api/v1/sensory/livekit/token`.
  ///
  /// Parameters:
  ///
  /// * [LiveKitTokenRequest] liveKitTokenRequest (required):
  Future<LiveKitTokenDto?> sensoryLivekitToken(
    LiveKitTokenRequest liveKitTokenRequest,
  ) async {
    final response = await sensoryLivekitTokenWithHttpInfo(
      liveKitTokenRequest,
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
        'LiveKitTokenDto',
      ) as LiveKitTokenDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/pause`.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> sensoryPauseListeningWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/pause';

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

  /// `POST /api/v1/sensory/pause`.
  Future<PrivacyActionDto?> sensoryPauseListening() async {
    final response = await sensoryPauseListeningWithHttpInfo();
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
        'PrivacyActionDto',
      ) as PrivacyActionDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/devices`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [RegisterDeviceRequest] registerDeviceRequest (required):
  Future<Response> sensoryRegisterDeviceWithHttpInfo(
    RegisterDeviceRequest registerDeviceRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/devices';

    // ignore: prefer_final_locals
    Object? postBody = registerDeviceRequest;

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

  /// `POST /api/v1/sensory/devices`.
  ///
  /// Parameters:
  ///
  /// * [RegisterDeviceRequest] registerDeviceRequest (required):
  Future<SensoryDeviceDto?> sensoryRegisterDevice(
    RegisterDeviceRequest registerDeviceRequest,
  ) async {
    final response = await sensoryRegisterDeviceWithHttpInfo(
      registerDeviceRequest,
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
        'SensoryDeviceDto',
      ) as SensoryDeviceDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/resume`.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> sensoryResumeListeningWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/resume';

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

  /// `POST /api/v1/sensory/resume`.
  Future<PrivacyActionDto?> sensoryResumeListening() async {
    final response = await sensoryResumeListeningWithHttpInfo();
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
        'PrivacyActionDto',
      ) as PrivacyActionDto;
    }
    return null;
  }

  /// `POST /api/v1/sensory/relationships/{id}/voiceprint`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Relationship id
  ///
  /// * [SpeakerProfileRequest] speakerProfileRequest (required):
  Future<Response> sensorySaveVoiceprintWithHttpInfo(
    String id,
    SpeakerProfileRequest speakerProfileRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/sensory/relationships/{id}/voiceprint'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = speakerProfileRequest;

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

  /// `POST /api/v1/sensory/relationships/{id}/voiceprint`.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Relationship id
  ///
  /// * [SpeakerProfileRequest] speakerProfileRequest (required):
  Future<SpeakerProfileResponse?> sensorySaveVoiceprint(
    String id,
    SpeakerProfileRequest speakerProfileRequest,
  ) async {
    final response = await sensorySaveVoiceprintWithHttpInfo(
      id,
      speakerProfileRequest,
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
        'SpeakerProfileResponse',
      ) as SpeakerProfileResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/sensory/devices/{id}`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Sensory device id
  ///
  /// * [UpdateDeviceRequest] updateDeviceRequest (required):
  Future<Response> sensoryUpdateDeviceWithHttpInfo(
    String id,
    UpdateDeviceRequest updateDeviceRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/devices/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateDeviceRequest;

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

  /// `PATCH /api/v1/sensory/devices/{id}`.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Sensory device id
  ///
  /// * [UpdateDeviceRequest] updateDeviceRequest (required):
  Future<SensoryDeviceDto?> sensoryUpdateDevice(
    String id,
    UpdateDeviceRequest updateDeviceRequest,
  ) async {
    final response = await sensoryUpdateDeviceWithHttpInfo(
      id,
      updateDeviceRequest,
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
        'SensoryDeviceDto',
      ) as SensoryDeviceDto;
    }
    return null;
  }

  /// `PUT /api/v1/sensory/preferences`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [UpdatePreferencesRequest] updatePreferencesRequest (required):
  Future<Response> sensoryUpdatePreferencesWithHttpInfo(
    UpdatePreferencesRequest updatePreferencesRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/sensory/preferences';

    // ignore: prefer_final_locals
    Object? postBody = updatePreferencesRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PUT /api/v1/sensory/preferences`.
  ///
  /// Parameters:
  ///
  /// * [UpdatePreferencesRequest] updatePreferencesRequest (required):
  Future<SensoryPreferencesDto?> sensoryUpdatePreferences(
    UpdatePreferencesRequest updatePreferencesRequest,
  ) async {
    final response = await sensoryUpdatePreferencesWithHttpInfo(
      updatePreferencesRequest,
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
        'SensoryPreferencesDto',
      ) as SensoryPreferencesDto;
    }
    return null;
  }
}
