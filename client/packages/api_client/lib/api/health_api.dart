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

  /// `POST /api/v1/habits/{habit_id}/activate`: move an incubated habit into `seed` when a Capacity Cap slot is free; otherwise returns the unchanged incubator snapshot with its unlock explanation.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] habitId (required):
  ///   Habit UUID
  ///
  /// * [String] asOf:
  ///   Evaluation date; defaults to today (UTC).
  Future<Response> activateHabitWithHttpInfo(
    String habitId, {
    String? asOf,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/habits/{habit_id}/activate'.replaceAll('{habit_id}', habitId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (asOf != null) {
      queryParams.addAll(_queryParams('', 'as_of', asOf));
    }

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

  /// `POST /api/v1/habits/{habit_id}/activate`: move an incubated habit into `seed` when a Capacity Cap slot is free; otherwise returns the unchanged incubator snapshot with its unlock explanation.
  ///
  /// Parameters:
  ///
  /// * [String] habitId (required):
  ///   Habit UUID
  ///
  /// * [String] asOf:
  ///   Evaluation date; defaults to today (UTC).
  Future<HabitDto?> activateHabit(
    String habitId, {
    String? asOf,
  }) async {
    final response = await activateHabitWithHttpInfo(
      habitId,
      asOf: asOf,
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
        'HabitDto',
      ) as HabitDto;
    }
    return null;
  }

  /// `POST /api/v1/health/regimens/ramadan-mode`: preview or apply the Ramadan fasting timing template (Doc 03 §3.4-12).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [RamadanModeRequest] ramadanModeRequest (required):
  Future<Response> applyRamadanRegimenModeWithHttpInfo(
    RamadanModeRequest ramadanModeRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/ramadan-mode';

    // ignore: prefer_final_locals
    Object? postBody = ramadanModeRequest;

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

  /// `POST /api/v1/health/regimens/ramadan-mode`: preview or apply the Ramadan fasting timing template (Doc 03 §3.4-12).
  ///
  /// Parameters:
  ///
  /// * [RamadanModeRequest] ramadanModeRequest (required):
  Future<RamadanModeResponse?> applyRamadanRegimenMode(
    RamadanModeRequest ramadanModeRequest,
  ) async {
    final response = await applyRamadanRegimenModeWithHttpInfo(
      ramadanModeRequest,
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
        'RamadanModeResponse',
      ) as RamadanModeResponse;
    }
    return null;
  }

  /// `POST /api/v1/habits`: create a BJ Fogg tiny habit; the Capacity Cap routes it to `seed` or `incubator` with unlock criteria (AC1).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateHabitRequest] createHabitRequest (required):
  Future<Response> createHabitWithHttpInfo(
    CreateHabitRequest createHabitRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/habits';

    // ignore: prefer_final_locals
    Object? postBody = createHabitRequest;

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

  /// `POST /api/v1/habits`: create a BJ Fogg tiny habit; the Capacity Cap routes it to `seed` or `incubator` with unlock criteria (AC1).
  ///
  /// Parameters:
  ///
  /// * [CreateHabitRequest] createHabitRequest (required):
  Future<HabitDto?> createHabit(
    CreateHabitRequest createHabitRequest,
  ) async {
    final response = await createHabitWithHttpInfo(
      createHabitRequest,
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
        'HabitDto',
      ) as HabitDto;
    }
    return null;
  }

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

  /// `POST /api/v1/health/regimens`: create one regimen and run the deterministic interaction guard (Doc 03 §3.4-10; fixture #34).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateRegimenRequest] createRegimenRequest (required):
  Future<Response> createHealthRegimenWithHttpInfo(
    CreateRegimenRequest createRegimenRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens';

    // ignore: prefer_final_locals
    Object? postBody = createRegimenRequest;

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

  /// `POST /api/v1/health/regimens`: create one regimen and run the deterministic interaction guard (Doc 03 §3.4-10; fixture #34).
  ///
  /// Parameters:
  ///
  /// * [CreateRegimenRequest] createRegimenRequest (required):
  Future<RegimenMutationResponse?> createHealthRegimen(
    CreateRegimenRequest createRegimenRequest,
  ) async {
    final response = await createHealthRegimenWithHttpInfo(
      createRegimenRequest,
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
        'RegimenMutationResponse',
      ) as RegimenMutationResponse;
    }
    return null;
  }

  /// `POST /api/v1/health/labs/results`: store one lab biomarker result.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateLabResultRequest] createLabResultRequest (required):
  Future<Response> createLabResultWithHttpInfo(
    CreateLabResultRequest createLabResultRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/labs/results';

    // ignore: prefer_final_locals
    Object? postBody = createLabResultRequest;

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

  /// `POST /api/v1/health/labs/results`: store one lab biomarker result.
  ///
  /// Parameters:
  ///
  /// * [CreateLabResultRequest] createLabResultRequest (required):
  Future<LabResultDto?> createLabResult(
    CreateLabResultRequest createLabResultRequest,
  ) async {
    final response = await createLabResultWithHttpInfo(
      createLabResultRequest,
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
        'LabResultDto',
      ) as LabResultDto;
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

  /// `DELETE /api/v1/health/regimens/{regimen_id}`: deactivate one regimen.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  Future<Response> deleteHealthRegimenWithHttpInfo(
    String regimenId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/{regimen_id}'
        .replaceAll('{regimen_id}', regimenId);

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

  /// `DELETE /api/v1/health/regimens/{regimen_id}`: deactivate one regimen.
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  Future<void> deleteHealthRegimen(
    String regimenId,
  ) async {
    final response = await deleteHealthRegimenWithHttpInfo(
      regimenId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `DELETE /api/v1/health/regimens/{regimen_id}/logs/{log_id}`: adherence correction; tenancy-safe 404.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [String] logId (required):
  ///   Regimen log UUID
  Future<Response> deleteHealthRegimenLogWithHttpInfo(
    String regimenId,
    String logId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/{regimen_id}/logs/{log_id}'
        .replaceAll('{regimen_id}', regimenId)
        .replaceAll('{log_id}', logId);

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

  /// `DELETE /api/v1/health/regimens/{regimen_id}/logs/{log_id}`: adherence correction; tenancy-safe 404.
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [String] logId (required):
  ///   Regimen log UUID
  Future<void> deleteHealthRegimenLog(
    String regimenId,
    String logId,
  ) async {
    final response = await deleteHealthRegimenLogWithHttpInfo(
      regimenId,
      logId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `DELETE /api/v1/health/labs/results/{lab_id}`: delete one lab result.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] labId (required):
  ///   Lab result UUID
  Future<Response> deleteLabResultWithHttpInfo(
    String labId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/health/labs/results/{lab_id}'.replaceAll('{lab_id}', labId);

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

  /// `DELETE /api/v1/health/labs/results/{lab_id}`: delete one lab result.
  ///
  /// Parameters:
  ///
  /// * [String] labId (required):
  ///   Lab result UUID
  Future<void> deleteLabResult(
    String labId,
  ) async {
    final response = await deleteLabResultWithHttpInfo(
      labId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/habits/{habit_id}`: one habit with its fresh snapshot.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] habitId (required):
  ///   Habit UUID
  ///
  /// * [String] asOf:
  ///   Evaluation date; defaults to today (UTC).
  Future<Response> getHabitWithHttpInfo(
    String habitId, {
    String? asOf,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/habits/{habit_id}'.replaceAll('{habit_id}', habitId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (asOf != null) {
      queryParams.addAll(_queryParams('', 'as_of', asOf));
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

  /// `GET /api/v1/habits/{habit_id}`: one habit with its fresh snapshot.
  ///
  /// Parameters:
  ///
  /// * [String] habitId (required):
  ///   Habit UUID
  ///
  /// * [String] asOf:
  ///   Evaluation date; defaults to today (UTC).
  Future<HabitDto?> getHabit(
    String habitId, {
    String? asOf,
  }) async {
    final response = await getHabitWithHttpInfo(
      habitId,
      asOf: asOf,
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
        'HabitDto',
      ) as HabitDto;
    }
    return null;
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

  /// `GET /api/v1/health/regimens/{regimen_id}`: one regimen.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  Future<Response> getHealthRegimenWithHttpInfo(
    String regimenId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/{regimen_id}'
        .replaceAll('{regimen_id}', regimenId);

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

  /// `GET /api/v1/health/regimens/{regimen_id}`: one regimen.
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  Future<RegimenDto?> getHealthRegimen(
    String regimenId,
  ) async {
    final response = await getHealthRegimenWithHttpInfo(
      regimenId,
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
        'RegimenDto',
      ) as RegimenDto;
    }
    return null;
  }

  /// `GET /api/v1/health/regimens/stack?date=`: deterministic daily stack, conflicts, proposals, ripple shifts and buffer countdown data.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   ISO date `YYYY-MM-DD`; defaults to today (UTC).
  Future<Response> getHealthRegimenStackWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/stack';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (date != null) {
      queryParams.addAll(_queryParams('', 'date', date));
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

  /// `GET /api/v1/health/regimens/stack?date=`: deterministic daily stack, conflicts, proposals, ripple shifts and buffer countdown data.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   ISO date `YYYY-MM-DD`; defaults to today (UTC).
  Future<DayStackResponse?> getHealthRegimenStack({
    String? date,
  }) async {
    final response = await getHealthRegimenStackWithHttpInfo(
      date: date,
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
        'DayStackResponse',
      ) as DayStackResponse;
    }
    return null;
  }

  /// `GET /api/v1/health/labs/results/{lab_id}`: one lab result.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] labId (required):
  ///   Lab result UUID
  Future<Response> getLabResultWithHttpInfo(
    String labId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/health/labs/results/{lab_id}'.replaceAll('{lab_id}', labId);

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

  /// `GET /api/v1/health/labs/results/{lab_id}`: one lab result.
  ///
  /// Parameters:
  ///
  /// * [String] labId (required):
  ///   Lab result UUID
  Future<LabResultDto?> getLabResult(
    String labId,
  ) async {
    final response = await getLabResultWithHttpInfo(
      labId,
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
        'LabResultDto',
      ) as LabResultDto;
    }
    return null;
  }

  /// `GET /api/v1/health/labs/summary`: doctor-ready Markdown summary.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getLabSummaryWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/labs/summary';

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

  /// `GET /api/v1/health/labs/summary`: doctor-ready Markdown summary.
  Future<LabSummaryResponse?> getLabSummary() async {
    final response = await getLabSummaryWithHttpInfo();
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
        'LabSummaryResponse',
      ) as LabSummaryResponse;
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

  /// `GET /api/v1/habits`: every habit with fresh in-memory snapshots.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] asOf:
  ///   Evaluation date; defaults to today (UTC).
  Future<Response> listHabitsWithHttpInfo({
    String? asOf,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/habits';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (asOf != null) {
      queryParams.addAll(_queryParams('', 'as_of', asOf));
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

  /// `GET /api/v1/habits`: every habit with fresh in-memory snapshots.
  ///
  /// Parameters:
  ///
  /// * [String] asOf:
  ///   Evaluation date; defaults to today (UTC).
  Future<List<HabitDto>?> listHabits({
    String? asOf,
  }) async {
    final response = await listHabitsWithHttpInfo(
      asOf: asOf,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<HabitDto>')
              as List)
          .cast<HabitDto>()
          .toList(growable: false);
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

  /// `GET /api/v1/health/regimens/logs?date=`: this user's logs for one day.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   ISO date `YYYY-MM-DD`; defaults to today (UTC).
  Future<Response> listHealthRegimenLogsWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/logs';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (date != null) {
      queryParams.addAll(_queryParams('', 'date', date));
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

  /// `GET /api/v1/health/regimens/logs?date=`: this user's logs for one day.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   ISO date `YYYY-MM-DD`; defaults to today (UTC).
  Future<List<RegimenLogDto>?> listHealthRegimenLogs({
    String? date,
  }) async {
    final response = await listHealthRegimenLogsWithHttpInfo(
      date: date,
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
              responseBody, 'List<RegimenLogDto>') as List)
          .cast<RegimenLogDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/health/regimens`: this user's regimens.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [bool] active:
  ///   Restrict to active regimens when true.
  Future<Response> listHealthRegimensWithHttpInfo({
    bool? active,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (active != null) {
      queryParams.addAll(_queryParams('', 'active', active));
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

  /// `GET /api/v1/health/regimens`: this user's regimens.
  ///
  /// Parameters:
  ///
  /// * [bool] active:
  ///   Restrict to active regimens when true.
  Future<List<RegimenDto>?> listHealthRegimens({
    bool? active,
  }) async {
    final response = await listHealthRegimensWithHttpInfo(
      active: active,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<RegimenDto>')
              as List)
          .cast<RegimenDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/health/labs/results`: list lab results with optional biomarker/panel filters.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] biomarker:
  ///   Filter by normalized biomarker key.
  ///
  /// * [String] panel:
  ///   Filter by panel name.
  Future<Response> listLabResultsWithHttpInfo({
    String? biomarker,
    String? panel,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/labs/results';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (biomarker != null) {
      queryParams.addAll(_queryParams('', 'biomarker', biomarker));
    }
    if (panel != null) {
      queryParams.addAll(_queryParams('', 'panel', panel));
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

  /// `GET /api/v1/health/labs/results`: list lab results with optional biomarker/panel filters.
  ///
  /// Parameters:
  ///
  /// * [String] biomarker:
  ///   Filter by normalized biomarker key.
  ///
  /// * [String] panel:
  ///   Filter by panel name.
  Future<ListLabResultsResponse?> listLabResults({
    String? biomarker,
    String? panel,
  }) async {
    final response = await listLabResultsWithHttpInfo(
      biomarker: biomarker,
      panel: panel,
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
        'ListLabResultsResponse',
      ) as ListLabResultsResponse;
    }
    return null;
  }

  /// `POST /api/v1/habits/{habit_id}/logs`: idempotent check-in; replays the 21-day exponential momentum and emits `habit.missed_consecutive` (AC2).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] habitId (required):
  ///   Habit UUID
  ///
  /// * [LogHabitRequest] logHabitRequest (required):
  Future<Response> logHabitWithHttpInfo(
    String habitId,
    LogHabitRequest logHabitRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/habits/{habit_id}/logs'.replaceAll('{habit_id}', habitId);

    // ignore: prefer_final_locals
    Object? postBody = logHabitRequest;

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

  /// `POST /api/v1/habits/{habit_id}/logs`: idempotent check-in; replays the 21-day exponential momentum and emits `habit.missed_consecutive` (AC2).
  ///
  /// Parameters:
  ///
  /// * [String] habitId (required):
  ///   Habit UUID
  ///
  /// * [LogHabitRequest] logHabitRequest (required):
  Future<HabitDto?> logHabit(
    String habitId,
    LogHabitRequest logHabitRequest,
  ) async {
    final response = await logHabitWithHttpInfo(
      habitId,
      logHabitRequest,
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
        'HabitDto',
      ) as HabitDto;
    }
    return null;
  }

  /// `POST /api/v1/health/regimens/{regimen_id}/logs`: idempotent dose log with stock decrement, fasted buffer target and late-dose ripple shift (fixtures #33, #35, #36).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [LogDoseRequest] logDoseRequest (required):
  Future<Response> logHealthRegimenDoseWithHttpInfo(
    String regimenId,
    LogDoseRequest logDoseRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/{regimen_id}/logs'
        .replaceAll('{regimen_id}', regimenId);

    // ignore: prefer_final_locals
    Object? postBody = logDoseRequest;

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

  /// `POST /api/v1/health/regimens/{regimen_id}/logs`: idempotent dose log with stock decrement, fasted buffer target and late-dose ripple shift (fixtures #33, #35, #36).
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [LogDoseRequest] logDoseRequest (required):
  Future<LogDoseResponse?> logHealthRegimenDose(
    String regimenId,
    LogDoseRequest logDoseRequest,
  ) async {
    final response = await logHealthRegimenDoseWithHttpInfo(
      regimenId,
      logDoseRequest,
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
        'LogDoseResponse',
      ) as LogDoseResponse;
    }
    return null;
  }

  /// `POST /api/v1/health/regimens/{regimen_id}/restock`: 1-tap pharmacy restock (fixture #36).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [RestockRequest] restockRequest (required):
  Future<Response> restockHealthRegimenWithHttpInfo(
    String regimenId,
    RestockRequest restockRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/{regimen_id}/restock'
        .replaceAll('{regimen_id}', regimenId);

    // ignore: prefer_final_locals
    Object? postBody = restockRequest;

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

  /// `POST /api/v1/health/regimens/{regimen_id}/restock`: 1-tap pharmacy restock (fixture #36).
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [RestockRequest] restockRequest (required):
  Future<RegimenDto?> restockHealthRegimen(
    String regimenId,
    RestockRequest restockRequest,
  ) async {
    final response = await restockHealthRegimenWithHttpInfo(
      regimenId,
      restockRequest,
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
        'RegimenDto',
      ) as RegimenDto;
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

  /// `PATCH /api/v1/health/regimens/{regimen_id}`: partial update and re-run the interaction guard.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [UpdateRegimenRequest] updateRegimenRequest (required):
  Future<Response> updateHealthRegimenWithHttpInfo(
    String regimenId,
    UpdateRegimenRequest updateRegimenRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/health/regimens/{regimen_id}'
        .replaceAll('{regimen_id}', regimenId);

    // ignore: prefer_final_locals
    Object? postBody = updateRegimenRequest;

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

  /// `PATCH /api/v1/health/regimens/{regimen_id}`: partial update and re-run the interaction guard.
  ///
  /// Parameters:
  ///
  /// * [String] regimenId (required):
  ///   Regimen UUID
  ///
  /// * [UpdateRegimenRequest] updateRegimenRequest (required):
  Future<RegimenMutationResponse?> updateHealthRegimen(
    String regimenId,
    UpdateRegimenRequest updateRegimenRequest,
  ) async {
    final response = await updateHealthRegimenWithHttpInfo(
      regimenId,
      updateRegimenRequest,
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
        'RegimenMutationResponse',
      ) as RegimenMutationResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/health/labs/results/{lab_id}`: partial lab-result update.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] labId (required):
  ///   Lab result UUID
  ///
  /// * [UpdateLabResultRequest] updateLabResultRequest (required):
  Future<Response> updateLabResultWithHttpInfo(
    String labId,
    UpdateLabResultRequest updateLabResultRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/health/labs/results/{lab_id}'.replaceAll('{lab_id}', labId);

    // ignore: prefer_final_locals
    Object? postBody = updateLabResultRequest;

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

  /// `PATCH /api/v1/health/labs/results/{lab_id}`: partial lab-result update.
  ///
  /// Parameters:
  ///
  /// * [String] labId (required):
  ///   Lab result UUID
  ///
  /// * [UpdateLabResultRequest] updateLabResultRequest (required):
  Future<LabResultDto?> updateLabResult(
    String labId,
    UpdateLabResultRequest updateLabResultRequest,
  ) async {
    final response = await updateLabResultWithHttpInfo(
      labId,
      updateLabResultRequest,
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
        'LabResultDto',
      ) as LabResultDto;
    }
    return null;
  }
}
