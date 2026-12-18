//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DashboardsApi {
  DashboardsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/horizon/dashboard?date=&tz_offset=`: Horizon aggregate.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day in YYYY-MM-DD form; defaults to today in the user's timezone
  ///
  /// * [int] tzOffset:
  ///   Client UTC offset in minutes, east-positive (-840..=840); defaults to 0 (UTC). Bounds the calendar-day window
  Future<Response> getHorizonDashboardWithHttpInfo({
    String? date,
    int? tzOffset,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/horizon/dashboard';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (date != null) {
      queryParams.addAll(_queryParams('', 'date', date));
    }
    if (tzOffset != null) {
      queryParams.addAll(_queryParams('', 'tz_offset', tzOffset));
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

  /// `GET /api/v1/horizon/dashboard?date=&tz_offset=`: Horizon aggregate.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Calendar day in YYYY-MM-DD form; defaults to today in the user's timezone
  ///
  /// * [int] tzOffset:
  ///   Client UTC offset in minutes, east-positive (-840..=840); defaults to 0 (UTC). Bounds the calendar-day window
  Future<HorizonDashboardResponse?> getHorizonDashboard({
    String? date,
    int? tzOffset,
  }) async {
    final response = await getHorizonDashboardWithHttpInfo(
      date: date,
      tzOffset: tzOffset,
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
        'HorizonDashboardResponse',
      ) as HorizonDashboardResponse;
    }
    return null;
  }

  /// `GET /api/v1/war-room/dashboard?week_end=`: War Room aggregate.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] weekEnd:
  ///   Last calendar day of the seven-day window (YYYY-MM-DD); defaults to today in the user's timezone and cannot be in the future
  Future<Response> getWarRoomDashboardWithHttpInfo({
    String? weekEnd,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/war-room/dashboard';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (weekEnd != null) {
      queryParams.addAll(_queryParams('', 'week_end', weekEnd));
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

  /// `GET /api/v1/war-room/dashboard?week_end=`: War Room aggregate.
  ///
  /// Parameters:
  ///
  /// * [String] weekEnd:
  ///   Last calendar day of the seven-day window (YYYY-MM-DD); defaults to today in the user's timezone and cannot be in the future
  Future<WarRoomDashboardResponse?> getWarRoomDashboard({
    String? weekEnd,
  }) async {
    final response = await getWarRoomDashboardWithHttpInfo(
      weekEnd: weekEnd,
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
        'WarRoomDashboardResponse',
      ) as WarRoomDashboardResponse;
    }
    return null;
  }
}
