//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MCPApi {
  MCPApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/mcp/approvals/{id}/confirm`: executes the approved write tool.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Approval id
  Future<Response> mcpConfirmApprovalWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/approvals/{id}/confirm'.replaceAll('{id}', id);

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

  /// `POST /api/v1/mcp/approvals/{id}/confirm`: executes the approved write tool.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Approval id
  Future<InvokeToolResponse?> mcpConfirmApproval(
    String id,
  ) async {
    final response = await mcpConfirmApprovalWithHttpInfo(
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
        'InvokeToolResponse',
      ) as InvokeToolResponse;
    }
    return null;
  }

  /// `POST /api/v1/mcp/goal-bindings`: binds a goal metric to an MCP tool.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateBindingRequest] createBindingRequest (required):
  Future<Response> mcpCreateGoalBindingWithHttpInfo(
    CreateBindingRequest createBindingRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/goal-bindings';

    // ignore: prefer_final_locals
    Object? postBody = createBindingRequest;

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

  /// `POST /api/v1/mcp/goal-bindings`: binds a goal metric to an MCP tool.
  ///
  /// Parameters:
  ///
  /// * [CreateBindingRequest] createBindingRequest (required):
  Future<McpGoalBindingDto?> mcpCreateGoalBinding(
    CreateBindingRequest createBindingRequest,
  ) async {
    final response = await mcpCreateGoalBindingWithHttpInfo(
      createBindingRequest,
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
        'McpGoalBindingDto',
      ) as McpGoalBindingDto;
    }
    return null;
  }

  /// `DELETE /api/v1/mcp/goal-bindings/{id}`: deletes one Goal binding.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Binding id
  Future<Response> mcpDeleteGoalBindingWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/goal-bindings/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/mcp/goal-bindings/{id}`: deletes one Goal binding.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Binding id
  Future<void> mcpDeleteGoalBinding(
    String id,
  ) async {
    final response = await mcpDeleteGoalBindingWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `DELETE /api/v1/mcp/servers/{id}`: deletes one server and its credentials.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  Future<Response> mcpDeleteServerWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/mcp/servers/{id}`: deletes one server and its credentials.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  Future<void> mcpDeleteServer(
    String id,
  ) async {
    final response = await mcpDeleteServerWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `POST /api/v1/mcp/approvals/{id}/deny`: dismisses the approval; the tool never executes.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Approval id
  Future<Response> mcpDenyApprovalWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/approvals/{id}/deny'.replaceAll('{id}', id);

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

  /// `POST /api/v1/mcp/approvals/{id}/deny`: dismisses the approval; the tool never executes.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Approval id
  Future<void> mcpDenyApproval(
    String id,
  ) async {
    final response = await mcpDenyApprovalWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `POST /api/v1/mcp/servers/{id}/discover`: lists + indexes the server's tools.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  Future<Response> mcpDiscoverToolsWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers/{id}/discover'.replaceAll('{id}', id);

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

  /// `POST /api/v1/mcp/servers/{id}/discover`: lists + indexes the server's tools.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  Future<DiscoverResponse?> mcpDiscoverTools(
    String id,
  ) async {
    final response = await mcpDiscoverToolsWithHttpInfo(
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
        'DiscoverResponse',
      ) as DiscoverResponse;
    }
    return null;
  }

  /// `GET /api/v1/mcp/goal-bindings/{id}/progress`: live progress of one bound goal.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Binding id
  Future<Response> mcpGoalProgressWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/mcp/goal-bindings/{id}/progress'.replaceAll('{id}', id);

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

  /// `GET /api/v1/mcp/goal-bindings/{id}/progress`: live progress of one bound goal.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   Binding id
  Future<McpGoalProgressDto?> mcpGoalProgress(
    String id,
  ) async {
    final response = await mcpGoalProgressWithHttpInfo(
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
        'McpGoalProgressDto',
      ) as McpGoalProgressDto;
    }
    return null;
  }

  /// `POST /api/v1/mcp/servers/{id}/invoke`: read-only tools execute immediately; write tools (`readOnlyHint: false`) halt with a Level 1 Approval Card (202).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [InvokeToolRequest] invokeToolRequest (required):
  Future<Response> mcpInvokeToolWithHttpInfo(
    String id,
    InvokeToolRequest invokeToolRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers/{id}/invoke'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = invokeToolRequest;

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

  /// `POST /api/v1/mcp/servers/{id}/invoke`: read-only tools execute immediately; write tools (`readOnlyHint: false`) halt with a Level 1 Approval Card (202).
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [InvokeToolRequest] invokeToolRequest (required):
  Future<InvokeToolResponse?> mcpInvokeTool(
    String id,
    InvokeToolRequest invokeToolRequest,
  ) async {
    final response = await mcpInvokeToolWithHttpInfo(
      id,
      invokeToolRequest,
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
        'InvokeToolResponse',
      ) as InvokeToolResponse;
    }
    return null;
  }

  /// `GET /api/v1/mcp/approvals`: pending Level 1 MCP tool approvals.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> mcpListApprovalsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/approvals';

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

  /// `GET /api/v1/mcp/approvals`: pending Level 1 MCP tool approvals.
  Future<List<McpApprovalDto>?> mcpListApprovals() async {
    final response = await mcpListApprovalsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<McpApprovalDto>') as List)
          .cast<McpApprovalDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/mcp/goal-bindings`: lists the tenant's Goal bindings.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> mcpListGoalBindingsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/goal-bindings';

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

  /// `GET /api/v1/mcp/goal-bindings`: lists the tenant's Goal bindings.
  Future<List<McpGoalBindingDto>?> mcpListGoalBindings() async {
    final response = await mcpListGoalBindingsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<McpGoalBindingDto>') as List)
          .cast<McpGoalBindingDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/mcp/servers`: lists the tenant's registered MCP servers.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> mcpListServersWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers';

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

  /// `GET /api/v1/mcp/servers`: lists the tenant's registered MCP servers.
  Future<List<McpServerDto>?> mcpListServers() async {
    final response = await mcpListServersWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<McpServerDto>') as List)
          .cast<McpServerDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/mcp/servers/{id}/tools`: cached tools of one server.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  Future<Response> mcpListToolsWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers/{id}/tools'.replaceAll('{id}', id);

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

  /// `GET /api/v1/mcp/servers/{id}/tools`: cached tools of one server.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  Future<List<McpToolDto>?> mcpListTools(
    String id,
  ) async {
    final response = await mcpListToolsWithHttpInfo(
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
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<McpToolDto>')
              as List)
          .cast<McpToolDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/mcp/servers/{id}/oauth/exchange`: exchanges the callback code and stores encrypted tokens.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [OAuthExchangeRequest] oAuthExchangeRequest (required):
  Future<Response> mcpOauthExchangeWithHttpInfo(
    String id,
    OAuthExchangeRequest oAuthExchangeRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/mcp/servers/{id}/oauth/exchange'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = oAuthExchangeRequest;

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

  /// `POST /api/v1/mcp/servers/{id}/oauth/exchange`: exchanges the callback code and stores encrypted tokens.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [OAuthExchangeRequest] oAuthExchangeRequest (required):
  Future<OAuthExchangeResponse?> mcpOauthExchange(
    String id,
    OAuthExchangeRequest oAuthExchangeRequest,
  ) async {
    final response = await mcpOauthExchangeWithHttpInfo(
      id,
      oAuthExchangeRequest,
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
        'OAuthExchangeResponse',
      ) as OAuthExchangeResponse;
    }
    return null;
  }

  /// `POST /api/v1/mcp/servers/{id}/oauth/start`: starts OAuth 2.1 + PKCE.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [OAuthStartRequest] oAuthStartRequest (required):
  Future<Response> mcpOauthStartWithHttpInfo(
    String id,
    OAuthStartRequest oAuthStartRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers/{id}/oauth/start'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = oAuthStartRequest;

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

  /// `POST /api/v1/mcp/servers/{id}/oauth/start`: starts OAuth 2.1 + PKCE.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [OAuthStartRequest] oAuthStartRequest (required):
  Future<OAuthStartResponse?> mcpOauthStart(
    String id,
    OAuthStartRequest oAuthStartRequest,
  ) async {
    final response = await mcpOauthStartWithHttpInfo(
      id,
      oAuthStartRequest,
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
        'OAuthStartResponse',
      ) as OAuthStartResponse;
    }
    return null;
  }

  /// `POST /api/v1/mcp/servers`: registers a remote or mac-stdio MCP server.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [RegisterServerRequest] registerServerRequest (required):
  Future<Response> mcpRegisterServerWithHttpInfo(
    RegisterServerRequest registerServerRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers';

    // ignore: prefer_final_locals
    Object? postBody = registerServerRequest;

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

  /// `POST /api/v1/mcp/servers`: registers a remote or mac-stdio MCP server.
  ///
  /// Parameters:
  ///
  /// * [RegisterServerRequest] registerServerRequest (required):
  Future<McpServerDto?> mcpRegisterServer(
    RegisterServerRequest registerServerRequest,
  ) async {
    final response = await mcpRegisterServerWithHttpInfo(
      registerServerRequest,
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
        'McpServerDto',
      ) as McpServerDto;
    }
    return null;
  }

  /// `PATCH /api/v1/mcp/servers/{id}`: toggles opt-in `subscriptions/listen`.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [UpdateServerRequest] updateServerRequest (required):
  Future<Response> mcpUpdateServerWithHttpInfo(
    String id,
    UpdateServerRequest updateServerRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/mcp/servers/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateServerRequest;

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

  /// `PATCH /api/v1/mcp/servers/{id}`: toggles opt-in `subscriptions/listen`.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///   MCP server id
  ///
  /// * [UpdateServerRequest] updateServerRequest (required):
  Future<McpServerDto?> mcpUpdateServer(
    String id,
    UpdateServerRequest updateServerRequest,
  ) async {
    final response = await mcpUpdateServerWithHttpInfo(
      id,
      updateServerRequest,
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
        'McpServerDto',
      ) as McpServerDto;
    }
    return null;
  }
}
