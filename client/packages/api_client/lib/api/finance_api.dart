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

  /// `GET /api/v1/finance/transactions`: tenanted ledger, newest first.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> financeListTransactionsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/finance/transactions';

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

  /// `GET /api/v1/finance/transactions`: tenanted ledger, newest first.
  Future<List<TransactionDto>?> financeListTransactions() async {
    final response = await financeListTransactionsWithHttpInfo();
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
              responseBody, 'List<TransactionDto>') as List)
          .cast<TransactionDto>()
          .toList(growable: false);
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
}
