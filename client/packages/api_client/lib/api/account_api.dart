//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AccountApi {
  AccountApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `DELETE /api/v1/account`: cascading full data wipe (Doc 06 §5.3-2).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> accountDeleteWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account';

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

  /// `DELETE /api/v1/account`: cascading full data wipe (Doc 06 §5.3-2).
  Future<void> accountDelete() async {
    final response = await accountDeleteWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/account/export?format=json`: full JSON export, secrets excluded.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] format:
  ///   Only `json` is supported
  Future<Response> accountExportWithHttpInfo({
    String? format,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account/export';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (format != null) {
      queryParams.addAll(_queryParams('', 'format', format));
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

  /// `GET /api/v1/account/export?format=json`: full JSON export, secrets excluded.
  ///
  /// Parameters:
  ///
  /// * [String] format:
  ///   Only `json` is supported
  Future<Object?> accountExport({
    String? format,
  }) async {
    final response = await accountExportWithHttpInfo(
      format: format,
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
        'Object',
      ) as Object;
    }
    return null;
  }

  /// `POST /api/v1/account/export`: creates a ready export job (owner-scoped).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateExportRequest] createExportRequest (required):
  Future<Response> accountExportCreateWithHttpInfo(
    CreateExportRequest createExportRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account/export';

    // ignore: prefer_final_locals
    Object? postBody = createExportRequest;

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

  /// `POST /api/v1/account/export`: creates a ready export job (owner-scoped).
  ///
  /// Parameters:
  ///
  /// * [CreateExportRequest] createExportRequest (required):
  Future<ExportJobDto?> accountExportCreate(
    CreateExportRequest createExportRequest,
  ) async {
    final response = await accountExportCreateWithHttpInfo(
      createExportRequest,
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
        'ExportJobDto',
      ) as ExportJobDto;
    }
    return null;
  }

  /// `GET /api/v1/account/export/{job_id}`: export job status and payload.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] jobId (required):
  ///   Export job id (UUID)
  Future<Response> accountExportJobWithHttpInfo(
    String jobId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/account/export/{job_id}'.replaceAll('{job_id}', jobId);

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

  /// `GET /api/v1/account/export/{job_id}`: export job status and payload.
  ///
  /// Parameters:
  ///
  /// * [String] jobId (required):
  ///   Export job id (UUID)
  Future<ExportJobDto?> accountExportJob(
    String jobId,
  ) async {
    final response = await accountExportJobWithHttpInfo(
      jobId,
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
        'ExportJobDto',
      ) as ExportJobDto;
    }
    return null;
  }

  /// `GET /api/v1/account/export/summary`: size and per-table row counts.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> accountExportSummaryWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account/export/summary';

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

  /// `GET /api/v1/account/export/summary`: size and per-table row counts.
  Future<ExportSummaryDto?> accountExportSummary() async {
    final response = await accountExportSummaryWithHttpInfo();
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
        'ExportSummaryDto',
      ) as ExportSummaryDto;
    }
    return null;
  }

  /// `GET /api/v1/account/preferences`: synced theme/locale/notifications/grace.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> accountPreferencesGetWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account/preferences';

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

  /// `GET /api/v1/account/preferences`: synced theme/locale/notifications/grace.
  Future<PreferencesDto?> accountPreferencesGet() async {
    final response = await accountPreferencesGetWithHttpInfo();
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
        'PreferencesDto',
      ) as PreferencesDto;
    }
    return null;
  }

  /// `PUT /api/v1/account/preferences`: full-snapshot sync of preferences.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PutPreferencesRequest] putPreferencesRequest (required):
  Future<Response> accountPreferencesPutWithHttpInfo(
    PutPreferencesRequest putPreferencesRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account/preferences';

    // ignore: prefer_final_locals
    Object? postBody = putPreferencesRequest;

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

  /// `PUT /api/v1/account/preferences`: full-snapshot sync of preferences.
  ///
  /// Parameters:
  ///
  /// * [PutPreferencesRequest] putPreferencesRequest (required):
  Future<PreferencesDto?> accountPreferencesPut(
    PutPreferencesRequest putPreferencesRequest,
  ) async {
    final response = await accountPreferencesPutWithHttpInfo(
      putPreferencesRequest,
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
        'PreferencesDto',
      ) as PreferencesDto;
    }
    return null;
  }

  /// `GET /api/v1/account/summary`: account identity, plan and export metadata.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> accountSummaryWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/account/summary';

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

  /// `GET /api/v1/account/summary`: account identity, plan and export metadata.
  Future<AccountSummaryDto?> accountSummary() async {
    final response = await accountSummaryWithHttpInfo();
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
        'AccountSummaryDto',
      ) as AccountSummaryDto;
    }
    return null;
  }
}
