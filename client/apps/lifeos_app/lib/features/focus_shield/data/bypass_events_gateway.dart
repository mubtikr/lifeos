/// HTTP gateway for `POST /api/v1/laser/bypass-events` (T-API-04, T-W4-03).
///
/// Reuses the shared calm failure union from the Time & Focus gateway so a
/// failed upload never throws raw transport errors into the UI.
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';

/// Uploads one queued bypass event idempotently.
// ignore: one_member_abstracts
abstract interface class BypassEventsGateway {
  /// `POST /api/v1/laser/bypass-events` with the entry's stable
  /// `clientEventId` as the idempotency key and body id.
  Future<void> send(BypassOutboxEntry entry);
}

/// Dio implementation over the authenticated API client.
class DioBypassEventsGateway implements BypassEventsGateway {
  /// Creates the gateway.
  const DioBypassEventsGateway(this._dio);

  final Dio _dio;

  static const _path = '/api/v1/laser/bypass-events';

  @override
  Future<void> send(BypassOutboxEntry entry) async {
    try {
      await _dio.post<Object>(
        _path,
        data: <String, Object?>{
          'client_event_id': entry.eventId,
          'channel': entry.channel,
          'reason': entry.reason,
          'occurred_at': entry.occurredAt.toUtc().toIso8601String(),
          if (entry.statement != null && entry.statement!.trim().isNotEmpty)
            'statement': entry.statement!.trim(),
        },
        options: Options(headers: {'Idempotency-Key': entry.eventId}),
      );
    } on DioException catch (error) {
      final response = error.response;
      if (response != null) {
        throw GatewayServer(response.statusCode);
      }
      throw const GatewayNetwork();
    } on GatewayFailure {
      rethrow;
    } on Object {
      throw const GatewayUnknown();
    }
  }
}

/// Application-wide bypass events gateway.
final bypassEventsGatewayProvider = Provider<BypassEventsGateway>(
  (ref) => DioBypassEventsGateway(ref.watch(dioProvider)),
);
