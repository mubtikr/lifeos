//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AIApi {
  AIApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/ai/coach/messages`: interactive Future Self coach chat. Supports JSON and `stream=true` SSE (`delta`, `card`, `done`).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CoachChatRequest] coachChatRequest (required):
  Future<Response> aiCoachChatWithHttpInfo(
    CoachChatRequest coachChatRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/coach/messages';

    // ignore: prefer_final_locals
    Object? postBody = coachChatRequest;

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

  /// `POST /api/v1/ai/coach/messages`: interactive Future Self coach chat. Supports JSON and `stream=true` SSE (`delta`, `card`, `done`).
  ///
  /// Parameters:
  ///
  /// * [CoachChatRequest] coachChatRequest (required):
  Future<void> aiCoachChat(
    CoachChatRequest coachChatRequest,
  ) async {
    final response = await aiCoachChatWithHttpInfo(
      coachChatRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `POST /api/v1/ai/coach/threads`: create a thread.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateCoachThreadRequest] createCoachThreadRequest (required):
  Future<Response> aiCreateCoachThreadWithHttpInfo(
    CreateCoachThreadRequest createCoachThreadRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/coach/threads';

    // ignore: prefer_final_locals
    Object? postBody = createCoachThreadRequest;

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

  /// `POST /api/v1/ai/coach/threads`: create a thread.
  ///
  /// Parameters:
  ///
  /// * [CreateCoachThreadRequest] createCoachThreadRequest (required):
  Future<CoachThreadDto?> aiCreateCoachThread(
    CreateCoachThreadRequest createCoachThreadRequest,
  ) async {
    final response = await aiCreateCoachThreadWithHttpInfo(
      createCoachThreadRequest,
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
        'CoachThreadDto',
      ) as CoachThreadDto;
    }
    return null;
  }

  /// `DELETE /api/v1/ai/coach/threads/{thread_id}`: delete a thread + cascade.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] threadId (required):
  ///   Coach thread id
  Future<Response> aiDeleteCoachThreadWithHttpInfo(
    String threadId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/coach/threads/{thread_id}'
        .replaceAll('{thread_id}', threadId);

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

  /// `DELETE /api/v1/ai/coach/threads/{thread_id}`: delete a thread + cascade.
  ///
  /// Parameters:
  ///
  /// * [String] threadId (required):
  ///   Coach thread id
  Future<void> aiDeleteCoachThread(
    String threadId,
  ) async {
    final response = await aiDeleteCoachThreadWithHttpInfo(
      threadId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/ai/quota`: rolling windows, reserved buckets and resets.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> aiGetQuotaWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/quota';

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

  /// `GET /api/v1/ai/quota`: rolling windows, reserved buckets and resets.
  Future<QuotaDto?> aiGetQuota() async {
    final response = await aiGetQuotaWithHttpInfo();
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
        'QuotaDto',
      ) as QuotaDto;
    }
    return null;
  }

  /// `GET /api/v1/ai/weekly-review/latest`: latest stored review.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> aiLatestWeeklyReviewWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/weekly-review/latest';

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

  /// `GET /api/v1/ai/weekly-review/latest`: latest stored review.
  Future<WeeklyReviewDto?> aiLatestWeeklyReview() async {
    final response = await aiLatestWeeklyReviewWithHttpInfo();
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
        'WeeklyReviewDto',
      ) as WeeklyReviewDto;
    }
    return null;
  }

  /// `GET /api/v1/ai/coach/threads/{thread_id}/messages`: cursor page.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] threadId (required):
  ///   Coach thread id
  ///
  /// * [String] cursor:
  ///   Opaque pagination cursor
  ///
  /// * [int] limit:
  ///   Page size 1..=100 (default 50)
  Future<Response> aiListCoachMessagesWithHttpInfo(
    String threadId, {
    String? cursor,
    int? limit,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/coach/threads/{thread_id}/messages'
        .replaceAll('{thread_id}', threadId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
    }
    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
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

  /// `GET /api/v1/ai/coach/threads/{thread_id}/messages`: cursor page.
  ///
  /// Parameters:
  ///
  /// * [String] threadId (required):
  ///   Coach thread id
  ///
  /// * [String] cursor:
  ///   Opaque pagination cursor
  ///
  /// * [int] limit:
  ///   Page size 1..=100 (default 50)
  Future<CoachMessagePageDto?> aiListCoachMessages(
    String threadId, {
    String? cursor,
    int? limit,
  }) async {
    final response = await aiListCoachMessagesWithHttpInfo(
      threadId,
      cursor: cursor,
      limit: limit,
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
        'CoachMessagePageDto',
      ) as CoachMessagePageDto;
    }
    return null;
  }

  /// `GET /api/v1/ai/coach/threads`: list this tenant's coach threads.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> aiListCoachThreadsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/coach/threads';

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

  /// `GET /api/v1/ai/coach/threads`: list this tenant's coach threads.
  Future<CoachThreadListDto?> aiListCoachThreads() async {
    final response = await aiListCoachThreadsWithHttpInfo();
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
        'CoachThreadListDto',
      ) as CoachThreadListDto;
    }
    return null;
  }

  /// `GET /api/v1/ai/briefing`: cached daily Morning Briefing (fast tier). Pass `?date=YYYY-MM-DD` to target a specific day; defaults to today (UTC).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day in YYYY-MM-DD form; defaults to today (UTC)
  Future<Response> aiMorningBriefingWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/briefing';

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

  /// `GET /api/v1/ai/briefing`: cached daily Morning Briefing (fast tier). Pass `?date=YYYY-MM-DD` to target a specific day; defaults to today (UTC).
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day in YYYY-MM-DD form; defaults to today (UTC)
  Future<BriefingDto?> aiMorningBriefing({
    String? date,
  }) async {
    final response = await aiMorningBriefingWithHttpInfo(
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
        'BriefingDto',
      ) as BriefingDto;
    }
    return null;
  }

  /// `POST /api/v1/ai/briefing/refresh`: force-regenerates and overwrites the cached Morning Briefing for the requested (or current UTC) day.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day in YYYY-MM-DD form; defaults to today (UTC)
  Future<Response> aiRefreshBriefingWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/briefing/refresh';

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
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/ai/briefing/refresh`: force-regenerates and overwrites the cached Morning Briefing for the requested (or current UTC) day.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day in YYYY-MM-DD form; defaults to today (UTC)
  Future<BriefingDto?> aiRefreshBriefing({
    String? date,
  }) async {
    final response = await aiRefreshBriefingWithHttpInfo(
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
        'BriefingDto',
      ) as BriefingDto;
    }
    return null;
  }

  /// `POST /api/v1/ai/weekly-review/run`: manual heavy-tier Weekly Life Review. Above 85% of the 5-hour window it defers (202 + `status: deferred`).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> aiRunWeeklyReviewWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/weekly-review/run';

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

  /// `POST /api/v1/ai/weekly-review/run`: manual heavy-tier Weekly Life Review. Above 85% of the 5-hour window it defers (202 + `status: deferred`).
  Future<WeeklyReviewRunDto?> aiRunWeeklyReview() async {
    final response = await aiRunWeeklyReviewWithHttpInfo();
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
        'WeeklyReviewRunDto',
      ) as WeeklyReviewRunDto;
    }
    return null;
  }
}
