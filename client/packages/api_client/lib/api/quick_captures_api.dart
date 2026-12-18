//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuickCapturesApi {
  QuickCapturesApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/quick-captures`: validates and stores one capture idempotently.
  ///
  /// `Idempotency-Key` (optional) overrides `client_event_id` as the dedupe key; replaying either key returns the original capture with `200` and `replayed: true` instead of creating a duplicate (`201`).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [QuickCaptureRequest] quickCaptureRequest (required):
  ///
  /// * [String] idempotencyKey:
  ///   Optional dedupe key (defaults to client_event_id)
  ///
  /// * [String] xDeviceId:
  ///   Optional device id; must be owned and not revoked
  Future<Response> quickCaptureCreateWithHttpInfo(
    QuickCaptureRequest quickCaptureRequest, {
    String? idempotencyKey,
    String? xDeviceId,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/quick-captures';

    // ignore: prefer_final_locals
    Object? postBody = quickCaptureRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (idempotencyKey != null) {
      headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    }
    if (xDeviceId != null) {
      headerParams[r'X-Device-Id'] = parameterToString(xDeviceId);
    }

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

  /// `POST /api/v1/quick-captures`: validates and stores one capture idempotently.
  ///
  /// `Idempotency-Key` (optional) overrides `client_event_id` as the dedupe key; replaying either key returns the original capture with `200` and `replayed: true` instead of creating a duplicate (`201`).
  ///
  /// Parameters:
  ///
  /// * [QuickCaptureRequest] quickCaptureRequest (required):
  ///
  /// * [String] idempotencyKey:
  ///   Optional dedupe key (defaults to client_event_id)
  ///
  /// * [String] xDeviceId:
  ///   Optional device id; must be owned and not revoked
  Future<QuickCaptureResponse?> quickCaptureCreate(
    QuickCaptureRequest quickCaptureRequest, {
    String? idempotencyKey,
    String? xDeviceId,
  }) async {
    final response = await quickCaptureCreateWithHttpInfo(
      quickCaptureRequest,
      idempotencyKey: idempotencyKey,
      xDeviceId: xDeviceId,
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
        'QuickCaptureResponse',
      ) as QuickCaptureResponse;
    }
    return null;
  }
}
