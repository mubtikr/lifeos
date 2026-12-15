/// Finance API gateway over the authenticated Dio transport.
///
/// Mirrors the app's established gateway pattern (`AccountGateway`,
/// `DeviceGateway` in `core/api/lifeos_api.dart`): the JWT-bearing Dio carries
/// the session and rotates on 401, while the generated `api_client` DTOs own
/// the wire deserialization (`*Dto.fromJson` / `*Dto.listFromJson`, never
/// hand-edited — Doc 07 §1.10). Contract paths already carry `/api/v1`.
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'finance_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum FinanceFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The API rejected the call or returned an unusable body.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every transport/contract problem.
///
/// The UI renders its own localized error copy (Doc 01 §8-9.5: never raw
/// stack traces or HTTP codes); this type carries diagnostic detail only.
class FinanceFailure implements Exception {
  /// Creates a finance failure.
  const FinanceFailure(
    this.detail, {
    this.kind = FinanceFailureKind.server,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final FinanceFailureKind kind;

  @override
  String toString() => 'FinanceFailure($detail)';
}

/// The finance endpoints the feature consumes (TASK-204B plan §3).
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

  /// `GET /api/v1/finance/accounts`.
  Future<List<FinanceAccount>> listAccounts();

  /// `POST /api/v1/finance/accounts`.
  Future<FinanceAccount> createAccount({
    required String name,
    required String accountType,
    required String currency,
    String? openingBalance,
  });

  /// `GET /api/v1/finance/transactions`.
  Future<List<FinanceTransaction>> listTransactions();

  /// `GET /api/v1/finance/recurring/alerts`.
  Future<List<RecurringBillAlert>> listRecurringAlerts();
}

/// Dio-backed implementation of [FinanceGateway].
class DioFinanceGateway implements FinanceGateway {
  /// Creates the gateway over the authenticated Dio and device-id reader.
  const DioFinanceGateway(this._dio, this._deviceId);

  final Dio _dio;
  final Future<String> Function() _deviceId;

  @override
  Future<CaptureOutcome> captureSms({
    required String rawText,
    required String idempotencyKey,
  }) => _capture(
    idempotencyKey,
    {
      'source': {'source_kind': 'sms', 'raw_text': rawText},
    },
  );

  @override
  Future<CaptureOutcome> captureQuickAdd({
    required String text,
    required String idempotencyKey,
  }) => _capture(
    idempotencyKey,
    {
      'source': {'source_kind': 'quick_add', 'text': text},
    },
  );

  Future<CaptureOutcome> _capture(
    String idempotencyKey,
    Map<String, Object?> body,
  ) async {
    final deviceId = await _deviceId();
    final response = await _guard(
      () => _dio.post<Object>(
        '/api/v1/finance/capture',
        data: body,
        options: Options(
          headers: {
            'Idempotency-Key': idempotencyKey,
            'X-Device-Id': deviceId,
          },
        ),
      ),
    );
    final parsed = CaptureResponse.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const FinanceFailure('capture returned no body');
    }
    return CaptureOutcome(
      transaction: FinanceTransaction.fromDto(parsed.transaction),
      replayed: parsed.replayed,
    );
  }

  @override
  Future<List<FinanceAccount>> listAccounts() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/accounts'),
    );
    return [
      for (final dto in AccountDto.listFromJson(response.data))
        FinanceAccount.fromDto(dto),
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
          if (openingBalance != null) 'opening_balance': openingBalance,
        },
      ),
    );
    final parsed = AccountDto.fromJson(_asMap(response.data));
    if (parsed == null) {
      throw const FinanceFailure('account create returned no body');
    }
    return FinanceAccount.fromDto(parsed);
  }

  @override
  Future<List<FinanceTransaction>> listTransactions() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/transactions'),
    );
    return [
      for (final dto in TransactionDto.listFromJson(response.data))
        FinanceTransaction.fromDto(dto),
    ];
  }

  @override
  Future<List<RecurringBillAlert>> listRecurringAlerts() async {
    final response = await _guard(
      () => _dio.get<Object>('/api/v1/finance/recurring/alerts'),
    );
    return [
      for (final dto in RecurringAlertDto.listFromJson(response.data))
        RecurringBillAlert.fromDto(dto),
    ];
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
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => FinanceFailureKind.server,
        DioExceptionType.unknown => FinanceFailureKind.offline,
      };
      throw FinanceFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
      );
    } on Object catch (error) {
      throw FinanceFailure(
        'unexpected: $error',
        kind: FinanceFailureKind.unexpected,
      );
    }
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const FinanceFailure('expected a JSON object body');
  }
}

/// Application-wide finance gateway (authenticated Dio, TASK-204B plan D2).
@Riverpod(keepAlive: true)
FinanceGateway financeGateway(Ref ref) {
  final session = ref.watch(authSessionProvider);
  return DioFinanceGateway(ref.watch(dioProvider), session.deviceId);
}
