import 'dart:convert';

/// The QR payload the Mac renders and the phone scans (TASK-010).
///
/// Compact JSON: `{v, base_url, sid, code, exp, name}` — the server base URL
/// hint (wrong-server detection), session id, one-time 6-digit code, expiry
/// (epoch seconds) and the Mac's device name shown on the confirm sheet.
class PairingQrPayload {
  /// Creates a parsed payload.
  const PairingQrPayload({
    required this.baseUrl,
    required this.sessionId,
    required this.code,
    required this.expiresAt,
    required this.deviceName,
  });

  /// Server origin hint the Mac used to start the session.
  final String baseUrl;

  /// Pairing session id.
  final String sessionId;

  /// Single-use six-digit code.
  final String code;

  /// Expiry instant derived from the `exp` epoch seconds.
  final DateTime expiresAt;

  /// Mac display name for the anti-phishing confirm sheet.
  final String deviceName;

  /// Builds the string the Mac encodes in its QR.
  static String encode({
    required String baseUrl,
    required String sessionId,
    required String code,
    required DateTime expiresAt,
    required String deviceName,
  }) => jsonEncode({
    'v': 1,
    'base_url': baseUrl,
    'sid': sessionId,
    'code': code,
    'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
    'name': deviceName,
  });

  /// Parses a scanned QR string; null when it is not a pairing payload.
  static PairingQrPayload? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['v'] != 1) return null;
      final baseUrl = decoded['base_url'];
      final sessionId = decoded['sid'];
      final code = decoded['code'];
      final exp = decoded['exp'];
      final name = decoded['name'];
      if (baseUrl is! String ||
          sessionId is! String ||
          code is! String ||
          exp is! int ||
          name is! String ||
          sessionId.isEmpty ||
          code.isEmpty) {
        return null;
      }
      return PairingQrPayload(
        baseUrl: baseUrl,
        sessionId: sessionId,
        code: code,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true),
        deviceName: name,
      );
    } on Object {
      return null;
    }
  }

  /// True when this payload was signed for the server this phone talks to.
  bool matchesServer(String configuredBaseUrl) =>
      _normalize(baseUrl) == _normalize(configuredBaseUrl);

  /// True once the session lifetime has elapsed.
  bool isExpired(DateTime now) => !expiresAt.isAfter(now.toUtc());

  static String _normalize(String value) {
    var trimmed = value.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed.toLowerCase();
  }
}
