//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TimeFocusApi {
  TimeFocusApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/highlights/today?date=`: the day's Highlight, when locked.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Day YYYY-MM-DD; defaults to today in the user's timezone
  Future<Response> highlightsGetTodayWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/highlights/today';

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

  /// `GET /api/v1/highlights/today?date=`: the day's Highlight, when locked.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Day YYYY-MM-DD; defaults to today in the user's timezone
  Future<HighlightDayResponse?> highlightsGetToday({
    String? date,
  }) async {
    final response = await highlightsGetTodayWithHttpInfo(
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
        'HighlightDayResponse',
      ) as HighlightDayResponse;
    }
    return null;
  }

  /// `POST /api/v1/highlights/today`: locks (or re-locks) the day's single Highlight and emits `highlight.locked`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [LockHighlightRequest] lockHighlightRequest (required):
  Future<Response> highlightsLockTodayWithHttpInfo(
    String idempotencyKey,
    String xDeviceId,
    LockHighlightRequest lockHighlightRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/highlights/today';

    // ignore: prefer_final_locals
    Object? postBody = lockHighlightRequest;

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

  /// `POST /api/v1/highlights/today`: locks (or re-locks) the day's single Highlight and emits `highlight.locked`.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [LockHighlightRequest] lockHighlightRequest (required):
  Future<HighlightResponse?> highlightsLockToday(
    String idempotencyKey,
    String xDeviceId,
    LockHighlightRequest lockHighlightRequest,
  ) async {
    final response = await highlightsLockTodayWithHttpInfo(
      idempotencyKey,
      xDeviceId,
      lockHighlightRequest,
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
        'HighlightResponse',
      ) as HighlightResponse;
    }
    return null;
  }

  /// `GET /api/v1/highlights/range?from&to`: Highlights in a bounded range.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from (required):
  ///   Inclusive start day YYYY-MM-DD
  ///
  /// * [String] to (required):
  ///   Inclusive end day YYYY-MM-DD
  Future<Response> highlightsRangeWithHttpInfo(
    String from,
    String to,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/highlights/range';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'from', from));
    queryParams.addAll(_queryParams('', 'to', to));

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

  /// `GET /api/v1/highlights/range?from&to`: Highlights in a bounded range.
  ///
  /// Parameters:
  ///
  /// * [String] from (required):
  ///   Inclusive start day YYYY-MM-DD
  ///
  /// * [String] to (required):
  ///   Inclusive end day YYYY-MM-DD
  Future<HighlightRangeResponse?> highlightsRange(
    String from,
    String to,
  ) async {
    final response = await highlightsRangeWithHttpInfo(
      from,
      to,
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
        'HighlightRangeResponse',
      ) as HighlightRangeResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/highlights/today`: optimistic-version edit; completing the Highlight emits `highlight.completed`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [UpdateHighlightRequest] updateHighlightRequest (required):
  Future<Response> highlightsUpdateTodayWithHttpInfo(
    UpdateHighlightRequest updateHighlightRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/highlights/today';

    // ignore: prefer_final_locals
    Object? postBody = updateHighlightRequest;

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

  /// `PATCH /api/v1/highlights/today`: optimistic-version edit; completing the Highlight emits `highlight.completed`.
  ///
  /// Parameters:
  ///
  /// * [UpdateHighlightRequest] updateHighlightRequest (required):
  Future<HighlightResponse?> highlightsUpdateToday(
    UpdateHighlightRequest updateHighlightRequest,
  ) async {
    final response = await highlightsUpdateTodayWithHttpInfo(
      updateHighlightRequest,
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
        'HighlightResponse',
      ) as HighlightResponse;
    }
    return null;
  }

  /// `POST /api/v1/laser/bypass-events`: idempotent bypass-event persistence on `(user, client_event_id)` with active-session linking.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [BypassEventRequest] bypassEventRequest (required):
  Future<Response> laserBypassEventCreateWithHttpInfo(
    BypassEventRequest bypassEventRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/bypass-events';

    // ignore: prefer_final_locals
    Object? postBody = bypassEventRequest;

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

  /// `POST /api/v1/laser/bypass-events`: idempotent bypass-event persistence on `(user, client_event_id)` with active-session linking.
  ///
  /// Parameters:
  ///
  /// * [BypassEventRequest] bypassEventRequest (required):
  Future<BypassEventResponse?> laserBypassEventCreate(
    BypassEventRequest bypassEventRequest,
  ) async {
    final response = await laserBypassEventCreateWithHttpInfo(
      bypassEventRequest,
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
        'BypassEventResponse',
      ) as BypassEventResponse;
    }
    return null;
  }

  /// `GET /api/v1/laser/bypass-events?from&to`: bypass events newest first.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Range start instant (RFC 3339); defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Range end instant (RFC 3339); defaults to now.
  Future<Response> laserBypassEventsListWithHttpInfo({
    String? from,
    String? to,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/bypass-events';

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

  /// `GET /api/v1/laser/bypass-events?from&to`: bypass events newest first.
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Range start instant (RFC 3339); defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Range end instant (RFC 3339); defaults to now.
  Future<BypassEventListResponse?> laserBypassEventsList({
    String? from,
    String? to,
  }) async {
    final response = await laserBypassEventsListWithHttpInfo(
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
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'BypassEventListResponse',
      ) as BypassEventListResponse;
    }
    return null;
  }

  /// `GET /api/v1/laser/bypass-events/summary?from&to`: aggregated counts.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Range start instant (RFC 3339); defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Range end instant (RFC 3339); defaults to now.
  Future<Response> laserBypassEventsSummaryWithHttpInfo({
    String? from,
    String? to,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/bypass-events/summary';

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

  /// `GET /api/v1/laser/bypass-events/summary?from&to`: aggregated counts.
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Range start instant (RFC 3339); defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Range end instant (RFC 3339); defaults to now.
  Future<BypassSummaryDto?> laserBypassEventsSummary({
    String? from,
    String? to,
  }) async {
    final response = await laserBypassEventsSummaryWithHttpInfo(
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
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'BypassSummaryDto',
      ) as BypassSummaryDto;
    }
    return null;
  }

  /// `POST /api/v1/laser/complete`: ends the active Laser session cleanly and pushes `laser.sync` (`active: false`) to paired devices.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  Future<Response> laserCompleteWithHttpInfo(
    String idempotencyKey,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/complete';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/laser/complete`: ends the active Laser session cleanly and pushes `laser.sync` (`active: false`) to paired devices.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  Future<LaserToggleResponse?> laserComplete(
    String idempotencyKey,
  ) async {
    final response = await laserCompleteWithHttpInfo(
      idempotencyKey,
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
        'LaserToggleResponse',
      ) as LaserToggleResponse;
    }
    return null;
  }

  /// `GET /api/v1/laser/settings/distraction-blocker`: opt-in value for the Focus Shield distraction blocker.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> laserDistractionBlockerGetWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/distraction-blocker';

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

  /// `GET /api/v1/laser/settings/distraction-blocker`: opt-in value for the Focus Shield distraction blocker.
  Future<DistractionBlockerSettingsDto?> laserDistractionBlockerGet() async {
    final response = await laserDistractionBlockerGetWithHttpInfo();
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
        'DistractionBlockerSettingsDto',
      ) as DistractionBlockerSettingsDto;
    }
    return null;
  }

  /// `PUT /api/v1/laser/settings/distraction-blocker`: opt in/out of the distraction blocker.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [DistractionBlockerRequest] distractionBlockerRequest (required):
  Future<Response> laserDistractionBlockerPutWithHttpInfo(
    DistractionBlockerRequest distractionBlockerRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/distraction-blocker';

    // ignore: prefer_final_locals
    Object? postBody = distractionBlockerRequest;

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

  /// `PUT /api/v1/laser/settings/distraction-blocker`: opt in/out of the distraction blocker.
  ///
  /// Parameters:
  ///
  /// * [DistractionBlockerRequest] distractionBlockerRequest (required):
  Future<DistractionBlockerSettingsDto?> laserDistractionBlockerPut(
    DistractionBlockerRequest distractionBlockerRequest,
  ) async {
    final response = await laserDistractionBlockerPutWithHttpInfo(
      distractionBlockerRequest,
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
        'DistractionBlockerSettingsDto',
      ) as DistractionBlockerSettingsDto;
    }
    return null;
  }

  /// `GET /api/v1/laser/drift-context`: today's Highlight + Anti-Vision excerpt the macOS Drift Interceptor banner renders (TASK-107).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> laserDriftContextWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/drift-context';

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

  /// `GET /api/v1/laser/drift-context`: today's Highlight + Anti-Vision excerpt the macOS Drift Interceptor banner renders (TASK-107).
  Future<DriftContextDto?> laserDriftContext() async {
    final response = await laserDriftContextWithHttpInfo();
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
        'DriftContextDto',
      ) as DriftContextDto;
    }
    return null;
  }

  /// `POST /api/v1/laser/drift-events`: idempotent drift-event persistence.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [DriftEventRequest] driftEventRequest (required):
  Future<Response> laserDriftEventCreateWithHttpInfo(
    DriftEventRequest driftEventRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/drift-events';

    // ignore: prefer_final_locals
    Object? postBody = driftEventRequest;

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

  /// `POST /api/v1/laser/drift-events`: idempotent drift-event persistence.
  ///
  /// Parameters:
  ///
  /// * [DriftEventRequest] driftEventRequest (required):
  Future<DriftEventResponse?> laserDriftEventCreate(
    DriftEventRequest driftEventRequest,
  ) async {
    final response = await laserDriftEventCreateWithHttpInfo(
      driftEventRequest,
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
        'DriftEventResponse',
      ) as DriftEventResponse;
    }
    return null;
  }

  /// `GET /api/v1/laser/settings/drift`: stored Focus Shield settings.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> laserDriftSettingsGetWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/drift';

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

  /// `GET /api/v1/laser/settings/drift`: stored Focus Shield settings.
  Future<DriftSettingsDto?> laserDriftSettingsGet() async {
    final response = await laserDriftSettingsGetWithHttpInfo();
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
        'DriftSettingsDto',
      ) as DriftSettingsDto;
    }
    return null;
  }

  /// `PUT /api/v1/laser/settings/drift`: validates and upserts settings.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [DriftSettingsUpdateRequest] driftSettingsUpdateRequest (required):
  Future<Response> laserDriftSettingsPutWithHttpInfo(
    DriftSettingsUpdateRequest driftSettingsUpdateRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/drift';

    // ignore: prefer_final_locals
    Object? postBody = driftSettingsUpdateRequest;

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

  /// `PUT /api/v1/laser/settings/drift`: validates and upserts settings.
  ///
  /// Parameters:
  ///
  /// * [DriftSettingsUpdateRequest] driftSettingsUpdateRequest (required):
  Future<DriftSettingsDto?> laserDriftSettingsPut(
    DriftSettingsUpdateRequest driftSettingsUpdateRequest,
  ) async {
    final response = await laserDriftSettingsPutWithHttpInfo(
      driftSettingsUpdateRequest,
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
        'DriftSettingsDto',
      ) as DriftSettingsDto;
    }
    return null;
  }

  /// `GET /api/v1/laser/settings/prayer-auto-pause`: current opt-in value.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> laserPrayerAutoPauseGetWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/prayer-auto-pause';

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

  /// `GET /api/v1/laser/settings/prayer-auto-pause`: current opt-in value.
  Future<PrayerAutoPauseSettingsDto?> laserPrayerAutoPauseGet() async {
    final response = await laserPrayerAutoPauseGetWithHttpInfo();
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
        'PrayerAutoPauseSettingsDto',
      ) as PrayerAutoPauseSettingsDto;
    }
    return null;
  }

  /// `PUT /api/v1/laser/settings/prayer-auto-pause/location`: stores the prayer coordinates the background Adhan job computes from.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PrayerLocationRequest] prayerLocationRequest (required):
  Future<Response> laserPrayerAutoPauseLocationPutWithHttpInfo(
    PrayerLocationRequest prayerLocationRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/prayer-auto-pause/location';

    // ignore: prefer_final_locals
    Object? postBody = prayerLocationRequest;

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

  /// `PUT /api/v1/laser/settings/prayer-auto-pause/location`: stores the prayer coordinates the background Adhan job computes from.
  ///
  /// Parameters:
  ///
  /// * [PrayerLocationRequest] prayerLocationRequest (required):
  Future<PrayerLocationResponse?> laserPrayerAutoPauseLocationPut(
    PrayerLocationRequest prayerLocationRequest,
  ) async {
    final response = await laserPrayerAutoPauseLocationPutWithHttpInfo(
      prayerLocationRequest,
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
        'PrayerLocationResponse',
      ) as PrayerLocationResponse;
    }
    return null;
  }

  /// `PUT /api/v1/laser/settings/prayer-auto-pause`: opt in/out of Prayer Auto-Pause.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PrayerAutoPauseSettingsDto] prayerAutoPauseSettingsDto (required):
  Future<Response> laserPrayerAutoPausePutWithHttpInfo(
    PrayerAutoPauseSettingsDto prayerAutoPauseSettingsDto,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/settings/prayer-auto-pause';

    // ignore: prefer_final_locals
    Object? postBody = prayerAutoPauseSettingsDto;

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

  /// `PUT /api/v1/laser/settings/prayer-auto-pause`: opt in/out of Prayer Auto-Pause.
  ///
  /// Parameters:
  ///
  /// * [PrayerAutoPauseSettingsDto] prayerAutoPauseSettingsDto (required):
  Future<PrayerAutoPauseSettingsDto?> laserPrayerAutoPausePut(
    PrayerAutoPauseSettingsDto prayerAutoPauseSettingsDto,
  ) async {
    final response = await laserPrayerAutoPausePutWithHttpInfo(
      prayerAutoPauseSettingsDto,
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
        'PrayerAutoPauseSettingsDto',
      ) as PrayerAutoPauseSettingsDto;
    }
    return null;
  }

  /// `POST /api/v1/laser/prayer-pause`: clean Adhan pause (no bypass penalty) when Prayer Auto-Pause is enabled (TASK-107 AC2).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  Future<Response> laserPrayerPauseWithHttpInfo(
    String idempotencyKey,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/prayer-pause';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/laser/prayer-pause`: clean Adhan pause (no bypass penalty) when Prayer Auto-Pause is enabled (TASK-107 AC2).
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  Future<LaserToggleResponse?> laserPrayerPause(
    String idempotencyKey,
  ) async {
    final response = await laserPrayerPauseWithHttpInfo(
      idempotencyKey,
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
        'LaserToggleResponse',
      ) as LaserToggleResponse;
    }
    return null;
  }

  /// `GET /api/v1/laser/sessions?from=YYYY-MM-DD&to=YYYY-MM-DD`: session history in the user-local date range plus the live active session.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start day (YYYY-MM-DD); defaults to six days before `to`
  ///
  /// * [String] to:
  ///   Inclusive end day (YYYY-MM-DD); defaults to today in the user's timezone
  Future<Response> laserSessionsListWithHttpInfo({
    String? from,
    String? to,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/sessions';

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

  /// `GET /api/v1/laser/sessions?from=YYYY-MM-DD&to=YYYY-MM-DD`: session history in the user-local date range plus the live active session.
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start day (YYYY-MM-DD); defaults to six days before `to`
  ///
  /// * [String] to:
  ///   Inclusive end day (YYYY-MM-DD); defaults to today in the user's timezone
  Future<LaserSessionsResponse?> laserSessionsList({
    String? from,
    String? to,
  }) async {
    final response = await laserSessionsListWithHttpInfo(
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
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'LaserSessionsResponse',
      ) as LaserSessionsResponse;
    }
    return null;
  }

  /// `POST /api/v1/laser/sessions/toggle`: starts a Laser session for today's Highlight, or pauses the active one; emits `laser.state_changed`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  Future<Response> laserSessionsToggleWithHttpInfo(
    String idempotencyKey,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/sessions/toggle';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/laser/sessions/toggle`: starts a Laser session for today's Highlight, or pauses the active one; emits `laser.state_changed`.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  Future<LaserToggleResponse?> laserSessionsToggle(
    String idempotencyKey,
  ) async {
    final response = await laserSessionsToggleWithHttpInfo(
      idempotencyKey,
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
        'LaserToggleResponse',
      ) as LaserToggleResponse;
    }
    return null;
  }

  /// `POST /api/v1/laser/start`: starts a Laser session for today's Highlight and pushes `laser.sync` to every paired device (TASK-107 AC1).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [LaserStartRequest] laserStartRequest (required):
  Future<Response> laserStartWithHttpInfo(
    String idempotencyKey,
    LaserStartRequest laserStartRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/laser/start';

    // ignore: prefer_final_locals
    Object? postBody = laserStartRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/laser/start`: starts a Laser session for today's Highlight and pushes `laser.sync` to every paired device (TASK-107 AC1).
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [LaserStartRequest] laserStartRequest (required):
  Future<LaserToggleResponse?> laserStart(
    String idempotencyKey,
    LaserStartRequest laserStartRequest,
  ) async {
    final response = await laserStartWithHttpInfo(
      idempotencyKey,
      laserStartRequest,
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
        'LaserToggleResponse',
      ) as LaserToggleResponse;
    }
    return null;
  }

  /// `DELETE /api/v1/memory-anchors/{anchor_id}`: delete one owned anchor.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  Future<Response> memoryAnchorsDeleteWithHttpInfo(
    String anchorId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors/{anchor_id}'
        .replaceAll('{anchor_id}', anchorId);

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

  /// `DELETE /api/v1/memory-anchors/{anchor_id}`: delete one owned anchor.
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  Future<void> memoryAnchorsDelete(
    String anchorId,
  ) async {
    final response = await memoryAnchorsDeleteWithHttpInfo(
      anchorId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/memory-anchors?range=week|month`: the ordered life filmstrip.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] range (required):
  ///   week or month
  ///
  /// * [String] date:
  ///   Window end day (YYYY-MM-DD); defaults to today
  Future<Response> memoryAnchorsFilmstripWithHttpInfo(
    String range, {
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'range', range));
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

  /// `GET /api/v1/memory-anchors?range=week|month`: the ordered life filmstrip.
  ///
  /// Parameters:
  ///
  /// * [String] range (required):
  ///   week or month
  ///
  /// * [String] date:
  ///   Window end day (YYYY-MM-DD); defaults to today
  Future<FilmstripResponse?> memoryAnchorsFilmstrip(
    String range, {
    String? date,
  }) async {
    final response = await memoryAnchorsFilmstripWithHttpInfo(
      range,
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
        'FilmstripResponse',
      ) as FilmstripResponse;
    }
    return null;
  }

  /// `GET /api/v1/memory-anchors/{anchor_id}`: one owned Memory Anchor.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  Future<Response> memoryAnchorsGetWithHttpInfo(
    String anchorId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors/{anchor_id}'
        .replaceAll('{anchor_id}', anchorId);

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

  /// `GET /api/v1/memory-anchors/{anchor_id}`: one owned Memory Anchor.
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  Future<MemoryAnchorDto?> memoryAnchorsGet(
    String anchorId,
  ) async {
    final response = await memoryAnchorsGetWithHttpInfo(
      anchorId,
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
        'MemoryAnchorDto',
      ) as MemoryAnchorDto;
    }
    return null;
  }

  /// `GET /api/v1/memory-anchors/{anchor_id}/photo`: signed `GET` URL for the stored photo (short-lived, direct-to-storage).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  Future<Response> memoryAnchorsPhotoDownloadWithHttpInfo(
    String anchorId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors/{anchor_id}/photo'
        .replaceAll('{anchor_id}', anchorId);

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

  /// `GET /api/v1/memory-anchors/{anchor_id}/photo`: signed `GET` URL for the stored photo (short-lived, direct-to-storage).
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  Future<PhotoDownloadResponse?> memoryAnchorsPhotoDownload(
    String anchorId,
  ) async {
    final response = await memoryAnchorsPhotoDownloadWithHttpInfo(
      anchorId,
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
        'PhotoDownloadResponse',
      ) as PhotoDownloadResponse;
    }
    return null;
  }

  /// `POST /api/v1/memory-anchors/photo-upload`: presigned R2/Garage `PUT`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PhotoUploadRequest] photoUploadRequest (required):
  Future<Response> memoryAnchorsPhotoUploadWithHttpInfo(
    PhotoUploadRequest photoUploadRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors/photo-upload';

    // ignore: prefer_final_locals
    Object? postBody = photoUploadRequest;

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

  /// `POST /api/v1/memory-anchors/photo-upload`: presigned R2/Garage `PUT`.
  ///
  /// Parameters:
  ///
  /// * [PhotoUploadRequest] photoUploadRequest (required):
  Future<PhotoUploadResponse?> memoryAnchorsPhotoUpload(
    PhotoUploadRequest photoUploadRequest,
  ) async {
    final response = await memoryAnchorsPhotoUploadWithHttpInfo(
      photoUploadRequest,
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
        'PhotoUploadResponse',
      ) as PhotoUploadResponse;
    }
    return null;
  }

  /// `GET /api/v1/memory-anchors/today?date=`: the day's Memory Anchor.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Day YYYY-MM-DD; defaults to today in the user's timezone
  Future<Response> memoryAnchorsTodayWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors/today';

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

  /// `GET /api/v1/memory-anchors/today?date=`: the day's Memory Anchor.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Day YYYY-MM-DD; defaults to today in the user's timezone
  Future<AnchorDayResponse?> memoryAnchorsToday({
    String? date,
  }) async {
    final response = await memoryAnchorsTodayWithHttpInfo(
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
        'AnchorDayResponse',
      ) as AnchorDayResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/memory-anchors/{anchor_id}`: replace anchor content.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  ///
  /// * [UpdateAnchorRequest] updateAnchorRequest (required):
  Future<Response> memoryAnchorsUpdateWithHttpInfo(
    String anchorId,
    UpdateAnchorRequest updateAnchorRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors/{anchor_id}'
        .replaceAll('{anchor_id}', anchorId);

    // ignore: prefer_final_locals
    Object? postBody = updateAnchorRequest;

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

  /// `PATCH /api/v1/memory-anchors/{anchor_id}`: replace anchor content.
  ///
  /// Parameters:
  ///
  /// * [String] anchorId (required):
  ///   Memory Anchor UUID
  ///
  /// * [UpdateAnchorRequest] updateAnchorRequest (required):
  Future<MemoryAnchorDto?> memoryAnchorsUpdate(
    String anchorId,
    UpdateAnchorRequest updateAnchorRequest,
  ) async {
    final response = await memoryAnchorsUpdateWithHttpInfo(
      anchorId,
      updateAnchorRequest,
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
        'MemoryAnchorDto',
      ) as MemoryAnchorDto;
    }
    return null;
  }

  /// `POST /api/v1/memory-anchors`: upserts the Evening Memory Anchor.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [UpsertAnchorRequest] upsertAnchorRequest (required):
  Future<Response> memoryAnchorsUpsertWithHttpInfo(
    String idempotencyKey,
    String xDeviceId,
    UpsertAnchorRequest upsertAnchorRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/memory-anchors';

    // ignore: prefer_final_locals
    Object? postBody = upsertAnchorRequest;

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

  /// `POST /api/v1/memory-anchors`: upserts the Evening Memory Anchor.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [UpsertAnchorRequest] upsertAnchorRequest (required):
  Future<AnchorResponse?> memoryAnchorsUpsert(
    String idempotencyKey,
    String xDeviceId,
    UpsertAnchorRequest upsertAnchorRequest,
  ) async {
    final response = await memoryAnchorsUpsertWithHttpInfo(
      idempotencyKey,
      xDeviceId,
      upsertAnchorRequest,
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
        'AnchorResponse',
      ) as AnchorResponse;
    }
    return null;
  }

  /// `POST /api/v1/telemetry/sessions/batch`: flushes buffered 1-minute activity blocks; replayed blocks are counted as duplicates, never inserted.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [TelemetryBatchRequest] telemetryBatchRequest (required):
  Future<Response> telemetrySessionsBatchWithHttpInfo(
    TelemetryBatchRequest telemetryBatchRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/telemetry/sessions/batch';

    // ignore: prefer_final_locals
    Object? postBody = telemetryBatchRequest;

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

  /// `POST /api/v1/telemetry/sessions/batch`: flushes buffered 1-minute activity blocks; replayed blocks are counted as duplicates, never inserted.
  ///
  /// Parameters:
  ///
  /// * [TelemetryBatchRequest] telemetryBatchRequest (required):
  Future<TelemetryBatchResponse?> telemetrySessionsBatch(
    TelemetryBatchRequest telemetryBatchRequest,
  ) async {
    final response = await telemetrySessionsBatchWithHttpInfo(
      telemetryBatchRequest,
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
        'TelemetryBatchResponse',
      ) as TelemetryBatchResponse;
    }
    return null;
  }

  /// `GET /api/v1/telemetry/sessions/summary?date=YYYY-MM-DD`: today's live focus breakdown plus the active Laser session.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day (YYYY-MM-DD); defaults to today in the user's timezone
  Future<Response> telemetrySessionsSummaryWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/telemetry/sessions/summary';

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

  /// `GET /api/v1/telemetry/sessions/summary?date=YYYY-MM-DD`: today's live focus breakdown plus the active Laser session.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day (YYYY-MM-DD); defaults to today in the user's timezone
  Future<TelemetrySummaryResponse?> telemetrySessionsSummary({
    String? date,
  }) async {
    final response = await telemetrySessionsSummaryWithHttpInfo(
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
        'TelemetrySummaryResponse',
      ) as TelemetrySummaryResponse;
    }
    return null;
  }

  /// `GET /api/v1/telemetry/sessions/timeline?date=YYYY-MM-DD`: block-level activity stored for the day, ordered by start.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day (YYYY-MM-DD); defaults to today in the user's timezone
  Future<Response> telemetrySessionsTimelineWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/telemetry/sessions/timeline';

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

  /// `GET /api/v1/telemetry/sessions/timeline?date=YYYY-MM-DD`: block-level activity stored for the day, ordered by start.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day (YYYY-MM-DD); defaults to today in the user's timezone
  Future<TelemetryTimelineResponse?> telemetrySessionsTimeline({
    String? date,
  }) async {
    final response = await telemetrySessionsTimelineWithHttpInfo(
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
        'TelemetryTimelineResponse',
      ) as TelemetryTimelineResponse;
    }
    return null;
  }
}
