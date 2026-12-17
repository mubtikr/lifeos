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

  /// `POST /api/v1/ai/coach/messages`: interactive Future Self coach chat.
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

  /// `POST /api/v1/ai/coach/messages`: interactive Future Self coach chat.
  ///
  /// Parameters:
  ///
  /// * [CoachChatRequest] coachChatRequest (required):
  Future<CoachMessageDto?> aiCoachChat(
    CoachChatRequest coachChatRequest,
  ) async {
    final response = await aiCoachChatWithHttpInfo(
      coachChatRequest,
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
        'CoachMessageDto',
      ) as CoachMessageDto;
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

  /// `GET /api/v1/ai/briefing`: fast-tier Morning Briefing generator.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> aiMorningBriefingWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/ai/briefing';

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

  /// `GET /api/v1/ai/briefing`: fast-tier Morning Briefing generator.
  Future<CoachMessageDto?> aiMorningBriefing() async {
    final response = await aiMorningBriefingWithHttpInfo();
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
        'CoachMessageDto',
      ) as CoachMessageDto;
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
