//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConnectorsApi {
  ConnectorsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/connectors/external-tasks/{task_id}/complete`: complete an external task in LifeOS and push the status back to its exact source workspace (TASK-205A acceptance criterion).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  Future<Response> completeExternalTaskWithHttpInfo(
    String taskId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/external-tasks/{task_id}/complete'
        .replaceAll('{task_id}', taskId);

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

  /// `POST /api/v1/connectors/external-tasks/{task_id}/complete`: complete an external task in LifeOS and push the status back to its exact source workspace (TASK-205A acceptance criterion).
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  Future<ExternalTaskDto?> completeExternalTask(
    String taskId,
  ) async {
    final response = await completeExternalTaskWithHttpInfo(
      taskId,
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
        'ExternalTaskDto',
      ) as ExternalTaskDto;
    }
    return null;
  }

  /// `DELETE /api/v1/connectors/clickup/workspaces/{connector_id}`: unregister a workspace and erase its encrypted credentials.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] connectorId (required):
  ///   Connector registration UUID
  Future<Response> deleteClickupWorkspaceWithHttpInfo(
    String connectorId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/workspaces/{connector_id}'
        .replaceAll('{connector_id}', connectorId);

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

  /// `DELETE /api/v1/connectors/clickup/workspaces/{connector_id}`: unregister a workspace and erase its encrypted credentials.
  ///
  /// Parameters:
  ///
  /// * [String] connectorId (required):
  ///   Connector registration UUID
  Future<DeleteWorkspaceResponse?> deleteClickupWorkspace(
    String connectorId,
  ) async {
    final response = await deleteClickupWorkspaceWithHttpInfo(
      connectorId,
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
        'DeleteWorkspaceResponse',
      ) as DeleteWorkspaceResponse;
    }
    return null;
  }

  /// `POST /api/v1/connectors/clickup/webhook/{connector_id}`: inbound platform webhook, authenticated by ClickUp's `X-Signature` header (`hex(HMAC-SHA256(webhook_secret, raw_body))`).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] connectorId (required):
  ///   Connector registration UUID
  ///
  /// * [String] xSignature (required):
  ///   ClickUp hex HMAC-SHA256 over the raw body
  Future<Response> ingestClickupWebhookWithHttpInfo(
    String connectorId,
    String xSignature,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/webhook/{connector_id}'
        .replaceAll('{connector_id}', connectorId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'X-Signature'] = parameterToString(xSignature);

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

  /// `POST /api/v1/connectors/clickup/webhook/{connector_id}`: inbound platform webhook, authenticated by ClickUp's `X-Signature` header (`hex(HMAC-SHA256(webhook_secret, raw_body))`).
  ///
  /// Parameters:
  ///
  /// * [String] connectorId (required):
  ///   Connector registration UUID
  ///
  /// * [String] xSignature (required):
  ///   ClickUp hex HMAC-SHA256 over the raw body
  Future<SyncSummaryDto?> ingestClickupWebhook(
    String connectorId,
    String xSignature,
  ) async {
    final response = await ingestClickupWebhookWithHttpInfo(
      connectorId,
      xSignature,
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
        'SyncSummaryDto',
      ) as SyncSummaryDto;
    }
    return null;
  }

  /// `GET /api/v1/connectors/clickup/workspaces`: list registered workspaces (secrets redacted).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listClickupWorkspacesWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/workspaces';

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

  /// `GET /api/v1/connectors/clickup/workspaces`: list registered workspaces (secrets redacted).
  Future<WorkspaceListResponse?> listClickupWorkspaces() async {
    final response = await listClickupWorkspacesWithHttpInfo();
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
        'WorkspaceListResponse',
      ) as WorkspaceListResponse;
    }
    return null;
  }

  /// `GET /api/v1/connectors/external-tasks`: list synced external tasks, optionally filtered by `workspace_tag`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] workspaceTag:
  ///   Filter by workspace tag
  Future<Response> listExternalTasksWithHttpInfo({
    String? workspaceTag,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/external-tasks';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (workspaceTag != null) {
      queryParams.addAll(_queryParams('', 'workspace_tag', workspaceTag));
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

  /// `GET /api/v1/connectors/external-tasks`: list synced external tasks, optionally filtered by `workspace_tag`.
  ///
  /// Parameters:
  ///
  /// * [String] workspaceTag:
  ///   Filter by workspace tag
  Future<ExternalTaskListResponse?> listExternalTasks({
    String? workspaceTag,
  }) async {
    final response = await listExternalTasksWithHttpInfo(
      workspaceTag: workspaceTag,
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
        'ExternalTaskListResponse',
      ) as ExternalTaskListResponse;
    }
    return null;
  }

  /// `POST /api/v1/connectors/external-tasks/{task_id}/focus-time`: push a LifeOS focus interval to the task's exact source workspace.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  ///
  /// * [FocusTimeRequest] focusTimeRequest (required):
  Future<Response> logExternalTaskFocusTimeWithHttpInfo(
    String taskId,
    FocusTimeRequest focusTimeRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/external-tasks/{task_id}/focus-time'
        .replaceAll('{task_id}', taskId);

    // ignore: prefer_final_locals
    Object? postBody = focusTimeRequest;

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

  /// `POST /api/v1/connectors/external-tasks/{task_id}/focus-time`: push a LifeOS focus interval to the task's exact source workspace.
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  ///
  /// * [FocusTimeRequest] focusTimeRequest (required):
  Future<AckDto?> logExternalTaskFocusTime(
    String taskId,
    FocusTimeRequest focusTimeRequest,
  ) async {
    final response = await logExternalTaskFocusTimeWithHttpInfo(
      taskId,
      focusTimeRequest,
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
        'AckDto',
      ) as AckDto;
    }
    return null;
  }

  /// `POST /api/v1/connectors/clickup/workspaces`: register one independent ClickUp workspace (encrypted credentials + webhook registration).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [RegisterWorkspaceRequest] registerWorkspaceRequest (required):
  Future<Response> registerClickupWorkspaceWithHttpInfo(
    RegisterWorkspaceRequest registerWorkspaceRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/workspaces';

    // ignore: prefer_final_locals
    Object? postBody = registerWorkspaceRequest;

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

  /// `POST /api/v1/connectors/clickup/workspaces`: register one independent ClickUp workspace (encrypted credentials + webhook registration).
  ///
  /// Parameters:
  ///
  /// * [RegisterWorkspaceRequest] registerWorkspaceRequest (required):
  Future<WorkspaceDto?> registerClickupWorkspace(
    RegisterWorkspaceRequest registerWorkspaceRequest,
  ) async {
    final response = await registerClickupWorkspaceWithHttpInfo(
      registerWorkspaceRequest,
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
        'WorkspaceDto',
      ) as WorkspaceDto;
    }
    return null;
  }

  /// `POST /api/v1/connectors/clickup/workspaces/{connector_id}/sync`: run one delta-sync pass for a registered workspace.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] connectorId (required):
  ///   Connector registration UUID
  Future<Response> syncClickupWorkspaceWithHttpInfo(
    String connectorId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/workspaces/{connector_id}/sync'
        .replaceAll('{connector_id}', connectorId);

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

  /// `POST /api/v1/connectors/clickup/workspaces/{connector_id}/sync`: run one delta-sync pass for a registered workspace.
  ///
  /// Parameters:
  ///
  /// * [String] connectorId (required):
  ///   Connector registration UUID
  Future<SyncSummaryDto?> syncClickupWorkspace(
    String connectorId,
  ) async {
    final response = await syncClickupWorkspaceWithHttpInfo(
      connectorId,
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
        'SyncSummaryDto',
      ) as SyncSummaryDto;
    }
    return null;
  }
}
