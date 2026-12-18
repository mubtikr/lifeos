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

  /// `GET /api/v1/devices`: the account's devices for the Settings list (AC3).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> deviceListWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices';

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

  /// `GET /api/v1/devices`: the account's devices for the Settings list (AC3).
  Future<DeviceListResponse?> deviceList() async {
    final response = await deviceListWithHttpInfo();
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
        'DeviceListResponse',
      ) as DeviceListResponse;
    }
    return null;
  }

  /// `POST /api/v1/devices/pair/confirm`: the signed-in phone approves the scanned session; the Mac receives its token pair over the open pairing WebSocket channel (TASK-010 AC2/AC3/AC7).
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

  /// `POST /api/v1/devices/pair/confirm`: the signed-in phone approves the scanned session; the Mac receives its token pair over the open pairing WebSocket channel (TASK-010 AC2/AC3/AC7).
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

  /// `POST /api/v1/devices/pair/lookup`: resolves a live six-digit pairing code to its session metadata without consuming it (manual pairing fallback).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PairLookupRequest] pairLookupRequest (required):
  Future<Response> devicePairLookupWithHttpInfo(
    PairLookupRequest pairLookupRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices/pair/lookup';

    // ignore: prefer_final_locals
    Object? postBody = pairLookupRequest;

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

  /// `POST /api/v1/devices/pair/lookup`: resolves a live six-digit pairing code to its session metadata without consuming it (manual pairing fallback).
  ///
  /// Parameters:
  ///
  /// * [PairLookupRequest] pairLookupRequest (required):
  Future<PairLookupResponse?> devicePairLookup(
    PairLookupRequest pairLookupRequest,
  ) async {
    final response = await devicePairLookupWithHttpInfo(
      pairLookupRequest,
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
        'PairLookupResponse',
      ) as PairLookupResponse;
    }
    return null;
  }

  /// `POST /api/v1/devices/pair/request`: pre-auth Mac starts a short-lived pairing session and displays the QR (TASK-010 AC1/AC7).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PairRequestRequest] pairRequestRequest (required):
  Future<Response> devicePairRequestWithHttpInfo(
    PairRequestRequest pairRequestRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices/pair/request';

    // ignore: prefer_final_locals
    Object? postBody = pairRequestRequest;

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

  /// `POST /api/v1/devices/pair/request`: pre-auth Mac starts a short-lived pairing session and displays the QR (TASK-010 AC1/AC7).
  ///
  /// Parameters:
  ///
  /// * [PairRequestRequest] pairRequestRequest (required):
  Future<PairRequestResponse?> devicePairRequest(
    PairRequestRequest pairRequestRequest,
  ) async {
    final response = await devicePairRequestWithHttpInfo(
      pairRequestRequest,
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
        'PairRequestResponse',
      ) as PairRequestResponse;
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

  /// `PATCH /api/v1/devices/{device_id}`: rename a paired device.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] deviceId (required):
  ///   Device to rename
  ///
  /// * [RenameDeviceRequest] renameDeviceRequest (required):
  Future<Response> deviceRenameWithHttpInfo(
    String deviceId,
    RenameDeviceRequest renameDeviceRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/devices/{device_id}'.replaceAll('{device_id}', deviceId);

    // ignore: prefer_final_locals
    Object? postBody = renameDeviceRequest;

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

  /// `PATCH /api/v1/devices/{device_id}`: rename a paired device.
  ///
  /// Parameters:
  ///
  /// * [String] deviceId (required):
  ///   Device to rename
  ///
  /// * [RenameDeviceRequest] renameDeviceRequest (required):
  Future<DeviceListItem?> deviceRename(
    String deviceId,
    RenameDeviceRequest renameDeviceRequest,
  ) async {
    final response = await deviceRenameWithHttpInfo(
      deviceId,
      renameDeviceRequest,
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
        'DeviceListItem',
      ) as DeviceListItem;
    }
    return null;
  }

  /// `POST /api/v1/devices/{device_id}/revoke`: remote revocation of a paired Mac (TASK-010 Edit 1): kills its refresh sessions and notifies it in realtime.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] deviceId (required):
  ///   Device to revoke
  Future<Response> deviceRevokeWithHttpInfo(
    String deviceId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/devices/{device_id}/revoke'
        .replaceAll('{device_id}', deviceId);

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

  /// `POST /api/v1/devices/{device_id}/revoke`: remote revocation of a paired Mac (TASK-010 Edit 1): kills its refresh sessions and notifies it in realtime.
  ///
  /// Parameters:
  ///
  /// * [String] deviceId (required):
  ///   Device to revoke
  Future<RevokeDeviceResponse?> deviceRevoke(
    String deviceId,
  ) async {
    final response = await deviceRevokeWithHttpInfo(
      deviceId,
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
        'RevokeDeviceResponse',
      ) as RevokeDeviceResponse;
    }
    return null;
  }
}
