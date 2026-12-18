/// Parser for the OAuth return deep link (`lifeos://oauth/google-calendar`).
///
/// The backend callback can redirect the browser to this scheme (T-P4-01);
/// the client also polls `GET /connectors/google-calendar/status` on resume,
/// so either return path lands on the same connected/denied/error outcome.
/// Pure Dart so the parsing rules are unit-testable without a platform.
library;

import 'package:flutter/foundation.dart';

/// Outcome carried by a valid OAuth return deep link.
enum HorizonOAuthReturnStatus {
  /// The backend stored the credentials; poll status/watch for connected.
  connected,

  /// The user declined consent (`access_denied`).
  denied,

  /// Any other structured failure code.
  error,
}

/// A parsed `lifeos://oauth/google-calendar` return link.
@immutable
class HorizonOAuthReturnLink {
  /// Creates a parsed deep link.
  const HorizonOAuthReturnLink({
    required this.status,
    this.errorCode,
  });

  /// Custom URL scheme registered on iOS, Android and macOS.
  static const scheme = 'lifeos';

  /// Parses [uri], returning null when it is not a Google Calendar OAuth
  /// return link. Tolerant of `status=connected|success|ok|denied|error` and
  /// `error=<structured code>` (plus `access_denied` / `server_error`).
  static HorizonOAuthReturnLink? tryParse(Uri uri) {
    if (uri.scheme.toLowerCase() != scheme) return null;
    final host = uri.host.toLowerCase();
    final segments = uri.pathSegments
        .map((segment) => segment.toLowerCase())
        .where((segment) => segment.isNotEmpty)
        .toList();
    final isGoogleCalendar =
        (host == 'oauth' &&
            segments.isNotEmpty &&
            segments.first == 'google-calendar') ||
        host == 'google-calendar';
    if (!isGoogleCalendar) return null;

    final query = uri.queryParameters;
    final rawStatus = (query['status'] ?? '').trim().toLowerCase();
    final errorCode = _normalizeError(query['error']);
    if (rawStatus == 'connected' ||
        rawStatus == 'success' ||
        rawStatus == 'ok') {
      return const HorizonOAuthReturnLink(
        status: HorizonOAuthReturnStatus.connected,
      );
    }
    if (rawStatus == 'denied' || errorCode == 'access_denied') {
      return HorizonOAuthReturnLink(
        status: HorizonOAuthReturnStatus.denied,
        errorCode: errorCode ?? 'access_denied',
      );
    }
    if (rawStatus == 'error' || errorCode != null) {
      return HorizonOAuthReturnLink(
        status: HorizonOAuthReturnStatus.error,
        errorCode: errorCode ?? 'unknown',
      );
    }
    return null;
  }

  /// Parsed outcome.
  final HorizonOAuthReturnStatus status;

  /// Structured backend error code when [status] is not connected.
  final String? errorCode;

  static const _knownCodes = {
    'access_denied',
    'invalid_state',
    'state_expired',
    'config_missing',
    'oauth_exchange_failed',
  };

  static String? _normalizeError(String? raw) {
    final value = raw?.trim().toLowerCase();
    if (value == null || value.isEmpty) return null;
    if (_knownCodes.contains(value)) return value;
    if (value == 'server_error' ||
        value == 'temporarily_unavailable' ||
        value == 'exchange_failed') {
      return 'oauth_exchange_failed';
    }
    return 'unknown';
  }
}
