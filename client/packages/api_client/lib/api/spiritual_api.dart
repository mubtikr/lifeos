//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SpiritualApi {
  SpiritualApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/spiritual/relationships`: create one relative (care notes encrypted at rest).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateRelationshipRequest] createRelationshipRequest (required):
  Future<Response> createRelationshipWithHttpInfo(
    CreateRelationshipRequest createRelationshipRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships';

    // ignore: prefer_final_locals
    Object? postBody = createRelationshipRequest;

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

  /// `POST /api/v1/spiritual/relationships`: create one relative (care notes encrypted at rest).
  ///
  /// Parameters:
  ///
  /// * [CreateRelationshipRequest] createRelationshipRequest (required):
  Future<RelationshipDto?> createRelationship(
    CreateRelationshipRequest createRelationshipRequest,
  ) async {
    final response = await createRelationshipWithHttpInfo(
      createRelationshipRequest,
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
        'RelationshipDto',
      ) as RelationshipDto;
    }
    return null;
  }

  /// `DELETE /api/v1/spiritual/relationships/{relationship_id}`: delete one relationship and its interaction history (ON DELETE CASCADE).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<Response> deleteRelationshipWithHttpInfo(
    String relationshipId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/{relationship_id}'
        .replaceAll('{relationship_id}', relationshipId);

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

  /// `DELETE /api/v1/spiritual/relationships/{relationship_id}`: delete one relationship and its interaction history (ON DELETE CASCADE).
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<void> deleteRelationship(
    String relationshipId,
  ) async {
    final response = await deleteRelationshipWithHttpInfo(
      relationshipId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/spiritual/relationships/{relationship_id}`: one relationship.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<Response> getRelationshipWithHttpInfo(
    String relationshipId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/{relationship_id}'
        .replaceAll('{relationship_id}', relationshipId);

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

  /// `GET /api/v1/spiritual/relationships/{relationship_id}`: one relationship.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<RelationshipDto?> getRelationship(
    String relationshipId,
  ) async {
    final response = await getRelationshipWithHttpInfo(
      relationshipId,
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
        'RelationshipDto',
      ) as RelationshipDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/prayer-logs`: this user's logs in `[from, to]` (defaults: last 30 days ending today UTC).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start date `YYYY-MM-DD`; defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Inclusive end date `YYYY-MM-DD`; defaults to today (UTC).
  Future<Response> listPrayerLogsWithHttpInfo({
    String? from,
    String? to,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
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

  /// `GET /api/v1/spiritual/prayer-logs`: this user's logs in `[from, to]` (defaults: last 30 days ending today UTC).
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start date `YYYY-MM-DD`; defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Inclusive end date `YYYY-MM-DD`; defaults to today (UTC).
  Future<List<PrayerLogDto>?> listPrayerLogs({
    String? from,
    String? to,
  }) async {
    final response = await listPrayerLogsWithHttpInfo(
      from: from,
      to: to,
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
              responseBody, 'List<PrayerLogDto>') as List)
          .cast<PrayerLogDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships/{relationship_id}/interactions`: interaction history, newest first.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<Response> listRelationshipInteractionsWithHttpInfo(
    String relationshipId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/spiritual/relationships/{relationship_id}/interactions'
            .replaceAll('{relationship_id}', relationshipId);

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

  /// `GET /api/v1/spiritual/relationships/{relationship_id}/interactions`: interaction history, newest first.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<List<InteractionDto>?> listRelationshipInteractions(
    String relationshipId,
  ) async {
    final response = await listRelationshipInteractionsWithHttpInfo(
      relationshipId,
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
              responseBody, 'List<InteractionDto>') as List)
          .cast<InteractionDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships`: this user's relationships with decrypted care notes.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listRelationshipsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships';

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

  /// `GET /api/v1/spiritual/relationships`: this user's relationships with decrypted care notes.
  Future<List<RelationshipDto>?> listRelationships() async {
    final response = await listRelationshipsWithHttpInfo();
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
              responseBody, 'List<RelationshipDto>') as List)
          .cast<RelationshipDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/deen/tiny-habits`: Quran/Adhkar micro-habit presets (Doc 02 §6.2-5).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listTinyHabitsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/deen/tiny-habits';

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

  /// `GET /api/v1/spiritual/deen/tiny-habits`: Quran/Adhkar micro-habit presets (Doc 02 §6.2-5).
  Future<List<TinyHabitPresetDto>?> listTinyHabits() async {
    final response = await listTinyHabitsWithHttpInfo();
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
              responseBody, 'List<TinyHabitPresetDto>') as List)
          .cast<TinyHabitPresetDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/spiritual/prayer-logs`: idempotent prayer log on `client_event_id`. 201 when persisted, 200 when a replay returned the stored row.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [LogPrayerRequest] logPrayerRequest (required):
  Future<Response> logPrayerWithHttpInfo(
    LogPrayerRequest logPrayerRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs';

    // ignore: prefer_final_locals
    Object? postBody = logPrayerRequest;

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

  /// `POST /api/v1/spiritual/prayer-logs`: idempotent prayer log on `client_event_id`. 201 when persisted, 200 when a replay returned the stored row.
  ///
  /// Parameters:
  ///
  /// * [LogPrayerRequest] logPrayerRequest (required):
  Future<LogPrayerResponse?> logPrayer(
    LogPrayerRequest logPrayerRequest,
  ) async {
    final response = await logPrayerWithHttpInfo(
      logPrayerRequest,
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
        'LogPrayerResponse',
      ) as LogPrayerResponse;
    }
    return null;
  }

  /// `POST /api/v1/spiritual/relationships/{relationship_id}/interactions`: 1-tap interaction logging (visit / call / message / gift); bumps `last_contact_at` monotonically.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [LogInteractionRequest] logInteractionRequest (required):
  Future<Response> logRelationshipInteractionWithHttpInfo(
    String relationshipId,
    LogInteractionRequest logInteractionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/spiritual/relationships/{relationship_id}/interactions'
            .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody = logInteractionRequest;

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

  /// `POST /api/v1/spiritual/relationships/{relationship_id}/interactions`: 1-tap interaction logging (visit / call / message / gift); bumps `last_contact_at` monotonically.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [LogInteractionRequest] logInteractionRequest (required):
  Future<InteractionDto?> logRelationshipInteraction(
    String relationshipId,
    LogInteractionRequest logInteractionRequest,
  ) async {
    final response = await logRelationshipInteractionWithHttpInfo(
      relationshipId,
      logInteractionRequest,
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
        'InteractionDto',
      ) as InteractionDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/prayer-analytics`: weekly consistency heat-strip plus the non-judgmental bedtime (> 01:00) vs missed Fajr rates.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [int] days:
  ///   Look-back window in days (1–90); defaults to 7.
  Future<Response> prayerAnalyticsWithHttpInfo({
    int? days,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-analytics';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (days != null) {
      queryParams.addAll(_queryParams('', 'days', days));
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

  /// `GET /api/v1/spiritual/prayer-analytics`: weekly consistency heat-strip plus the non-judgmental bedtime (> 01:00) vs missed Fajr rates.
  ///
  /// Parameters:
  ///
  /// * [int] days:
  ///   Look-back window in days (1–90); defaults to 7.
  Future<PrayerAnalyticsResponse?> prayerAnalytics({
    int? days,
  }) async {
    final response = await prayerAnalyticsWithHttpInfo(
      days: days,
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
        'PrayerAnalyticsResponse',
      ) as PrayerAnalyticsResponse;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships/cadence`: cadence board with computed floor status per contact.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> relationshipCadenceBoardWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/cadence';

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

  /// `GET /api/v1/spiritual/relationships/cadence`: cadence board with computed floor status per contact.
  Future<List<CadenceEntryDto>?> relationshipCadenceBoard() async {
    final response = await relationshipCadenceBoardWithHttpInfo();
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
              responseBody, 'List<CadenceEntryDto>') as List)
          .cast<CadenceEntryDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/spiritual/relationships/floor-check`: run the Floor Guard for this user's guarded ties now (mirrors the daily runtime).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> relationshipFloorCheckWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/floor-check';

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

  /// `POST /api/v1/spiritual/relationships/floor-check`: run the Floor Guard for this user's guarded ties now (mirrors the daily runtime).
  Future<FloorCheckResponse?> relationshipFloorCheck() async {
    final response = await relationshipFloorCheckWithHttpInfo();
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
        'FloorCheckResponse',
      ) as FloorCheckResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/spiritual/relationships/{relationship_id}`: partial update.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [UpdateRelationshipRequest] updateRelationshipRequest (required):
  Future<Response> updateRelationshipWithHttpInfo(
    String relationshipId,
    UpdateRelationshipRequest updateRelationshipRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/{relationship_id}'
        .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody = updateRelationshipRequest;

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

  /// `PATCH /api/v1/spiritual/relationships/{relationship_id}`: partial update.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [UpdateRelationshipRequest] updateRelationshipRequest (required):
  Future<RelationshipDto?> updateRelationship(
    String relationshipId,
    UpdateRelationshipRequest updateRelationshipRequest,
  ) async {
    final response = await updateRelationshipWithHttpInfo(
      relationshipId,
      updateRelationshipRequest,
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
        'RelationshipDto',
      ) as RelationshipDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/zakat/hawl`: stateless Zakat Lunar Hawl Calculator over exact `NUMERIC(18,4)` liquid zakatable assets from Module 4 Finance.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] anchorDate (required):
  ///   Hawl anchor date `YYYY-MM-DD` (date the lunar year started).
  ///
  /// * [String] nisabEgp (required):
  ///   User-supplied nisab threshold in EGP, exact decimal string.
  Future<Response> zakatHawlReportWithHttpInfo(
    String anchorDate,
    String nisabEgp,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/zakat/hawl';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'anchor_date', anchorDate));
    queryParams.addAll(_queryParams('', 'nisab_egp', nisabEgp));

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

  /// `GET /api/v1/spiritual/zakat/hawl`: stateless Zakat Lunar Hawl Calculator over exact `NUMERIC(18,4)` liquid zakatable assets from Module 4 Finance.
  ///
  /// Parameters:
  ///
  /// * [String] anchorDate (required):
  ///   Hawl anchor date `YYYY-MM-DD` (date the lunar year started).
  ///
  /// * [String] nisabEgp (required):
  ///   User-supplied nisab threshold in EGP, exact decimal string.
  Future<ZakatHawlResponse?> zakatHawlReport(
    String anchorDate,
    String nisabEgp,
  ) async {
    final response = await zakatHawlReportWithHttpInfo(
      anchorDate,
      nisabEgp,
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
        'ZakatHawlResponse',
      ) as ZakatHawlResponse;
    }
    return null;
  }
}
