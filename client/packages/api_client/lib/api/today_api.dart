//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TodayApi {
  TodayApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/modules/summary?date=YYYY-MM-DD`: Pulse module counters.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Local date `YYYY-MM-DD`; defaults to the account timezone today
  Future<Response> modulesSummaryGetWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/modules/summary';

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

  /// `GET /api/v1/modules/summary?date=YYYY-MM-DD`: Pulse module counters.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Local date `YYYY-MM-DD`; defaults to the account timezone today
  Future<ModulesSummaryResponse?> modulesSummaryGet({
    String? date,
  }) async {
    final response = await modulesSummaryGetWithHttpInfo(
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
        'ModulesSummaryResponse',
      ) as ModulesSummaryResponse;
    }
    return null;
  }

  /// `GET /api/v1/today?date=YYYY-MM-DD`: Today cockpit aggregate.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Local date `YYYY-MM-DD`; defaults to the account timezone today
  Future<Response> todayGetWithHttpInfo({
    String? date,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/today';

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

  /// `GET /api/v1/today?date=YYYY-MM-DD`: Today cockpit aggregate.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Local date `YYYY-MM-DD`; defaults to the account timezone today
  Future<TodayResponse?> todayGet({
    String? date,
  }) async {
    final response = await todayGetWithHttpInfo(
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
        'TodayResponse',
      ) as TodayResponse;
    }
    return null;
  }
}
