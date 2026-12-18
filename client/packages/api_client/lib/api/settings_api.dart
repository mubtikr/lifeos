//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SettingsApi {
  SettingsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/settings/focus`: current Grace/focus settings.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> settingsFocusGetWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/settings/focus';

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

  /// `GET /api/v1/settings/focus`: current Grace/focus settings.
  Future<FocusSettingsDto?> settingsFocusGet() async {
    final response = await settingsFocusGetWithHttpInfo();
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
        'FocusSettingsDto',
      ) as FocusSettingsDto;
    }
    return null;
  }

  /// `PUT /api/v1/settings/focus`: enables/disables Grace mode.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PutFocusRequest] putFocusRequest (required):
  Future<Response> settingsFocusPutWithHttpInfo(
    PutFocusRequest putFocusRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/settings/focus';

    // ignore: prefer_final_locals
    Object? postBody = putFocusRequest;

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

  /// `PUT /api/v1/settings/focus`: enables/disables Grace mode.
  ///
  /// Parameters:
  ///
  /// * [PutFocusRequest] putFocusRequest (required):
  Future<FocusSettingsDto?> settingsFocusPut(
    PutFocusRequest putFocusRequest,
  ) async {
    final response = await settingsFocusPutWithHttpInfo(
      putFocusRequest,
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
        'FocusSettingsDto',
      ) as FocusSettingsDto;
    }
    return null;
  }
}
