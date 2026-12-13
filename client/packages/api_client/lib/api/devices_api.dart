//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DevicesApi {
  DevicesApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/devices/pair/confirm`: unauthenticated Mac redeems the code.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PairConfirmRequest] pairConfirmRequest (required):
  Future<Response> devicePairConfirmWithHttpInfo(
    PairConfirmRequest pairConfirmRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices/pair/confirm';

    // ignore: prefer_final_locals
    Object? postBody = pairConfirmRequest;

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

  /// `POST /api/v1/devices/pair/confirm`: unauthenticated Mac redeems the code.
  ///
  /// Parameters:
  ///
  /// * [PairConfirmRequest] pairConfirmRequest (required):
  Future<PairConfirmResponse?> devicePairConfirm(
    PairConfirmRequest pairConfirmRequest,
  ) async {
    final response = await devicePairConfirmWithHttpInfo(
      pairConfirmRequest,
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
        'PairConfirmResponse',
      ) as PairConfirmResponse;
    }
    return null;
  }

  /// `POST /api/v1/devices/pair/start`: signed-in device issues a 6-digit code.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> devicePairStartWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices/pair/start';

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

  /// `POST /api/v1/devices/pair/start`: signed-in device issues a 6-digit code.
  Future<PairStartResponse?> devicePairStart() async {
    final response = await devicePairStartWithHttpInfo();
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
        'PairStartResponse',
      ) as PairStartResponse;
    }
    return null;
  }

  /// `POST /api/v1/devices/register`: upsert by `X-Device-Id` + store APNs token.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] xDeviceId (required):
  ///   Stable client-generated device id
  ///
  /// * [DeviceRegisterRequest] deviceRegisterRequest (required):
  Future<Response> deviceRegisterWithHttpInfo(
    String xDeviceId,
    DeviceRegisterRequest deviceRegisterRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices/register';

    // ignore: prefer_final_locals
    Object? postBody = deviceRegisterRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'x-device-id'] = parameterToString(xDeviceId);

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

  /// `POST /api/v1/devices/register`: upsert by `X-Device-Id` + store APNs token.
  ///
  /// Parameters:
  ///
  /// * [String] xDeviceId (required):
  ///   Stable client-generated device id
  ///
  /// * [DeviceRegisterRequest] deviceRegisterRequest (required):
  Future<DeviceResponse?> deviceRegister(
    String xDeviceId,
    DeviceRegisterRequest deviceRegisterRequest,
  ) async {
    final response = await deviceRegisterWithHttpInfo(
      xDeviceId,
      deviceRegisterRequest,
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
        'DeviceResponse',
      ) as DeviceResponse;
    }
    return null;
  }
}
