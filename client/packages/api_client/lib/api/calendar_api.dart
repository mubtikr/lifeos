//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CalendarApi {
  CalendarApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/calendar/cleanup`: automated cleanup of expired blocks. Attempting to mutate an external event without `lifeos_event_id` fails with 403 `guardrail_not_owner` (TASK-205B AC-1).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CleanupRequest] cleanupRequest (required):
  Future<Response> cleanupCalendarBlocksWithHttpInfo(
    CleanupRequest cleanupRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/calendar/cleanup';

    // ignore: prefer_final_locals
    Object? postBody = cleanupRequest;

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

  /// `POST /api/v1/calendar/cleanup`: automated cleanup of expired blocks. Attempting to mutate an external event without `lifeos_event_id` fails with 403 `guardrail_not_owner` (TASK-205B AC-1).
  ///
  /// Parameters:
  ///
  /// * [CleanupRequest] cleanupRequest (required):
  Future<CleanupSummaryResponse?> cleanupCalendarBlocks(
    CleanupRequest cleanupRequest,
  ) async {
    final response = await cleanupCalendarBlocksWithHttpInfo(
      cleanupRequest,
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
        'CleanupSummaryResponse',
      ) as CleanupSummaryResponse;
    }
    return null;
  }

  /// `DELETE /api/v1/calendar/events/{event_id}`: delete a LifeOS-owned event. External events without `lifeos_event_id` are refused with 403 `guardrail_not_owner` (TASK-205B AC-1).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///   Provider event id
  Future<Response> deleteCalendarEventWithHttpInfo(
    String eventId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/calendar/events/{event_id}'.replaceAll('{event_id}', eventId);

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

  /// `DELETE /api/v1/calendar/events/{event_id}`: delete a LifeOS-owned event. External events without `lifeos_event_id` are refused with 403 `guardrail_not_owner` (TASK-205B AC-1).
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///   Provider event id
  Future<DeleteEventResponse?> deleteCalendarEvent(
    String eventId,
  ) async {
    final response = await deleteCalendarEventWithHttpInfo(
      eventId,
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
        'DeleteEventResponse',
      ) as DeleteEventResponse;
    }
    return null;
  }

  /// `GET /api/v1/connectors/google-calendar/authorize-url`: build the Google consent URL with a state nonce bound to the authenticated user.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> googleCalendarAuthorizeUrlWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/google-calendar/authorize-url';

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

  /// `GET /api/v1/connectors/google-calendar/authorize-url`: build the Google consent URL with a state nonce bound to the authenticated user.
  Future<AuthorizeUrlResponse?> googleCalendarAuthorizeUrl() async {
    final response = await googleCalendarAuthorizeUrlWithHttpInfo();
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
        'AuthorizeUrlResponse',
      ) as AuthorizeUrlResponse;
    }
    return null;
  }

  /// `POST /api/v1/connectors/google-calendar/callback`: exchange the Google authorization code, store the encrypted credentials, and report connected.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [OAuthCallbackRequest] oAuthCallbackRequest (required):
  Future<Response> googleCalendarCallbackWithHttpInfo(
    OAuthCallbackRequest oAuthCallbackRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/google-calendar/callback';

    // ignore: prefer_final_locals
    Object? postBody = oAuthCallbackRequest;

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

  /// `POST /api/v1/connectors/google-calendar/callback`: exchange the Google authorization code, store the encrypted credentials, and report connected.
  ///
  /// Parameters:
  ///
  /// * [OAuthCallbackRequest] oAuthCallbackRequest (required):
  Future<GoogleCalendarStatusResponse?> googleCalendarCallback(
    OAuthCallbackRequest oAuthCallbackRequest,
  ) async {
    final response = await googleCalendarCallbackWithHttpInfo(
      oAuthCallbackRequest,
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
        'GoogleCalendarStatusResponse',
      ) as GoogleCalendarStatusResponse;
    }
    return null;
  }

  /// `GET /api/v1/connectors/google-calendar/status`: report whether the user's Google Calendar credentials are stored.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> googleCalendarStatusWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/google-calendar/status';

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

  /// `GET /api/v1/connectors/google-calendar/status`: report whether the user's Google Calendar credentials are stored.
  Future<GoogleCalendarStatusResponse?> googleCalendarStatus() async {
    final response = await googleCalendarStatusWithHttpInfo();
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
        'GoogleCalendarStatusResponse',
      ) as GoogleCalendarStatusResponse;
    }
    return null;
  }

  /// `GET /api/v1/calendar/busy?start_iso=&end_iso=`: read-through freebusy blocks plus events for the Horizon timeline.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] startIso (required):
  ///   Window start (RFC3339)
  ///
  /// * [String] endIso (required):
  ///   Window end (RFC3339)
  Future<Response> listCalendarWindowWithHttpInfo(
    String startIso,
    String endIso,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/calendar/busy';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'start_iso', startIso));
    queryParams.addAll(_queryParams('', 'end_iso', endIso));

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

  /// `GET /api/v1/calendar/busy?start_iso=&end_iso=`: read-through freebusy blocks plus events for the Horizon timeline.
  ///
  /// Parameters:
  ///
  /// * [String] startIso (required):
  ///   Window start (RFC3339)
  ///
  /// * [String] endIso (required):
  ///   Window end (RFC3339)
  Future<CalendarWindowResponse?> listCalendarWindow(
    String startIso,
    String endIso,
  ) async {
    final response = await listCalendarWindowWithHttpInfo(
      startIso,
      endIso,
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
        'CalendarWindowResponse',
      ) as CalendarWindowResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/calendar/events/{event_id}`: update a LifeOS-owned event. External events without `lifeos_event_id` are refused with 403 `guardrail_not_owner` (TASK-205B AC-1).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///   Provider event id
  ///
  /// * [PatchCalendarEventRequest] patchCalendarEventRequest (required):
  Future<Response> patchCalendarEventWithHttpInfo(
    String eventId,
    PatchCalendarEventRequest patchCalendarEventRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/calendar/events/{event_id}'.replaceAll('{event_id}', eventId);

    // ignore: prefer_final_locals
    Object? postBody = patchCalendarEventRequest;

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

  /// `PATCH /api/v1/calendar/events/{event_id}`: update a LifeOS-owned event. External events without `lifeos_event_id` are refused with 403 `guardrail_not_owner` (TASK-205B AC-1).
  ///
  /// Parameters:
  ///
  /// * [String] eventId (required):
  ///   Provider event id
  ///
  /// * [PatchCalendarEventRequest] patchCalendarEventRequest (required):
  Future<CalendarEventDto?> patchCalendarEvent(
    String eventId,
    PatchCalendarEventRequest patchCalendarEventRequest,
  ) async {
    final response = await patchCalendarEventWithHttpInfo(
      eventId,
      patchCalendarEventRequest,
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
        'CalendarEventDto',
      ) as CalendarEventDto;
    }
    return null;
  }

  /// `POST /api/v1/calendar/events`: write one approved proposal to Google Calendar with the deterministic `lifeos_event_id` tag.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ScheduleProposalRequest] scheduleProposalRequest (required):
  Future<Response> scheduleCalendarProposalWithHttpInfo(
    ScheduleProposalRequest scheduleProposalRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/calendar/events';

    // ignore: prefer_final_locals
    Object? postBody = scheduleProposalRequest;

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

  /// `POST /api/v1/calendar/events`: write one approved proposal to Google Calendar with the deterministic `lifeos_event_id` tag.
  ///
  /// Parameters:
  ///
  /// * [ScheduleProposalRequest] scheduleProposalRequest (required):
  Future<ScheduledEventResponse?> scheduleCalendarProposal(
    ScheduleProposalRequest scheduleProposalRequest,
  ) async {
    final response = await scheduleCalendarProposalWithHttpInfo(
      scheduleProposalRequest,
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
        'ScheduledEventResponse',
      ) as ScheduledEventResponse;
    }
    return null;
  }
}
