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

  /// `GET /api/v1/connectors/clickup/oauth/callback` (A9): finishes the OAuth flow from the browser redirect. The user is identified by the signed state prefix and verified by the service; no bearer header is required.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] code (required):
  ///   Authorization code
  ///
  /// * [String] state (required):
  ///   State issued by /oauth/start
  ///
  /// * [String] workspaceTag (required):
  ///   Isolated workspace tag
  ///
  /// * [String] pillarKey (required):
  ///   Pillar key
  ///
  /// * [String] teamId (required):
  ///   ClickUp team id
  ///
  /// * [String] listIds (required):
  ///   Comma-separated ClickUp list ids
  ///
  /// * [String] webhookBaseUrl (required):
  ///   Public webhook base URL
  ///
  /// * [String] displayName:
  ///   Optional workspace label
  ///
  /// * [String] teamName:
  ///   Optional team name
  Future<Response> completeClickupOauthGetWithHttpInfo(
    String code,
    String state,
    String workspaceTag,
    String pillarKey,
    String teamId,
    String listIds,
    String webhookBaseUrl, {
    String? displayName,
    String? teamName,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/oauth/callback';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'code', code));
    queryParams.addAll(_queryParams('', 'state', state));
    queryParams.addAll(_queryParams('', 'workspace_tag', workspaceTag));
    queryParams.addAll(_queryParams('', 'pillar_key', pillarKey));
    queryParams.addAll(_queryParams('', 'team_id', teamId));
    queryParams.addAll(_queryParams('', 'list_ids', listIds));
    queryParams.addAll(_queryParams('', 'webhook_base_url', webhookBaseUrl));
    if (displayName != null) {
      queryParams.addAll(_queryParams('', 'display_name', displayName));
    }
    if (teamName != null) {
      queryParams.addAll(_queryParams('', 'team_name', teamName));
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

  /// `GET /api/v1/connectors/clickup/oauth/callback` (A9): finishes the OAuth flow from the browser redirect. The user is identified by the signed state prefix and verified by the service; no bearer header is required.
  ///
  /// Parameters:
  ///
  /// * [String] code (required):
  ///   Authorization code
  ///
  /// * [String] state (required):
  ///   State issued by /oauth/start
  ///
  /// * [String] workspaceTag (required):
  ///   Isolated workspace tag
  ///
  /// * [String] pillarKey (required):
  ///   Pillar key
  ///
  /// * [String] teamId (required):
  ///   ClickUp team id
  ///
  /// * [String] listIds (required):
  ///   Comma-separated ClickUp list ids
  ///
  /// * [String] webhookBaseUrl (required):
  ///   Public webhook base URL
  ///
  /// * [String] displayName:
  ///   Optional workspace label
  ///
  /// * [String] teamName:
  ///   Optional team name
  Future<WorkspaceDto?> completeClickupOauthGet(
    String code,
    String state,
    String workspaceTag,
    String pillarKey,
    String teamId,
    String listIds,
    String webhookBaseUrl, {
    String? displayName,
    String? teamName,
  }) async {
    final response = await completeClickupOauthGetWithHttpInfo(
      code,
      state,
      workspaceTag,
      pillarKey,
      teamId,
      listIds,
      webhookBaseUrl,
      displayName: displayName,
      teamName: teamName,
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

  /// `POST /api/v1/connectors/clickup/oauth/callback` (A9): JSON variant of the callback for SPA clients.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ClickUpOAuthCallbackRequest] clickUpOAuthCallbackRequest (required):
  Future<Response> completeClickupOauthPostWithHttpInfo(
    ClickUpOAuthCallbackRequest clickUpOAuthCallbackRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/oauth/callback';

    // ignore: prefer_final_locals
    Object? postBody = clickUpOAuthCallbackRequest;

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

  /// `POST /api/v1/connectors/clickup/oauth/callback` (A9): JSON variant of the callback for SPA clients.
  ///
  /// Parameters:
  ///
  /// * [ClickUpOAuthCallbackRequest] clickUpOAuthCallbackRequest (required):
  Future<WorkspaceDto?> completeClickupOauthPost(
    ClickUpOAuthCallbackRequest clickUpOAuthCallbackRequest,
  ) async {
    final response = await completeClickupOauthPostWithHttpInfo(
      clickUpOAuthCallbackRequest,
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

  /// `POST /api/v1/connectors/clickup/discover` (A9): validate a ClickUp personal token and return selectable teams/lists without persisting it.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [DiscoverClickUpRequest] discoverClickUpRequest (required):
  Future<Response> discoverClickupWorkspacesWithHttpInfo(
    DiscoverClickUpRequest discoverClickUpRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/discover';

    // ignore: prefer_final_locals
    Object? postBody = discoverClickUpRequest;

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

  /// `POST /api/v1/connectors/clickup/discover` (A9): validate a ClickUp personal token and return selectable teams/lists without persisting it.
  ///
  /// Parameters:
  ///
  /// * [DiscoverClickUpRequest] discoverClickUpRequest (required):
  Future<ClickUpDiscoveryDto?> discoverClickupWorkspaces(
    DiscoverClickUpRequest discoverClickUpRequest,
  ) async {
    final response = await discoverClickupWorkspacesWithHttpInfo(
      discoverClickUpRequest,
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
        'ClickUpDiscoveryDto',
      ) as ClickUpDiscoveryDto;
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

  /// `GET /api/v1/connectors`: aggregate status of ClickUp workspaces and Google Calendar for the Settings connectors screen (T-API-01 API-24).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listConnectorsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors';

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

  /// `GET /api/v1/connectors`: aggregate status of ClickUp workspaces and Google Calendar for the Settings connectors screen (T-API-01 API-24).
  Future<ConnectorsAggregateResponse?> listConnectors() async {
    final response = await listConnectorsWithHttpInfo();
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
        'ConnectorsAggregateResponse',
      ) as ConnectorsAggregateResponse;
    }
    return null;
  }

  /// `GET /api/v1/connectors/external-tasks`: list synced external tasks with A8 filters (`workspace_tag`, `status`, `due_before`, `limit`, `cursor`), enriched DTO fields, and workspace totals.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] workspaceTag:
  ///   Filter by workspace tag
  ///
  /// * [String] status:
  ///   Status bucket: open|done|all
  ///
  /// * [String] dueBefore:
  ///   Only tasks due before this RFC 3339 instant
  ///
  /// * [int] limit:
  ///   Page size (1..=200, default 50)
  ///
  /// * [String] cursor:
  ///   Opaque pagination cursor
  Future<Response> listExternalTasksWithHttpInfo({
    String? workspaceTag,
    String? status,
    String? dueBefore,
    int? limit,
    String? cursor,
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
    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
    }
    if (dueBefore != null) {
      queryParams.addAll(_queryParams('', 'due_before', dueBefore));
    }
    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
    }
    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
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

  /// `GET /api/v1/connectors/external-tasks`: list synced external tasks with A8 filters (`workspace_tag`, `status`, `due_before`, `limit`, `cursor`), enriched DTO fields, and workspace totals.
  ///
  /// Parameters:
  ///
  /// * [String] workspaceTag:
  ///   Filter by workspace tag
  ///
  /// * [String] status:
  ///   Status bucket: open|done|all
  ///
  /// * [String] dueBefore:
  ///   Only tasks due before this RFC 3339 instant
  ///
  /// * [int] limit:
  ///   Page size (1..=200, default 50)
  ///
  /// * [String] cursor:
  ///   Opaque pagination cursor
  Future<ExternalTaskListResponse?> listExternalTasks({
    String? workspaceTag,
    String? status,
    String? dueBefore,
    int? limit,
    String? cursor,
  }) async {
    final response = await listExternalTasksWithHttpInfo(
      workspaceTag: workspaceTag,
      status: status,
      dueBefore: dueBefore,
      limit: limit,
      cursor: cursor,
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

  /// `POST /api/v1/connectors/external-tasks/{task_id}/reopen` (A10): reopen a completed task and push `open` to the source workspace.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  Future<Response> reopenExternalTaskWithHttpInfo(
    String taskId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/external-tasks/{task_id}/reopen'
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

  /// `POST /api/v1/connectors/external-tasks/{task_id}/reopen` (A10): reopen a completed task and push `open` to the source workspace.
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  Future<ExternalTaskDto?> reopenExternalTask(
    String taskId,
  ) async {
    final response = await reopenExternalTaskWithHttpInfo(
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

  /// `POST /api/v1/connectors/clickup/oauth/start` (A5/A9): returns the ClickUp consent URL bound to a user-scoped CSRF state.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ClickUpOAuthStartRequest] clickUpOAuthStartRequest (required):
  Future<Response> startClickupOauthWithHttpInfo(
    ClickUpOAuthStartRequest clickUpOAuthStartRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/clickup/oauth/start';

    // ignore: prefer_final_locals
    Object? postBody = clickUpOAuthStartRequest;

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

  /// `POST /api/v1/connectors/clickup/oauth/start` (A5/A9): returns the ClickUp consent URL bound to a user-scoped CSRF state.
  ///
  /// Parameters:
  ///
  /// * [ClickUpOAuthStartRequest] clickUpOAuthStartRequest (required):
  Future<ClickUpOAuthStartDto?> startClickupOauth(
    ClickUpOAuthStartRequest clickUpOAuthStartRequest,
  ) async {
    final response = await startClickupOauthWithHttpInfo(
      clickUpOAuthStartRequest,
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
        'ClickUpOAuthStartDto',
      ) as ClickUpOAuthStartDto;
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

  /// `PATCH /api/v1/connectors/external-tasks/{task_id}` (A10): update an external task status and push the mutation back to its source workspace.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  ///
  /// * [UpdateExternalTaskRequest] updateExternalTaskRequest (required):
  Future<Response> updateExternalTaskWithHttpInfo(
    String taskId,
    UpdateExternalTaskRequest updateExternalTaskRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/connectors/external-tasks/{task_id}'
        .replaceAll('{task_id}', taskId);

    // ignore: prefer_final_locals
    Object? postBody = updateExternalTaskRequest;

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

  /// `PATCH /api/v1/connectors/external-tasks/{task_id}` (A10): update an external task status and push the mutation back to its source workspace.
  ///
  /// Parameters:
  ///
  /// * [String] taskId (required):
  ///   External task UUID
  ///
  /// * [UpdateExternalTaskRequest] updateExternalTaskRequest (required):
  Future<ExternalTaskDto?> updateExternalTask(
    String taskId,
    UpdateExternalTaskRequest updateExternalTaskRequest,
  ) async {
    final response = await updateExternalTaskWithHttpInfo(
      taskId,
      updateExternalTaskRequest,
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
}
