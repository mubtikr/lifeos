//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssetsApi {
  AssetsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/assets/{id}/maintenance`: adds a preventive schedule.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  ///
  /// * [CreateMaintenanceRequest] createMaintenanceRequest (required):
  Future<Response> assetsAddMaintenanceWithHttpInfo(
    String id,
    CreateMaintenanceRequest createMaintenanceRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/{id}/maintenance'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = createMaintenanceRequest;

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

  /// `POST /api/v1/assets/{id}/maintenance`: adds a preventive schedule.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  ///
  /// * [CreateMaintenanceRequest] createMaintenanceRequest (required):
  Future<MaintenanceDto?> assetsAddMaintenance(
    String id,
    CreateMaintenanceRequest createMaintenanceRequest,
  ) async {
    final response = await assetsAddMaintenanceWithHttpInfo(
      id,
      createMaintenanceRequest,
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
        'MaintenanceDto',
      ) as MaintenanceDto;
    }
    return null;
  }

  /// `POST /api/v1/assets/{id}/auto-link`: classifies recent debits into TCO.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  Future<Response> assetsAutoLinkWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/{id}/auto-link'.replaceAll('{id}', id);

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

  /// `POST /api/v1/assets/{id}/auto-link`: classifies recent debits into TCO.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  Future<AutoLinkResponseDto?> assetsAutoLink(
    String id,
  ) async {
    final response = await assetsAutoLinkWithHttpInfo(
      id,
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
        'AutoLinkResponseDto',
      ) as AutoLinkResponseDto;
    }
    return null;
  }

  /// `POST /api/v1/assets`: registers one vehicle/real-estate/hardware/ investment/digital-IP asset.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateAssetRequest] createAssetRequest (required):
  Future<Response> assetsCreateWithHttpInfo(
    CreateAssetRequest createAssetRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets';

    // ignore: prefer_final_locals
    Object? postBody = createAssetRequest;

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

  /// `POST /api/v1/assets`: registers one vehicle/real-estate/hardware/ investment/digital-IP asset.
  ///
  /// Parameters:
  ///
  /// * [CreateAssetRequest] createAssetRequest (required):
  Future<AssetDto?> assetsCreate(
    CreateAssetRequest createAssetRequest,
  ) async {
    final response = await assetsCreateWithHttpInfo(
      createAssetRequest,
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
        'AssetDto',
      ) as AssetDto;
    }
    return null;
  }

  /// `POST /api/v1/assets/goals`: evaluates guardrails and persists an acquisition goal.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateAssetGoalRequest] createAssetGoalRequest (required):
  Future<Response> assetsCreateGoalWithHttpInfo(
    CreateAssetGoalRequest createAssetGoalRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/goals';

    // ignore: prefer_final_locals
    Object? postBody = createAssetGoalRequest;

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

  /// `POST /api/v1/assets/goals`: evaluates guardrails and persists an acquisition goal.
  ///
  /// Parameters:
  ///
  /// * [CreateAssetGoalRequest] createAssetGoalRequest (required):
  Future<AssetGoalDto?> assetsCreateGoal(
    CreateAssetGoalRequest createAssetGoalRequest,
  ) async {
    final response = await assetsCreateGoalWithHttpInfo(
      createAssetGoalRequest,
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
        'AssetGoalDto',
      ) as AssetGoalDto;
    }
    return null;
  }

  /// `DELETE /api/v1/assets/{id}`: removes an asset and cascaded valuations/schedules.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  Future<Response> assetsDeleteWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/assets/{id}`: removes an asset and cascaded valuations/schedules.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  Future<void> assetsDelete(
    String id,
  ) async {
    final response = await assetsDeleteWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `DELETE /api/v1/assets/goals/{id}`: removes one acquisition goal.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Goal id
  Future<Response> assetsDeleteGoalWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/goals/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/assets/goals/{id}`: removes one acquisition goal.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Goal id
  Future<void> assetsDeleteGoal(
    String id,
  ) async {
    final response = await assetsDeleteGoalWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `POST /api/v1/assets/guardrails/evaluate`: pure anti-overextension evaluation.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [GuardrailEvaluateRequest] guardrailEvaluateRequest (required):
  Future<Response> assetsEvaluateGuardrailsWithHttpInfo(
    GuardrailEvaluateRequest guardrailEvaluateRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/guardrails/evaluate';

    // ignore: prefer_final_locals
    Object? postBody = guardrailEvaluateRequest;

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

  /// `POST /api/v1/assets/guardrails/evaluate`: pure anti-overextension evaluation.
  ///
  /// Parameters:
  ///
  /// * [GuardrailEvaluateRequest] guardrailEvaluateRequest (required):
  Future<GuardrailEvaluateResponseDto?> assetsEvaluateGuardrails(
    GuardrailEvaluateRequest guardrailEvaluateRequest,
  ) async {
    final response = await assetsEvaluateGuardrailsWithHttpInfo(
      guardrailEvaluateRequest,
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
        'GuardrailEvaluateResponseDto',
      ) as GuardrailEvaluateResponseDto;
    }
    return null;
  }

  /// `POST /api/v1/assets/{id}/expenses/link`: explicitly links one transaction.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  ///
  /// * [LinkExpenseRequest] linkExpenseRequest (required):
  Future<Response> assetsLinkExpenseWithHttpInfo(
    String id,
    LinkExpenseRequest linkExpenseRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/{id}/expenses/link'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = linkExpenseRequest;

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

  /// `POST /api/v1/assets/{id}/expenses/link`: explicitly links one transaction.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  ///
  /// * [LinkExpenseRequest] linkExpenseRequest (required):
  Future<LinkExpenseResponseDto?> assetsLinkExpense(
    String id,
    LinkExpenseRequest linkExpenseRequest,
  ) async {
    final response = await assetsLinkExpenseWithHttpInfo(
      id,
      linkExpenseRequest,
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
        'LinkExpenseResponseDto',
      ) as LinkExpenseResponseDto;
    }
    return null;
  }

  /// `GET /api/v1/assets/goals`: lists acquisition goals.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> assetsListGoalsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/goals';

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

  /// `GET /api/v1/assets/goals`: lists acquisition goals.
  Future<AssetGoalsResponseDto?> assetsListGoals() async {
    final response = await assetsListGoalsWithHttpInfo();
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
        'AssetGoalsResponseDto',
      ) as AssetGoalsResponseDto;
    }
    return null;
  }

  /// `GET /api/v1/assets/overview`: allocation ring, assets, goals and maintenance.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> assetsOverviewWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/overview';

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

  /// `GET /api/v1/assets/overview`: allocation ring, assets, goals and maintenance.
  Future<AssetOverviewDto?> assetsOverview() async {
    final response = await assetsOverviewWithHttpInfo();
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
        'AssetOverviewDto',
      ) as AssetOverviewDto;
    }
    return null;
  }

  /// `POST /api/v1/assets/valuation/preview`: runs the Market Sanitizer on raw listings.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PreviewValuationRequest] previewValuationRequest (required):
  Future<Response> assetsPreviewValuationWithHttpInfo(
    PreviewValuationRequest previewValuationRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/valuation/preview';

    // ignore: prefer_final_locals
    Object? postBody = previewValuationRequest;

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

  /// `POST /api/v1/assets/valuation/preview`: runs the Market Sanitizer on raw listings.
  ///
  /// Parameters:
  ///
  /// * [PreviewValuationRequest] previewValuationRequest (required):
  Future<ValuationBandDto?> assetsPreviewValuation(
    PreviewValuationRequest previewValuationRequest,
  ) async {
    final response = await assetsPreviewValuationWithHttpInfo(
      previewValuationRequest,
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
        'ValuationBandDto',
      ) as ValuationBandDto;
    }
    return null;
  }

  /// `POST /api/v1/assets/{id}/revalue`: refreshes the live band (cooldown 1/week).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  Future<Response> assetsRevalueWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/{id}/revalue'.replaceAll('{id}', id);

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

  /// `POST /api/v1/assets/{id}/revalue`: refreshes the live band (cooldown 1/week).
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Asset id
  Future<RevalueResponseDto?> assetsRevalue(
    String id,
  ) async {
    final response = await assetsRevalueWithHttpInfo(
      id,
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
        'RevalueResponseDto',
      ) as RevalueResponseDto;
    }
    return null;
  }

  /// `POST /api/v1/assets/maintenance/sync`: emits due maintenance to Calendar proposals.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> assetsSyncMaintenanceWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/assets/maintenance/sync';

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

  /// `POST /api/v1/assets/maintenance/sync`: emits due maintenance to Calendar proposals.
  Future<MaintenanceSyncResponseDto?> assetsSyncMaintenance() async {
    final response = await assetsSyncMaintenanceWithHttpInfo();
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
        'MaintenanceSyncResponseDto',
      ) as MaintenanceSyncResponseDto;
    }
    return null;
  }
}
