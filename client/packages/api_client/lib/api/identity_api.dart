//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IdentityApi {
  IdentityApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/identity/goals`: the season's Boss Fights and Daily Levers.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> identityGetGoalsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/identity/goals';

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

  /// `GET /api/v1/identity/goals`: the season's Boss Fights and Daily Levers.
  Future<List<GoalDto>?> identityGetGoals() async {
    final response = await identityGetGoalsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<GoalDto>')
              as List)
          .cast<GoalDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/identity/pillars`: the user's pillar floors.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> identityGetPillarsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/identity/pillars';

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

  /// `GET /api/v1/identity/pillars`: the user's pillar floors.
  Future<List<PillarDto>?> identityGetPillars() async {
    final response = await identityGetPillarsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<PillarDto>')
              as List)
          .cast<PillarDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/identity/profile`: the signed-in user's identity profile.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> identityGetProfileWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/identity/profile';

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

  /// `GET /api/v1/identity/profile`: the signed-in user's identity profile.
  Future<ProfileDto?> identityGetProfile() async {
    final response = await identityGetProfileWithHttpInfo();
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
        'ProfileDto',
      ) as ProfileDto;
    }
    return null;
  }

  /// `PUT /api/v1/identity/goals`: replaces the season goal tree (idempotent).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PutGoalsRequest] putGoalsRequest (required):
  Future<Response> identityPutGoalsWithHttpInfo(
    PutGoalsRequest putGoalsRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/identity/goals';

    // ignore: prefer_final_locals
    Object? postBody = putGoalsRequest;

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

  /// `PUT /api/v1/identity/goals`: replaces the season goal tree (idempotent).
  ///
  /// Parameters:
  ///
  /// * [PutGoalsRequest] putGoalsRequest (required):
  Future<List<GoalDto>?> identityPutGoals(
    PutGoalsRequest putGoalsRequest,
  ) async {
    final response = await identityPutGoalsWithHttpInfo(
      putGoalsRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<GoalDto>')
              as List)
          .cast<GoalDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `PUT /api/v1/identity/pillars`: upserts floors, enforcing the Over-Constraint rule (422 with the exact deficit, AC1).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PutPillarsRequest] putPillarsRequest (required):
  Future<Response> identityPutPillarsWithHttpInfo(
    PutPillarsRequest putPillarsRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/identity/pillars';

    // ignore: prefer_final_locals
    Object? postBody = putPillarsRequest;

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

  /// `PUT /api/v1/identity/pillars`: upserts floors, enforcing the Over-Constraint rule (422 with the exact deficit, AC1).
  ///
  /// Parameters:
  ///
  /// * [PutPillarsRequest] putPillarsRequest (required):
  Future<List<PillarDto>?> identityPutPillars(
    PutPillarsRequest putPillarsRequest,
  ) async {
    final response = await identityPutPillarsWithHttpInfo(
      putPillarsRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<PillarDto>')
              as List)
          .cast<PillarDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `PUT /api/v1/identity/profile`: upserts the profile (idempotent).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PutProfileRequest] putProfileRequest (required):
  Future<Response> identityPutProfileWithHttpInfo(
    PutProfileRequest putProfileRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/identity/profile';

    // ignore: prefer_final_locals
    Object? postBody = putProfileRequest;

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

  /// `PUT /api/v1/identity/profile`: upserts the profile (idempotent).
  ///
  /// Parameters:
  ///
  /// * [PutProfileRequest] putProfileRequest (required):
  Future<ProfileDto?> identityPutProfile(
    PutProfileRequest putProfileRequest,
  ) async {
    final response = await identityPutProfileWithHttpInfo(
      putProfileRequest,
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
        'ProfileDto',
      ) as ProfileDto;
    }
    return null;
  }
}
