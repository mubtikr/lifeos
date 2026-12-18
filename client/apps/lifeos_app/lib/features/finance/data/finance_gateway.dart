/// Finance API gateway over the authenticated Dio transport.
///
/// Mirrors the app's established gateway pattern: the JWT-bearing Dio carries
/// the session and rotates on 401 while domain parsing stays tolerant to
/// absent fields so the client works against rolling backend deployments
/// (T-P5-01/03/04/05 contracts).
library;

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum FinanceFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The request conflicts with current server state (HTTP 409).
  conflict,

  /// The API rejected the call or returned an unusable body.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every transport/contract problem.
///
/// The UI renders its own localized error copy (Doc 01 §8-9.5: never raw
/// stack traces or HTTP codes); [code] carries the RFC 7807 problem `code`
/// (e.g. `account_has_transactions`) for field-level mapping.
class FinanceFailure implements Exception {
  /// Creates a finance failure.
  const FinanceFailure(
    this.detail, {
    this.kind = FinanceFailureKind.server,
    this.statusCode,
    this.code,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs conflict vs server vs unexpected classification.
  final FinanceFailureKind kind;

  /// HTTP status code from a rejected response, when available.
  final int? statusCode;

  /// Machine-readable API error code, when the response supplied one.
  final String? code;

  /// True when the dry-run rejected the message as unparseable
  /// (`422 unparseable_sms` per T-P5-05).
  bool get isUnparseableSms => code == 'unparseable_sms' || statusCode == 422;

  @override
  String toString() => 'FinanceFailure($detail, code: $code)';
}

/// The finance endpoints the feature consumes.
abstract interface class FinanceGateway {
  /// `POST /api/v1/finance/capture` with an SMS source.
  Future<CaptureOutcome> captureSms({
    required String rawText,
    required String idempotencyKey,
  });

  /// `POST /api/v1/finance/capture` with a natural-language quick-add.
  Future<CaptureOutcome> captureQuickAdd({
    required String text,
    required String idempotencyKey,
  });

  /// `POST /api/v1/finance/capture/dry-run` (no writes).
  Future<DryRunPreview> captureDryRun({
    required String sourceKind,
    required String text,
  });

  /// `GET /api/v1/finance/accounts`.
  Future<List<FinanceAccount>> listAccounts();

  /// `POST /api/v1/finance/accounts`.
  Future<FinanceAccount> createAccount({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  });

  /// `PATCH /api/v1/finance/accounts/{id}`.
  Future<FinanceAccount> updateAccount({
    required String id,
    String? name,
    String? accountType,
    String? currency,
  });

  /// `DELETE /api/v1/finance/accounts/{id}`.
  Future<void> deleteAccount(String id);

  /// `POST /api/v1/finance/accounts/{id}/reconcile`.
  Future<ReconcileOutcome> reconcileAccount({
    required String id,
    required String actualBalance,
    required String idempotencyKey,
    String? note,
  });

  /// `GET /api/v1/finance/transactions`.
  Future<List<FinanceTransaction>> listTransactions();

  /// `GET /api/v1/finance/transactions` with cursor search/filter params.
  Future<TransactionPage> searchTransactions({
    String? q,
    String? cursor,
    int? limit,
    String? accountId,
    String? intentBucket,
    String? triageStatus,
    String? direction,
    String? from,
    String? to,
    String? categoryId,
  });

  /// `POST /api/v1/finance/transactions` (structured manual entry).
  Future<FinanceTransaction> createTransaction({
    required String accountId,
    required String direction,
    required String amount,
    required String currency,
    required String idempotencyKey,
    String? merchant,
    String? counterparty,
    String? intentBucket,
    String? primaryCategoryId,
    String? note,
    String? occurredAt,
  });

  /// `PATCH /api/v1/finance/transactions/{id}`.
  Future<FinanceTransaction> updateTransaction(
    String id, {
    String? intentBucket,
    String? primaryCategoryId,
    String? merchant,
    String? counterparty,
    String? note,
    String? triageStatus,
  });

  /// `DELETE /api/v1/finance/transactions/{id}`.
  Future<void> deleteTransaction(String id);

  /// `POST /api/v1/finance/triage/confirm` (bulk, max 50).
  Future<TriageBulkResult> confirmTriage(List<TriageConfirmItem> items);

  /// `POST /api/v1/finance/transfers`.
  Future<TransferOutcome> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String amount,
    required String currency,
    required String idempotencyKey,
    String? note,
    String? occurredAt,
  });

