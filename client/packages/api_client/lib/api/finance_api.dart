//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FinanceApi {
  FinanceApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `POST /api/v1/finance/capture`: idempotent multi-channel capture (AC1/AC2).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [CaptureRequest] captureRequest (required):
  Future<Response> financeCaptureWithHttpInfo(
    String idempotencyKey,
    String xDeviceId,
    CaptureRequest captureRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/capture';

    // ignore: prefer_final_locals
    Object? postBody = captureRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);
    headerParams[r'X-Device-Id'] = parameterToString(xDeviceId);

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

  /// `POST /api/v1/finance/capture`: idempotent multi-channel capture (AC1/AC2).
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///   Mandatory deduplication key (Doc 07 §3.1-3)
  ///
  /// * [String] xDeviceId (required):
  ///   Mandatory originating device UUID (Doc 07 §3.1-3)
  ///
  /// * [CaptureRequest] captureRequest (required):
  Future<CaptureResponse?> financeCapture(
    String idempotencyKey,
    String xDeviceId,
    CaptureRequest captureRequest,
  ) async {
    final response = await financeCaptureWithHttpInfo(
      idempotencyKey,
      xDeviceId,
      captureRequest,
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
        'CaptureResponse',
      ) as CaptureResponse;
    }
    return null;
  }

  /// `POST /api/v1/finance/capture/dry-run`: parsed preview with zero writes.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CaptureRequest] captureRequest (required):
  Future<Response> financeCaptureDryRunWithHttpInfo(
    CaptureRequest captureRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/capture/dry-run';

    // ignore: prefer_final_locals
    Object? postBody = captureRequest;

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

  /// `POST /api/v1/finance/capture/dry-run`: parsed preview with zero writes.
  ///
  /// Parameters:
  ///
  /// * [CaptureRequest] captureRequest (required):
  Future<DryRunResponse?> financeCaptureDryRun(
    CaptureRequest captureRequest,
  ) async {
    final response = await financeCaptureDryRunWithHttpInfo(
      captureRequest,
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
        'DryRunResponse',
      ) as DryRunResponse;
    }
    return null;
  }

  /// `POST /api/v1/finance/triage/confirm`: bulk-idempotent triage confirmation.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [TriageConfirmRequest] triageConfirmRequest (required):
  Future<Response> financeConfirmTriageBulkWithHttpInfo(
    TriageConfirmRequest triageConfirmRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/triage/confirm';

    // ignore: prefer_final_locals
    Object? postBody = triageConfirmRequest;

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

  /// `POST /api/v1/finance/triage/confirm`: bulk-idempotent triage confirmation.
  ///
  /// Parameters:
  ///
  /// * [TriageConfirmRequest] triageConfirmRequest (required):
  Future<TriageBulkResponse?> financeConfirmTriageBulk(
    TriageConfirmRequest triageConfirmRequest,
  ) async {
    final response = await financeConfirmTriageBulkWithHttpInfo(
      triageConfirmRequest,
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
        'TriageBulkResponse',
      ) as TriageBulkResponse;
    }
    return null;
  }

  /// `POST /api/v1/finance/accounts`: create a multi-currency account.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateAccountRequest] createAccountRequest (required):
  Future<Response> financeCreateAccountWithHttpInfo(
    CreateAccountRequest createAccountRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/accounts';

    // ignore: prefer_final_locals
    Object? postBody = createAccountRequest;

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

  /// `POST /api/v1/finance/accounts`: create a multi-currency account.
  ///
  /// Parameters:
  ///
  /// * [CreateAccountRequest] createAccountRequest (required):
  Future<AccountDto?> financeCreateAccount(
    CreateAccountRequest createAccountRequest,
  ) async {
    final response = await financeCreateAccountWithHttpInfo(
      createAccountRequest,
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
        'AccountDto',
      ) as AccountDto;
    }
    return null;
  }

  /// `POST /api/v1/finance/recurring`: schedule an income/bill with a 72h lead.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateRecurringRequest] createRecurringRequest (required):
  Future<Response> financeCreateRecurringWithHttpInfo(
    CreateRecurringRequest createRecurringRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/recurring';

    // ignore: prefer_final_locals
    Object? postBody = createRecurringRequest;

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

  /// `POST /api/v1/finance/recurring`: schedule an income/bill with a 72h lead.
  ///
  /// Parameters:
  ///
  /// * [CreateRecurringRequest] createRecurringRequest (required):
  Future<RecurringScheduleDto?> financeCreateRecurring(
    CreateRecurringRequest createRecurringRequest,
  ) async {
    final response = await financeCreateRecurringWithHttpInfo(
      createRecurringRequest,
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
        'RecurringScheduleDto',
      ) as RecurringScheduleDto;
    }
    return null;
  }

  /// `POST /api/v1/finance/transactions`: manual structured transaction.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [CreateTransactionRequest] createTransactionRequest (required):
  Future<Response> financeCreateTransactionWithHttpInfo(
    String idempotencyKey,
    CreateTransactionRequest createTransactionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/transactions';

    // ignore: prefer_final_locals
    Object? postBody = createTransactionRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/finance/transactions`: manual structured transaction.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [CreateTransactionRequest] createTransactionRequest (required):
  Future<TransactionDto?> financeCreateTransaction(
    String idempotencyKey,
    CreateTransactionRequest createTransactionRequest,
  ) async {
    final response = await financeCreateTransactionWithHttpInfo(
      idempotencyKey,
      createTransactionRequest,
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
        'TransactionDto',
      ) as TransactionDto;
    }
    return null;
  }

  /// `POST /api/v1/finance/transfers`: atomic paired internal transfer.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [TransferRequest] transferRequest (required):
  Future<Response> financeCreateTransferWithHttpInfo(
    String idempotencyKey,
    TransferRequest transferRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/transfers';

    // ignore: prefer_final_locals
    Object? postBody = transferRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/finance/transfers`: atomic paired internal transfer.
  ///
  /// Parameters:
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [TransferRequest] transferRequest (required):
  Future<TransferResponse?> financeCreateTransfer(
    String idempotencyKey,
    TransferRequest transferRequest,
  ) async {
    final response = await financeCreateTransferWithHttpInfo(
      idempotencyKey,
      transferRequest,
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
        'TransferResponse',
      ) as TransferResponse;
    }
    return null;
  }

  /// `DELETE /api/v1/finance/accounts/{id}`: delete only when empty.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> financeDeleteAccountWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/accounts/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/finance/accounts/{id}`: delete only when empty.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> financeDeleteAccount(
    String id,
  ) async {
    final response = await financeDeleteAccountWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `DELETE /api/v1/finance/recurring/{id}`: delete a recurring schedule.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> financeDeleteRecurringWithHttpInfo(
    String id,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/recurring/{id}'.replaceAll('{id}', id);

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

  /// `DELETE /api/v1/finance/recurring/{id}`: delete a recurring schedule.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<void> financeDeleteRecurring(
    String id,
  ) async {
    final response = await financeDeleteRecurringWithHttpInfo(
      id,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `DELETE /api/v1/finance/transactions/{id}`: reverse delta; `?pair=true` deletes the paired transfer leg too.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [bool] pair:
  ///   Also delete the paired transfer leg
  Future<Response> financeDeleteTransactionWithHttpInfo(
    String id, {
    bool? pair,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/transactions/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (pair != null) {
      queryParams.addAll(_queryParams('', 'pair', pair));
    }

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

  /// `DELETE /api/v1/finance/transactions/{id}`: reverse delta; `?pair=true` deletes the paired transfer leg too.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [bool] pair:
  ///   Also delete the paired transfer leg
  Future<void> financeDeleteTransaction(
    String id, {
    bool? pair,
  }) async {
    final response = await financeDeleteTransactionWithHttpInfo(
      id,
      pair: pair,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/finance/shortcuts/templates/{template_type}`: one template.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] templateType (required):
  Future<Response> financeGetShortcutTemplateWithHttpInfo(
    String templateType,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/shortcuts/templates/{template_type}'
        .replaceAll('{template_type}', templateType);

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

  /// `GET /api/v1/finance/shortcuts/templates/{template_type}`: one template.
  ///
  /// Parameters:
  ///
  /// * [String] templateType (required):
  Future<ShortcutTemplateDto?> financeGetShortcutTemplate(
    String templateType,
  ) async {
    final response = await financeGetShortcutTemplateWithHttpInfo(
      templateType,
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
        'ShortcutTemplateDto',
      ) as ShortcutTemplateDto;
    }
    return null;
  }

  /// `GET /api/v1/finance/accounts`: this user's accounts.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> financeListAccountsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/accounts';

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

  /// `GET /api/v1/finance/accounts`: this user's accounts.
  Future<List<AccountDto>?> financeListAccounts() async {
    final response = await financeListAccountsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<AccountDto>')
              as List)
          .cast<AccountDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/finance/budgets`: this user's budgets.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> financeListBudgetsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/budgets';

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

  /// `GET /api/v1/finance/budgets`: this user's budgets.
  Future<List<FinanceBudgetDto>?> financeListBudgets() async {
    final response = await financeListBudgetsWithHttpInfo();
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
              responseBody, 'List<FinanceBudgetDto>') as List)
          .cast<FinanceBudgetDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/finance/categories`: this user's life categories.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> financeListCategoriesWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/categories';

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

  /// `GET /api/v1/finance/categories`: this user's life categories.
  Future<List<CategoryDto>?> financeListCategories() async {
    final response = await financeListCategoriesWithHttpInfo();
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
              responseBody, 'List<CategoryDto>') as List)
          .cast<CategoryDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/finance/recurring`: list schedules with optional active filter.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [bool] active:
  Future<Response> financeListRecurringWithHttpInfo({
    bool? active,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/recurring';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (active != null) {
      queryParams.addAll(_queryParams('', 'active', active));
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

  /// `GET /api/v1/finance/recurring`: list schedules with optional active filter.
  ///
  /// Parameters:
  ///
  /// * [bool] active:
  Future<List<RecurringScheduleDto>?> financeListRecurring({
    bool? active,
  }) async {
    final response = await financeListRecurringWithHttpInfo(
      active: active,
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
      return (await apiClient.deserializeAsync(
              responseBody, 'List<RecurringScheduleDto>') as List)
          .cast<RecurringScheduleDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/finance/shortcuts/templates`: allowlisted templates.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> financeListShortcutTemplatesWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/shortcuts/templates';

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

  /// `GET /api/v1/finance/shortcuts/templates`: allowlisted templates.
  Future<List<ShortcutTemplateDto>?> financeListShortcutTemplates() async {
    final response = await financeListShortcutTemplatesWithHttpInfo();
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
              responseBody, 'List<ShortcutTemplateDto>') as List)
          .cast<ShortcutTemplateDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/finance/transactions`: searchable, cursor-paginated ledger.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] q:
  ///   Search token (Arabic-folded)
  ///
  /// * [String] cursor:
  ///   Opaque keyset cursor
  ///
  /// * [String] limit:
  ///   Page size, default 50, max 200
  ///
  /// * [String] accountId:
  ///
  /// * [String] intentBucket:
  ///
  /// * [String] triageStatus:
  ///
  /// * [String] direction:
  ///
  /// * [String] from:
  ///   Inclusive YYYY-MM-DD
  ///
  /// * [String] to:
  ///   Inclusive YYYY-MM-DD
  ///
  /// * [String] categoryId:
  Future<Response> financeListTransactionsWithHttpInfo({
    String? q,
    String? cursor,
    String? limit,
    String? accountId,
    String? intentBucket,
    String? triageStatus,
    String? direction,
    String? from,
    String? to,
    String? categoryId,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/transactions';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (cursor != null) {
      queryParams.addAll(_queryParams('', 'cursor', cursor));
    }
    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
    }
    if (accountId != null) {
      queryParams.addAll(_queryParams('', 'account_id', accountId));
    }
    if (intentBucket != null) {
      queryParams.addAll(_queryParams('', 'intent_bucket', intentBucket));
    }
    if (triageStatus != null) {
      queryParams.addAll(_queryParams('', 'triage_status', triageStatus));
    }
    if (direction != null) {
      queryParams.addAll(_queryParams('', 'direction', direction));
    }
    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
    }
    if (categoryId != null) {
      queryParams.addAll(_queryParams('', 'category_id', categoryId));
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

  /// `GET /api/v1/finance/transactions`: searchable, cursor-paginated ledger.
  ///
  /// Parameters:
  ///
  /// * [String] q:
  ///   Search token (Arabic-folded)
  ///
  /// * [String] cursor:
  ///   Opaque keyset cursor
  ///
  /// * [String] limit:
  ///   Page size, default 50, max 200
  ///
  /// * [String] accountId:
  ///
  /// * [String] intentBucket:
  ///
  /// * [String] triageStatus:
  ///
  /// * [String] direction:
  ///
  /// * [String] from:
  ///   Inclusive YYYY-MM-DD
  ///
  /// * [String] to:
  ///   Inclusive YYYY-MM-DD
  ///
  /// * [String] categoryId:
  Future<TransactionListResponse?> financeListTransactions({
    String? q,
    String? cursor,
    String? limit,
    String? accountId,
    String? intentBucket,
    String? triageStatus,
    String? direction,
    String? from,
    String? to,
    String? categoryId,
  }) async {
    final response = await financeListTransactionsWithHttpInfo(
      q: q,
      cursor: cursor,
      limit: limit,
      accountId: accountId,
      intentBucket: intentBucket,
      triageStatus: triageStatus,
      direction: direction,
      from: from,
      to: to,
      categoryId: categoryId,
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
        'TransactionListResponse',
      ) as TransactionListResponse;
    }
    return null;
  }

  /// `POST /api/v1/finance/recurring/{id}/pay`: pay one occurrence atomically.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [RecurringPayRequest] recurringPayRequest (required):
  Future<Response> financePayRecurringWithHttpInfo(
    String id,
    String idempotencyKey,
    RecurringPayRequest recurringPayRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/recurring/{id}/pay'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = recurringPayRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/finance/recurring/{id}/pay`: pay one occurrence atomically.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [RecurringPayRequest] recurringPayRequest (required):
  Future<RecurringPayResponse?> financePayRecurring(
    String id,
    String idempotencyKey,
    RecurringPayRequest recurringPayRequest,
  ) async {
    final response = await financePayRecurringWithHttpInfo(
      id,
      idempotencyKey,
      recurringPayRequest,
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
        'RecurringPayResponse',
      ) as RecurringPayResponse;
    }
    return null;
  }

  /// `PUT /api/v1/finance/budgets/{intent_bucket}`: upsert a bucket budget.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] intentBucket (required):
  ///
  /// * [PutBudgetRequest] putBudgetRequest (required):
  Future<Response> financePutBudgetWithHttpInfo(
    String intentBucket,
    PutBudgetRequest putBudgetRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/budgets/{intent_bucket}'
        .replaceAll('{intent_bucket}', intentBucket);

    // ignore: prefer_final_locals
    Object? postBody = putBudgetRequest;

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

  /// `PUT /api/v1/finance/budgets/{intent_bucket}`: upsert a bucket budget.
  ///
  /// Parameters:
  ///
  /// * [String] intentBucket (required):
  ///
  /// * [PutBudgetRequest] putBudgetRequest (required):
  Future<FinanceBudgetDto?> financePutBudget(
    String intentBucket,
    PutBudgetRequest putBudgetRequest,
  ) async {
    final response = await financePutBudgetWithHttpInfo(
      intentBucket,
      putBudgetRequest,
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
        'FinanceBudgetDto',
      ) as FinanceBudgetDto;
    }
    return null;
  }

  /// `POST /api/v1/finance/accounts/{id}/reconcile`: auditable adjustment.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [ReconcileRequest] reconcileRequest (required):
  Future<Response> financeReconcileAccountWithHttpInfo(
    String id,
    String idempotencyKey,
    ReconcileRequest reconcileRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/finance/accounts/{id}/reconcile'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = reconcileRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'Idempotency-Key'] = parameterToString(idempotencyKey);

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

  /// `POST /api/v1/finance/accounts/{id}/reconcile`: auditable adjustment.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] idempotencyKey (required):
  ///
  /// * [ReconcileRequest] reconcileRequest (required):
  Future<ReconcileResponse?> financeReconcileAccount(
    String id,
    String idempotencyKey,
    ReconcileRequest reconcileRequest,
  ) async {
    final response = await financeReconcileAccountWithHttpInfo(
      id,
      idempotencyKey,
      reconcileRequest,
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
        'ReconcileResponse',
      ) as ReconcileResponse;
    }
    return null;
  }

  /// `GET /api/v1/finance/recurring/alerts`: schedules inside the 72h window.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> financeRecurringAlertsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/recurring/alerts';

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

  /// `GET /api/v1/finance/recurring/alerts`: schedules inside the 72h window.
  Future<List<RecurringAlertDto>?> financeRecurringAlerts() async {
    final response = await financeRecurringAlertsWithHttpInfo();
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
              responseBody, 'List<RecurringAlertDto>') as List)
          .cast<RecurringAlertDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/finance/shortcuts/events`: idempotent review events.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] xDeviceId (required):
  ///
  /// * [ShortcutEventsRequest] shortcutEventsRequest (required):
  Future<Response> financeShortcutEventsWithHttpInfo(
    String xDeviceId,
    ShortcutEventsRequest shortcutEventsRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/shortcuts/events';

    // ignore: prefer_final_locals
    Object? postBody = shortcutEventsRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    headerParams[r'X-Device-Id'] = parameterToString(xDeviceId);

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

  /// `POST /api/v1/finance/shortcuts/events`: idempotent review events.
  ///
  /// Parameters:
  ///
  /// * [String] xDeviceId (required):
  ///
  /// * [ShortcutEventsRequest] shortcutEventsRequest (required):
  Future<ShortcutEventsResponse?> financeShortcutEvents(
    String xDeviceId,
    ShortcutEventsRequest shortcutEventsRequest,
  ) async {
    final response = await financeShortcutEventsWithHttpInfo(
      xDeviceId,
      shortcutEventsRequest,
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
        'ShortcutEventsResponse',
      ) as ShortcutEventsResponse;
    }
    return null;
  }

  /// `GET /api/v1/finance/summary`: exact-decimal monthly summary and runway.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] currency:
  ///   EGP (default), USD, EUR or SAR
  ///
  /// * [String] month:
  ///   YYYY-MM (defaults to current UTC month)
  ///
  /// * [String] runwayMonths:
  ///   1..24 (default 3)
  Future<Response> financeSummaryWithHttpInfo({
    String? currency,
    String? month,
    String? runwayMonths,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/summary';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (currency != null) {
      queryParams.addAll(_queryParams('', 'currency', currency));
    }
    if (month != null) {
      queryParams.addAll(_queryParams('', 'month', month));
    }
    if (runwayMonths != null) {
      queryParams.addAll(_queryParams('', 'runway_months', runwayMonths));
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

  /// `GET /api/v1/finance/summary`: exact-decimal monthly summary and runway.
  ///
  /// Parameters:
  ///
  /// * [String] currency:
  ///   EGP (default), USD, EUR or SAR
  ///
  /// * [String] month:
  ///   YYYY-MM (defaults to current UTC month)
  ///
  /// * [String] runwayMonths:
  ///   1..24 (default 3)
  Future<FinanceSummaryDto?> financeSummary({
    String? currency,
    String? month,
    String? runwayMonths,
  }) async {
    final response = await financeSummaryWithHttpInfo(
      currency: currency,
      month: month,
      runwayMonths: runwayMonths,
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
        'FinanceSummaryDto',
      ) as FinanceSummaryDto;
    }
    return null;
  }

  /// `PATCH /api/v1/finance/accounts/{id}`: rename, retype or change currency.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateAccountRequest] updateAccountRequest (required):
  Future<Response> financeUpdateAccountWithHttpInfo(
    String id,
    UpdateAccountRequest updateAccountRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/accounts/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateAccountRequest;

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

  /// `PATCH /api/v1/finance/accounts/{id}`: rename, retype or change currency.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateAccountRequest] updateAccountRequest (required):
  Future<AccountDto?> financeUpdateAccount(
    String id,
    UpdateAccountRequest updateAccountRequest,
  ) async {
    final response = await financeUpdateAccountWithHttpInfo(
      id,
      updateAccountRequest,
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
        'AccountDto',
      ) as AccountDto;
    }
    return null;
  }

  /// `PATCH /api/v1/finance/recurring/{id}`: edit a recurring schedule.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateRecurringRequest] updateRecurringRequest (required):
  Future<Response> financeUpdateRecurringWithHttpInfo(
    String id,
    UpdateRecurringRequest updateRecurringRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/recurring/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateRecurringRequest;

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

  /// `PATCH /api/v1/finance/recurring/{id}`: edit a recurring schedule.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateRecurringRequest] updateRecurringRequest (required):
  Future<RecurringScheduleDto?> financeUpdateRecurring(
    String id,
    UpdateRecurringRequest updateRecurringRequest,
  ) async {
    final response = await financeUpdateRecurringWithHttpInfo(
      id,
      updateRecurringRequest,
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
        'RecurringScheduleDto',
      ) as RecurringScheduleDto;
    }
    return null;
  }

  /// `PATCH /api/v1/finance/transactions/{id}`: edit intent/category/fields.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateTransactionRequest] updateTransactionRequest (required):
  Future<Response> financeUpdateTransactionWithHttpInfo(
    String id,
    UpdateTransactionRequest updateTransactionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/transactions/{id}'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = updateTransactionRequest;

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

  /// `PATCH /api/v1/finance/transactions/{id}`: edit intent/category/fields.
  ///
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [UpdateTransactionRequest] updateTransactionRequest (required):
  Future<TransactionDto?> financeUpdateTransaction(
    String id,
    UpdateTransactionRequest updateTransactionRequest,
  ) async {
    final response = await financeUpdateTransactionWithHttpInfo(
      id,
      updateTransactionRequest,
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
        'TransactionDto',
      ) as TransactionDto;
    }
    return null;
  }
}
