/// Structured server-problem parsing and localization.
///
/// The backend serializes RFC 7807 `ProblemDetails` as
/// `{type, title, status, detail, instance, code, latest?, fields?}`. UI code
/// must render localized copy from stable `code` and structured `fields`
/// instead of showing raw English `detail` (see `docs/ARABIC_STYLE_GUIDE.md`
/// §7). This parser tolerates legacy envelopes (no `fields`) and preserves
/// the TASK-007 verbatim-detail fallback for `invalid_request` responses that
/// have no structured fields yet.
library;

import 'dart:convert';

import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A tolerant view of one server RFC 7807 problem envelope.
@immutable
class ServerProblem {
  /// Creates a parsed server problem.
  const ServerProblem({
    this.type,
    this.title,
    this.status,
    this.detail,
    this.instance,
    this.code,
    this.fields = const <String, Object?>{},
  });

  /// Problem type URI.
  final String? type;

  /// Short English problem title.
  final String? title;

  /// HTTP status embedded in the body.
  final int? status;

  /// Legacy human-readable English detail.
  final String? detail;

  /// Request instance path.
  final String? instance;

  /// Stable machine-readable code (e.g. `invalid_request`, `over_constraint`).
  final String? code;

  /// Structured field errors or values, flattened from `fields`,
  /// `extensions.fields` or `errors`.
  final Map<String, Object?> fields;

  /// Parses a JSON string body, returning null when it is not a problem map.
  static ServerProblem? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return fromMap(jsonDecode(raw));
    } on Object {
      // A truncated/non-JSON body must never break error surfacing.
      return null;
    }
  }

  /// Parses a decoded response body (map or JSON string).
  static ServerProblem? fromResponseData(Object? data) {
    if (data is Map) return fromMap(data);
    if (data is String) return tryParse(data);
    return null;
  }

  /// Parses a decoded problem map, tolerating non-string keys.
  static ServerProblem? fromMap(Object? data) {
    if (data is! Map) return null;
    final map = <String, Object?>{
      for (final entry in data.entries) entry.key.toString(): entry.value,
    };
    final rawFields = _extractFields(map);
    return ServerProblem(
      type: _asString(map['type']),
      title: _asString(map['title']),
      status: _asInt(map['status']),
      detail: _asString(map['detail']),
      instance: _asString(map['instance']),
      code: _asString(map['code']),
      fields: rawFields,
    );
  }

  static Map<String, Object?> _extractFields(Map<String, Object?> map) {
    final direct = _fieldsMap(map);
    if (direct != null && direct.isNotEmpty) return direct;
    for (final key in const ['extensions', 'error', 'latest']) {
      final nested = map[key];
      if (nested is Map) {
        final nestedFields = _fieldsMap(<String, Object?>{
          for (final entry in nested.entries) entry.key.toString(): entry.value,
        });
        if (nestedFields != null && nestedFields.isNotEmpty) {
          return nestedFields;
        }
      }
    }
    return const <String, Object?>{};
  }

  static Map<String, Object?>? _fieldsMap(Map<String, Object?> map) {
    for (final key in const ['fields', 'invalid_fields', 'errors']) {
      final raw = map[key];
      if (raw is Map) {
        return <String, Object?>{
          for (final entry in raw.entries) entry.key.toString(): entry.value,
        };
      }
    }
    return null;
  }

  static String? _asString(Object? value) => value is String ? value : null;

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

/// Localizes a [ServerProblem] using stable codes and structured fields.
///
/// [fallback] is used when the problem has no recognized code/fields; pass a
/// screen-specific calm fallback (e.g. `authWrongCredentials`). Legacy
/// `invalid_request` details without structured fields are still returned
/// verbatim to preserve TASK-007 behavior until backend tasks T-API-01/03/04
/// ship structured fields.
String localizedProblemMessage(
  AppLocalizations l10n,
  ServerProblem? problem, {
  String? fallback,
}) {
  final code = problem?.code;
  final fields = problem?.fields ?? const <String, Object?>{};
  final detail = problem?.detail;

  final fieldMessage = _fieldMessage(l10n, fields);
  if (fieldMessage != null) return fieldMessage;

  final codeMessage = _codeMessage(l10n, code);
  if (codeMessage != null) return codeMessage;

  if (code == 'invalid_request' || code == null) {
    if (fields.isEmpty && detail != null && detail.isNotEmpty) {
      return detail;
    }
    return fallback ?? l10n.serverErrorInvalidRequest;
  }
  if (detail != null && detail.isNotEmpty) return detail;
  return fallback ?? l10n.serverErrorGeneric;
}

String? _codeMessage(AppLocalizations l10n, String? code) => switch (code) {
  'invalid_credentials' => l10n.authWrongCredentials,
  'email_taken' => l10n.authEmailTaken,
  'rate_limited' => l10n.authRateLimited,
  'invalid_token' || 'token_expired' || 'token_reuse' => l10n.authInvalidCode,
  _ => null,
};

String? _fieldMessage(
  AppLocalizations l10n,
  Map<String, Object?> fields,
) {
  if (fields.isEmpty) return null;
  final directField = fields['field'];
  final directReason = fields['reason'] ?? fields['error'] ?? fields['code'];
  if (directField is String && directReason is String) {
    final message = _reasonMessage(l10n, directField, directReason);
    if (message != null) return message;
  }
  for (final entry in fields.entries) {
    final value = entry.value;
    if (value is String) {
      final message = _reasonMessage(l10n, entry.key, value);
      if (message != null) return message;
    } else if (value is Map) {
      final reason = value['reason'] ?? value['error'] ?? value['code'];
      if (reason is String) {
        final message = _reasonMessage(l10n, entry.key, reason);
        if (message != null) return message;
      }
    }
  }
  return null;
}

String? _reasonMessage(
  AppLocalizations l10n,
  String field,
  String reason,
) {
  final f = field.toLowerCase().trim();
  final r = reason.toLowerCase().trim();
  if (r == 'invalid_email' || r == 'email_invalid') {
    return l10n.authEmailInvalid;
  }
  if (f == 'email' && (r == 'invalid' || r == 'invalid_format')) {
    return l10n.authEmailInvalid;
  }
  if (f == 'password' || f == 'new_password') {
    if (const {
      'too_short',
      'password_too_short',
      'invalid',
      'invalid_password',
      'too_long',
      'password_too_long',
    }.contains(r)) {
      return l10n.authPasswordShort;
    }
  }
  if (f == 'code' || f == 'reset_code' || f == 'token') {
    if (const {
      'invalid',
      'expired',
      'invalid_code',
      'code_expired',
    }.contains(r)) {
      return l10n.authInvalidCode;
    }
  }
  if (const {'email_taken', 'already_taken', 'already_exists'}.contains(r)) {
    return l10n.authEmailTaken;
  }
  if (r == 'rate_limited') return l10n.authRateLimited;
  if (r == 'password_too_short' || r == 'too_short') {
    return l10n.authPasswordShort;
  }
  return null;
}