  /// `GET /api/v1/finance/recurring/alerts`.
  Future<List<RecurringBillAlert>> listRecurringAlerts();

  /// `POST /api/v1/finance/capture/dry-run` — parser preview without writes.
  Future<CaptureDryRunPreview> dryRunCapture({
    required String sourceKind,
    required String text,
  });

  /// `GET /api/v1/finance/shortcuts/templates` — template metadata.
  Future<List<ShortcutTemplate>> listShortcutTemplates();

  /// `POST /api/v1/finance/shortcuts/events` — idempotent review actions.
  Future<ShortcutEventsResult> submitShortcutEvents(
    List<ShortcutEvent> events,
  );

  /// `GET /api/v1/finance/recurring`.
  Future<List<RecurringSchedule>> listRecurring({bool? active});

  /// `POST /api/v1/finance/recurring`.
  Future<RecurringSchedule> createRecurring({
    required String title,
    required String direction,
    required String amount,
    required String currency,
    required String cadence,
    required String nextDueDate,
    String? anchorDate,
    String? accountId,
    int? alertLeadHours,
  });

  /// `PATCH /api/v1/finance/recurring/{id}`.
  Future<RecurringSchedule> updateRecurring(
    String id, {
    String? title,
    String? direction,
    String? amount,
    String? currency,
    String? cadence,
    String? anchorDate,
    String? nextDueDate,
    String? accountId,
    int? alertLeadHours,
    bool? active,
  });

  /// `DELETE /api/v1/finance/recurring/{id}`.
  Future<void> deleteRecurring(String id);

  /// `POST /api/v1/finance/recurring/{id}/pay`.
  Future<RecurringPayResult> payRecurring(
    String id, {
    required String idempotencyKey,
    String? accountId,
    String? amount,
    String? occurredAt,
    String? note,
  });

  /// `GET /api/v1/finance/summary`.
  Future<FinanceSummary?> fetchSummary({
    String? currency,
    String? month,
    int? runwayMonths,
  });
}

/// Dio-backed implementation of [FinanceGateway].
class DioFinanceGateway implements FinanceGateway {
  /// Creates the gateway over the authenticated Dio and device-id reader.
  const DioFinanceGateway(this._dio, this._deviceId);

  final Dio _dio;
  final Future<String> Function() _deviceId;

  Future<Options> _moneyOptions(String idempotencyKey) async => Options(
    headers: {
      'Idempotency-Key': idempotencyKey,
      'X-Device-Id': await _deviceId(),
    },
  );

  @override
  Future<CaptureOutcome> captureSms({
    required String rawText,
    required String idempotencyKey,
  }) => _capture(idempotencyKey, {
    'source': {'source_kind': 'sms', 'raw_text': rawText},
  });

  @override
  Future<CaptureOutcome> captureQuickAdd({
    required String text,
    required String idempotencyKey,
  }) => _capture(idempotencyKey, {
    'source': {'source_kind': 'quick_add', 'text': text},
  });

  Future<CaptureOutcome> _capture(
    String idempotencyKey,
    Map<String, Object?> body,
  ) async {
    final response = await _guard(
      () async => _dio.post<Object>(
        '/api/v1/finance/capture',
        data: body,
        options: await _moneyOptions(idempotencyKey),
      ),
    );
    final map = _asMap(response.data);
    final transaction = map['transaction'];
    if (transaction is! Map) {
      throw const FinanceFailure('capture returned no transaction');
    }
    return CaptureOutcome(
      transaction: FinanceTransaction.fromJson(
        transaction.cast<String, Object?>(),
      ),
      replayed: map['replayed'] as bool? ?? false,
    );
  }

  @override
  Future<DryRunPreview> captureDryRun({
    required String sourceKind,
    required String text,
  }) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/capture/dry-run',
        data: {
          'source': {
            'source_kind': sourceKind,
            if (sourceKind == 'sms') 'raw_text': text else 'text': text,
          },
        },
      ),
    );
    final map = _asMap(response.data);
    return DryRunPreview.fromJson(
      map,
      sourceKind: sourceKind,
      rawText: text,
    );
  }

  @override
  Future<List<FinanceAccount>> listAccounts() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/accounts'),
    );
    return [
      for (final map in _asMapList(response.data)) FinanceAccount.fromJson(map),
    ];
  }

  @override
  Future<FinanceAccount> createAccount({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  }) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/accounts',
        data: {
          'name': name,
          'account_type': accountType,
          'currency': currency,
          if (openingBalance != null && openingBalance.trim().isNotEmpty)
            'opening_balance': openingBalance.trim(),
        },
      ),
    );
    return FinanceAccount.fromJson(_asMap(response.data));
  }

  @override
  Future<FinanceAccount> updateAccount({
    required String id,
    String? name,
    String? accountType,
    String? currency,
  }) async {
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/finance/accounts/$id',
        data: {
          if (name != null) 'name': name,
          if (accountType != null) 'account_type': accountType,
          if (currency != null) 'currency': currency,
        },
      ),
    );
    return FinanceAccount.fromJson(_asMap(response.data));
  }

  @override
  Future<void> deleteAccount(String id) async {
    await _guard(() => _dio.delete<Object>('/api/v1/finance/accounts/$id'));
  }

  @override
  Future<ReconcileOutcome> reconcileAccount({
    required String id,
    required String actualBalance,
    required String idempotencyKey,
    String? note,
  }) async {
    final response = await _guard(
      () async => _dio.post<Object>(
        '/api/v1/finance/accounts/$id/reconcile',
        data: {
          'actual_balance': actualBalance,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        options: await _moneyOptions(idempotencyKey),
      ),
    );
    final map = _asMap(response.data);
    final account = map['account'];
    if (account is! Map) {
      throw const FinanceFailure('reconcile returned no account');
    }
    final adjustment = map['adjustment'];
    return ReconcileOutcome(
      account: FinanceAccount.fromJson(account.cast<String, Object?>()),
      adjustment: adjustment is Map
          ? FinanceTransaction.fromJson(adjustment.cast<String, Object?>())
          : null,
    );
  }

  @override
  Future<List<FinanceTransaction>> listTransactions() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/transactions'),
    );
    return [
      for (final map in _asMapList(response.data))
        FinanceTransaction.fromJson(map),
    ];
  }

  @override
  Future<TransactionPage> searchTransactions({
    String? q,
    String? cursor,
    int? limit,
    String? accountId,
    String? intentBucket,
    String? triageStatus,
    String? direction,
    String? from,
    String? to,
    String? categoryId,
  }) async {
    final params = <String, Object?>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (limit != null) 'limit': limit,
      if (accountId != null && accountId.isNotEmpty) 'account_id': accountId,
      if (intentBucket != null && intentBucket.isNotEmpty)
        'intent_bucket': intentBucket,
      if (triageStatus != null && triageStatus.isNotEmpty)
        'triage_status': triageStatus,
      if (direction != null && direction.isNotEmpty) 'direction': direction,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
      if (categoryId != null && categoryId.isNotEmpty)
        'category_id': categoryId,
    };
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/finance/transactions',
        queryParameters: params.isEmpty ? null : params,
      ),
    );
    final data = response.data;
    if (data is Map) {
      final map = data.cast<String, Object?>();
      final rawItems = map['items'];
      final items = rawItems is List
          ? [
              for (final item in rawItems)
                if (item is Map)
                  FinanceTransaction.fromJson(item.cast<String, Object?>()),
            ]
          : const <FinanceTransaction>[];
      final next = map['next_cursor'];
      return TransactionPage(
        items: items,
        nextCursor: next is String && next.isNotEmpty ? next : null,
      );
    }
    return TransactionPage(
      items: [
        for (final map in _asMapList(data)) FinanceTransaction.fromJson(map),
      ],
    );
  }

  @override
  Future<FinanceTransaction> createTransaction({
    required String accountId,
    required String direction,
    required String amount,
    required String currency,
    required String idempotencyKey,
    String? merchant,
    String? counterparty,
    String? intentBucket,
    String? primaryCategoryId,
    String? note,
    String? occurredAt,
  }) async {
    final response = await _guard(
      () async => _dio.post<Object>(
        '/api/v1/finance/transactions',
        data: {
          'account_id': accountId,
          'direction': direction,
          'amount': amount,
          'currency': currency,
          if (merchant != null && merchant.trim().isNotEmpty)
            'merchant': merchant.trim(),
          if (counterparty != null && counterparty.trim().isNotEmpty)
            'counterparty': counterparty.trim(),
          if (intentBucket != null && intentBucket.isNotEmpty)
            'intent_bucket': intentBucket,
          if (primaryCategoryId != null && primaryCategoryId.isNotEmpty)
            'primary_category_id': primaryCategoryId,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          if (occurredAt != null && occurredAt.isNotEmpty)
            'occurred_at': occurredAt,
        },
        options: await _moneyOptions(idempotencyKey),
      ),
    );
    return _parseTransactionEnvelope(response.data);
  }

  @override
  Future<FinanceTransaction> updateTransaction(
    String id, {
    String? intentBucket,
    String? primaryCategoryId,
    String? merchant,
    String? counterparty,
    String? note,
    String? triageStatus,
  }) async {
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/finance/transactions/$id',
        data: {
          if (intentBucket != null) 'intent_bucket': intentBucket,
          if (primaryCategoryId != null)
            'primary_category_id': primaryCategoryId,
          if (merchant != null) 'merchant': merchant,
          if (counterparty != null) 'counterparty': counterparty,
          if (note != null) 'note': note,
          if (triageStatus != null) 'triage_status': triageStatus,
        },
      ),
    );
    return _parseTransactionEnvelope(response.data);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _guard(
      () => _dio.delete<Object>('/api/v1/finance/transactions/$id'),
    );
  }

  @override
  Future<TriageBulkResult> confirmTriage(
    List<TriageConfirmItem> items,
  ) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/triage/confirm',
        data: {
          'items': [for (final item in items) item.toJson()],
        },
      ),
    );
    final map = _asMap(response.data);
    final confirmed = <FinanceTransaction>[];
    final rawConfirmed = map['confirmed'];
    if (rawConfirmed is List) {
      for (final item in rawConfirmed) {
        if (item is Map) {
          confirmed.add(
            FinanceTransaction.fromJson(item.cast<String, Object?>()),
          );
        }
      }
    }
    final failed = <TriageBulkFailure>[];
    final rawFailed = map['failed'];
    if (rawFailed is List) {
      for (final item in rawFailed) {
        if (item is Map) {
          failed.add(
            TriageBulkFailure(
              transactionId: '${item['transaction_id'] ?? item['id'] ?? ''}',
              code: '${item['code'] ?? 'invalid_request'}',
            ),
          );
        }
      }
    }
    return TriageBulkResult(confirmed: confirmed, failed: failed);
  }

  @override
  Future<TransferOutcome> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required String amount,
    required String currency,
    required String idempotencyKey,
    String? note,
    String? occurredAt,
  }) async {
    final response = await _guard(
      () async => _dio.post<Object>(
        '/api/v1/finance/transfers',
        data: {
          'from_account_id': fromAccountId,
          'to_account_id': toAccountId,
          'amount': amount,
          'currency': currency,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          if (occurredAt != null && occurredAt.isNotEmpty)
            'occurred_at': occurredAt,
        },
        options: await _moneyOptions(idempotencyKey),
      ),
    );
    final map = _asMap(response.data);
    final out = map['out'];
    final incoming = map['in'];
    if (out is! Map || incoming is! Map) {
      throw const FinanceFailure('transfer returned no pair');
    }
    return TransferOutcome(
      outTransaction: FinanceTransaction.fromJson(
        out.cast<String, Object?>(),
      ),
      inTransaction: FinanceTransaction.fromJson(
        incoming.cast<String, Object?>(),
      ),
    );
  }

  @override
  Future<List<RecurringBillAlert>> listRecurringAlerts() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/recurring/alerts'),
    );
    return [
      for (final map in _asMapList(response.data))
        RecurringBillAlert.fromJsonLoose(map),
    ];
  }

  @override
  Future<CaptureDryRunPreview> dryRunCapture({
    required String sourceKind,
    required String text,
  }) async {
    final deviceId = await _deviceId();
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/capture/dry-run',
        data: {
          'source': {
            'source_kind': sourceKind,
            if (sourceKind == 'sms') 'raw_text': text else 'text': text,
          },
        },
        // Dry-run never writes, so no Idempotency-Key is sent.
        options: Options(headers: {'X-Device-Id': deviceId}),
      ),
    );
    return CaptureDryRunPreview.fromJson(_asMap(response.data));
  }

  @override
  Future<List<ShortcutTemplate>> listShortcutTemplates() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/shortcuts/templates'),
    );
    final data = response.data;
    final List<Object?> rawList;
    if (data is List) {
      rawList = data;
    } else if (data is Map) {
      final wrapped = data['templates'] ?? data['items'] ?? data['data'];
      rawList = wrapped is List ? wrapped : const [];
    } else {
      throw const FinanceFailure('templates returned an unexpected body');
    }
    final templates = <ShortcutTemplate>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final parsed = ShortcutTemplate.tryFromJson(
        item.cast<String, Object?>(),
      );
      if (parsed != null) templates.add(parsed);
    }
    return List.unmodifiable(templates);
  }

  @override
  Future<ShortcutEventsResult> submitShortcutEvents(
    List<ShortcutEvent> events,
  ) async {
    final deviceId = await _deviceId();
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/shortcuts/events',
        data: {
          'events': [for (final event in events) event.toJson()],
        },
        options: Options(headers: {'X-Device-Id': deviceId}),
      ),
    );
    final data = response.data;
    if (data is Map) {
      return ShortcutEventsResult.fromJson(data.cast<String, Object?>());
    }
    return ShortcutEventsResult(applied: events.length);
  }

  @override
  Future<List<RecurringSchedule>> listRecurring({bool? active}) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/finance/recurring',
        queryParameters: active == null ? null : {'active': active},
      ),
    );
    return [
      for (final map in _asMapList(response.data))
        RecurringSchedule.fromJson(map),
    ];
  }

  @override
  Future<RecurringSchedule> createRecurring({
    required String title,
    required String direction,
    required String amount,
    required String currency,
    required String cadence,
    required String nextDueDate,
    String? anchorDate,
    String? accountId,
    int? alertLeadHours,
  }) async {
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/recurring',
        data: {
          'title': title,
          'direction': direction,
          'amount': amount,
          'currency': currency,
          'cadence': cadence,
          'next_due_date': nextDueDate,
          if (anchorDate != null && anchorDate.isNotEmpty)
            'anchor_date': anchorDate,
          if (accountId != null && accountId.isNotEmpty)
            'account_id': accountId,
          if (alertLeadHours != null) 'alert_lead_hours': alertLeadHours,
        },
      ),
    );
    return RecurringSchedule.fromJson(_asMap(response.data));
  }

  @override
  Future<RecurringSchedule> updateRecurring(
    String id, {
    String? title,
    String? direction,
    String? amount,
    String? currency,
    String? cadence,
    String? anchorDate,
    String? nextDueDate,
    String? accountId,
    int? alertLeadHours,
    bool? active,
  }) async {
    final response = await _guard(
      () => _dio.patch<Object>(
        '/api/v1/finance/recurring/$id',
        data: {
          if (title != null) 'title': title,
          if (direction != null) 'direction': direction,
          if (amount != null) 'amount': amount,
          if (currency != null) 'currency': currency,
          if (cadence != null) 'cadence': cadence,
          if (anchorDate != null) 'anchor_date': anchorDate,
          if (nextDueDate != null) 'next_due_date': nextDueDate,
          if (accountId != null) 'account_id': accountId,
          if (alertLeadHours != null) 'alert_lead_hours': alertLeadHours,
          if (active != null) 'active': active,
        },
      ),
    );
    return RecurringSchedule.fromJson(_asMap(response.data));
  }

  @override
  Future<void> deleteRecurring(String id) async {
    await _guard(() => _dio.delete<Object>('/api/v1/finance/recurring/$id'));
  }

  @override
  Future<RecurringPayResult> payRecurring(
    String id, {
    required String idempotencyKey,
    String? accountId,
    String? amount,
    String? occurredAt,
    String? note,
  }) async {
    final response = await _guard(
      () async => _dio.post<Object>(
        '/api/v1/finance/recurring/$id/pay',
        data: {
          if (accountId != null && accountId.isNotEmpty)
            'account_id': accountId,
          if (amount != null && amount.isNotEmpty) 'amount': amount,
          if (occurredAt != null && occurredAt.isNotEmpty)
            'occurred_at': occurredAt,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
        options: await _moneyOptions(idempotencyKey),
      ),
    );
    final map = _asMap(response.data);
    final schedule = map['schedule'];
    final transaction = map['transaction'];
    if (schedule is! Map) {
      throw const FinanceFailure('pay returned no schedule');
    }
    return RecurringPayResult(
      schedule: RecurringSchedule.fromJson(schedule.cast<String, Object?>()),
      transaction: transaction is Map
          ? FinanceTransaction.fromJson(transaction.cast<String, Object?>())
          : null,
    );
  }

  @override
  Future<FinanceSummary?> fetchSummary({
    String? currency,
    String? month,
    int? runwayMonths,
  }) async {
    final response = await _guard(
      () => _dio.get<Object>(
        '/api/v1/finance/summary',
        queryParameters: {
          if (currency != null && currency.isNotEmpty) 'currency': currency,
          if (month != null && month.isNotEmpty) 'month': month,
          if (runwayMonths != null) 'runway_months': runwayMonths,
        },
      ),
    );
    final data = response.data;
    if (data is! Map) return null;
    return FinanceSummary.fromJson(data.cast<String, Object?>());
  }

  FinanceTransaction _parseTransactionEnvelope(Object? data) {
    final map = _asMap(data);
    final nested = map['transaction'];
    if (nested is Map) {
      return FinanceTransaction.fromJson(nested.cast<String, Object?>());
    }
    return FinanceTransaction.fromJson(map);
  }

  Future<Response<Object>> _guard(
    Future<Response<Object>> Function() call,
  ) async {
    try {
      return await call();
    } on DioException catch (error) {
      final kind = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => FinanceFailureKind.offline,
        DioExceptionType.badResponse => _responseKind(error),
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => FinanceFailureKind.server,
        DioExceptionType.unknown => FinanceFailureKind.offline,
      };
      final response = error.response;
      final problem = _problem(response?.data);
      final status = response?.statusCode;
      throw FinanceFailure(
        '${error.type.name}: ${problem.detail ?? error.message ?? ''}',
        kind: kind,
        statusCode: status,
        code: problem.code ?? _errorCode(response?.data),
      );
    } on FinanceFailure {
      rethrow;
    } on Object catch (error) {
      throw FinanceFailure(
        'unexpected: $error',
        kind: FinanceFailureKind.unexpected,
      );
    }
  }

  FinanceFailureKind _responseKind(DioException error) {
    final status = error.response?.statusCode;
    if (status == 409) return FinanceFailureKind.conflict;
    return FinanceFailureKind.server;
  }

  ({String? code, String? detail}) _problem(Object? data) {
    var decoded = data;
    if (decoded is String) {
      try {
        decoded = jsonDecode(decoded);
      } on FormatException {
        return (code: null, detail: decoded is String ? decoded : null);
      }
    }
    if (decoded is Map) {
      final code = decoded['code'];
      final detail =
          decoded['detail'] ?? decoded['message'] ?? decoded['title'];
      return (
        code: code is String && code.isNotEmpty ? code : null,
        detail: detail is String ? detail : null,
      );
    }
    return (code: null, detail: null);
  }

  String? _errorCode(Object? data) {
    if (data is Map) {
      for (final key in const ['code', 'error', 'reason']) {
        final value = data[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      final detail = data['detail'];
      if (detail is Map) return _errorCode(detail);
      if (detail is String && detail.trim().isNotEmpty) {
        final trimmed = detail.trim();
        if (trimmed == 'unparseable_sms' ||
            trimmed.startsWith('unparseable_sms')) {
          return 'unparseable_sms';
        }
      }
    } else if (data is String && data.contains('unparseable_sms')) {
      return 'unparseable_sms';
    }
    return null;
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const FinanceFailure('expected a JSON object body');
  }

  List<Map<String, Object?>> _asMapList(Object? data) {
    if (data is List) {
      return [
        for (final item in data)
          if (item is Map) item.cast<String, Object?>(),
      ];
    }
    if (data is Map) {
      final items = data['items'] ?? data['data'];
      if (items is List) {
        return [
          for (final item in items)
            if (item is Map) item.cast<String, Object?>(),
        ];
      }
    }
    throw const FinanceFailure('expected a JSON array body');
  }
}

/// Application-wide finance gateway (authenticated Dio).
@Riverpod(keepAlive: true)
FinanceGateway financeGateway(Ref ref) {
  final session = ref.watch(authSessionProvider);
  return DioFinanceGateway(ref.watch(dioProvider), session.deviceId);
}
