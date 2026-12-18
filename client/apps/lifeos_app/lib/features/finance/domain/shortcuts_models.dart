/// Shortcuts wizard domain models (T-P5-05 contracts, T-P5-07, T-W2-04).
///
/// The backend metadata and event endpoints are parsed tolerantly: the wizard
/// falls back to the bundled template catalog when the API is unavailable or
/// omits a source, so the setup steps never render without sender IDs.
library;

import 'dart:convert';

import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';

/// Metadata for one Shortcuts template (`GET /finance/shortcuts/templates`).
class ShortcutTemplate {
  /// Creates a template descriptor.
  const ShortcutTemplate({
    required this.type,
    required this.displayNameEn,
    required this.displayNameAr,
    this.senderIds = const [],
    this.triggerKeywordsEn = const [],
    this.triggerKeywordsAr = const [],
    this.installUrl,
  });

  /// Parses a template payload; returns null when [json] has no usable type.
  static ShortcutTemplate? tryFromJson(Map<String, Object?> json) {
    final nested = json['template'];
    if (nested is Map) {
      return tryFromJson(nested.cast<String, Object?>());
    }
    final type = _asString(json['type']) ?? _asString(json['template_type']);
    if (type == null || type.isEmpty) return null;
    final nameEn = _asString(json['display_name_en']) ?? _humanize(type);
    final nameAr = _asString(json['display_name_ar']) ?? nameEn;
    return ShortcutTemplate(
      type: type,
      displayNameEn: nameEn,
      displayNameAr: nameAr,
      senderIds: _stringList(json['sender_ids']),
      triggerKeywordsEn: _stringList(
        json['trigger_keywords_en'] ?? json['trigger_keywords'],
      ),
      triggerKeywordsAr: _stringList(json['trigger_keywords_ar']),
      installUrl: _asString(json['install_url']),
    );
  }

  /// Source type id (`apple_pay` is instructions-only and never a template).
  final String type;

  /// English display name.
  final String displayNameEn;

  /// Arabic display name.
  final String displayNameAr;

  /// Sender IDs the iOS automation filter should match.
  final List<String> senderIds;

  /// English trigger keywords shown in the wizard.
  final List<String> triggerKeywordsEn;

  /// Arabic trigger keywords shown in the wizard.
  final List<String> triggerKeywordsAr;

  /// Optional hosted install artifact URL from the API.
  final String? installUrl;

  /// Localized display name with a caller-supplied fallback.
  String localizedName({required bool arabic, required String fallback}) {
    final value = arabic ? displayNameAr : displayNameEn;
    return value.trim().isEmpty ? fallback : value;
  }

  /// Cache form.
  Map<String, Object?> toJson() => {
    'type': type,
    'display_name_en': displayNameEn,
    'display_name_ar': displayNameAr,
    'sender_ids': senderIds,
    'trigger_keywords_en': triggerKeywordsEn,
    'trigger_keywords_ar': triggerKeywordsAr,
    if (installUrl != null) 'install_url': installUrl,
  };
}

/// Bundled fallback catalog mirroring `ios/FinanceIntents/Templates/*.json`.
///
/// Used before the metadata endpoint answers (and when it fails) so the wizard
/// always has honest sender IDs and trigger keywords available.
const List<ShortcutTemplate> builtInShortcutTemplates = [
  ShortcutTemplate(
    type: 'banque_misr',
    displayNameEn: 'Banque Misr',
    displayNameAr: 'بنك مصر',
    senderIds: ['BanqueMisr', 'BMisr'],
    triggerKeywordsEn: ['debited', 'credited', 'card', 'available balance'],
    triggerKeywordsAr: ['تم خصم', 'تم ايداع', 'بطاقتك', 'الرصيد المتاح'],
  ),
  ShortcutTemplate(
    type: 'cib',
    displayNameEn: 'CIB',
    displayNameAr: 'CIB',
    senderIds: ['CIB', 'CIBEgypt'],
    triggerKeywordsEn: ['debited', 'credited', 'card', 'available balance'],
    triggerKeywordsAr: ['تم خصم', 'تم ايداع', 'بطاقتك', 'الرصيد المتاح'],
  ),
  ShortcutTemplate(
    type: 'nbe',
    displayNameEn: 'NBE',
    displayNameAr: 'البنك الأهلي المصري',
    senderIds: ['NBE', 'NBEgypt'],
    triggerKeywordsEn: ['debited', 'credited', 'card', 'available balance'],
    triggerKeywordsAr: ['تم خصم', 'تم ايداع', 'بطاقتك', 'الرصيد المتاح'],
  ),
  ShortcutTemplate(
    type: 'qnb',
    displayNameEn: 'QNB Alahli',
    displayNameAr: 'بنك QNB الأهلي',
    senderIds: ['QNB', 'QNBAhli', 'QNBAlahli'],
    triggerKeywordsEn: ['QNB', 'debited', 'credited', 'purchase', 'withdrawal'],
    triggerKeywordsAr: ['QNB', 'بنك QNB', 'تم خصم', 'تم سحب', 'شراء'],
  ),
  ShortcutTemplate(
    type: 'instapay',
    displayNameEn: 'InstaPay',
    displayNameAr: 'إنستاباي',
    senderIds: ['InstaPay'],
    triggerKeywordsEn: ['InstaPay', 'transferred', 'Ref'],
    triggerKeywordsAr: ['انستاباي', 'تم تحويل', 'تم ايداع', 'مبلغ'],
  ),
  ShortcutTemplate(
    type: 'vodafone_cash',
    displayNameEn: 'Vodafone Cash',
    displayNameAr: 'فودافون كاش',
    senderIds: ['VodafoneCash', 'VF-Cash'],
    triggerKeywordsEn: ['Vodafone Cash', 'balance'],
    triggerKeywordsAr: ['فودافون كاش', 'تم تحويل', 'تم ايداع', 'رصيدك الحالي'],
  ),
];

/// Finds a bundled template by [type], or null when unknown.
ShortcutTemplate? builtInShortcutTemplate(String type) {
  for (final template in builtInShortcutTemplates) {
    if (template.type == type) return template;
  }
  return null;
}

/// The no-write parser preview from `POST /finance/capture/dry-run`.
class CaptureDryRunPreview {
  /// Creates a preview record.
  const CaptureDryRunPreview({
    this.direction,
    this.amount,
    this.currency,
    this.merchant,
    this.counterparty,
    this.intentBucket,
    this.triageStatus,
    this.accountId,
    this.accountName,
    this.institution,
    this.parseErrors = const [],
    this.confidence,
  });

  /// Tolerant parser for the dry-run response envelope.
  factory CaptureDryRunPreview.fromJson(Map<String, Object?> json) {
    final nested = json['preview'] ?? json['result'] ?? json['dry_run'];
    final Map<String, Object?> map;
    if (nested is Map) {
      map = nested.cast<String, Object?>();
    } else {
      map = json;
    }
    final amountRaw = map['amount'];
    final amount = switch (amountRaw) {
      String raw => ExactDecimal.tryParse(raw),
      num raw => ExactDecimal.tryParse(raw.toString()),
      _ => null,
    };
    final errors = <String>[];
    final rawErrors = map['parse_errors'] ?? map['errors'];
    if (rawErrors is List) {
      for (final item in rawErrors) {
        final message = switch (item) {
          String value => value.trim(),
          Map<Object?, Object?> value =>
            _asString(value['reason']) ??
                _asString(value['message']) ??
                _asString(value['detail']) ??
                _asString(value['code']) ??
                'error',
          null => '',
          _ => item.toString(),
        };
        if (message.isNotEmpty) errors.add(message);
      }
    }
    final triageWire = _asString(map['triage_status']);
    final confidenceRaw = map['account_confidence'] ?? map['confidence'];
    final confidence = switch (confidenceRaw) {
      num value => value.toDouble(),
      String value => double.tryParse(value),
      _ => null,
    };
    return CaptureDryRunPreview(
      direction: _asString(map['direction']),
      amount: amount,
      currency: _asString(map['currency']),
      merchant: _asString(map['merchant']),
      counterparty: _asString(map['counterparty']),
      intentBucket: IntentBucket.fromWire(_asString(map['intent_bucket'])),
      triageStatus: triageWire == null
          ? null
          : TriageStatus.fromWire(triageWire),
      accountId: _asString(map['account_id']),
      accountName:
          _asString(map['account_name']) ?? _asString(map['wallet_name']),
      institution: _asString(map['institution']),
      parseErrors: List.unmodifiable(errors),
      confidence: confidence,
    );
  }

  /// `debit` or `credit`.
  final String? direction;

  /// Parsed amount, when the parser understood one.
  final ExactDecimal? amount;

  /// ISO-4217 code.
  final String? currency;

  /// Merchant name, when detected.
  final String? merchant;

  /// InstaPay handle / wallet phone number, when detected.
  final String? counterparty;

  /// Predicted intent bucket, if any.
  final IntentBucket? intentBucket;

  /// Triage lifecycle the real capture would receive.
  final TriageStatus? triageStatus;

  /// Guessed wallet account id, if matched.
  final String? accountId;

  /// Guessed wallet name supplied by the API, if any.
  final String? accountName;

  /// Detected institution wire value or name.
  final String? institution;

  /// Parser errors reported by the dry-run.
  final List<String> parseErrors;

  /// Account guess confidence from the API, when supplied.
  final double? confidence;

  /// True when the message could not be parsed into a usable transaction.
  bool get hasErrors => parseErrors.isNotEmpty;

  /// Whether the preview would still need a category confirmation.
  bool get needsCategory => intentBucket == null;

  /// Returns a copy with a resolved wallet display name.
  CaptureDryRunPreview withAccountName(String? name) => CaptureDryRunPreview(
    direction: direction,
    amount: amount,
    currency: currency,
    merchant: merchant,
    counterparty: counterparty,
    intentBucket: intentBucket,
    triageStatus: triageStatus,
    accountId: accountId,
    accountName: name ?? accountName,
    institution: institution,
    parseErrors: parseErrors,
    confidence: confidence,
  );
}

/// One queued review action to send to `POST /finance/shortcuts/events`.
class ShortcutEvent {
  /// Creates a review action event.
  const ShortcutEvent({
    required this.clientEventId,
    required this.type,
    required this.action,
    required this.transactionId,
    required this.occurredAtIso,
  });

  /// Tolerant decoder for the native queue record JSON string.
  ///
  /// Capture records are ignored; review actions without an id receive a
  /// deterministic `native-…` client event id so retries stay idempotent.
  static ShortcutEvent? tryParseRecord(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    return tryFromJson(decoded.cast<String, Object?>());
  }

  /// Tolerant decoder for a map form (outbox cache or native record).
  static ShortcutEvent? tryFromJson(Map<String, Object?> json) {
    final type = _asString(json['type']);
    if (type != 'review_action') return null;
    final action = _asString(json['action'])?.toLowerCase();
    if (action != 'confirm' && action != 'edit') return null;
    final transactionId = _asString(json['transaction_id']);
    if (transactionId == null) return null;
    final occurredAt = _asString(json['occurred_at_iso']);
    if (occurredAt == null) return null;
    final id =
        _asString(json['client_event_id']) ??
        _asString(json['event_id']) ??
        _asString(json['id']) ??
        'native-$action-$transactionId-$occurredAt';
    return ShortcutEvent(
      clientEventId: id,
      type: 'review_action',
      action: action!,
      transactionId: transactionId,
      occurredAtIso: occurredAt,
    );
  }

  /// Idempotency key sent as `client_event_id`.
  final String clientEventId;

  /// Always `review_action`.
  final String type;

  /// `confirm` or `edit`.
  final String action;

  /// Target ledger transaction id.
  final String transactionId;

  /// When the action happened (RFC 3339).
  final String occurredAtIso;

  /// Wire/cache form.
  Map<String, Object?> toJson() => {
    'client_event_id': clientEventId,
    'type': type,
    'action': action,
    'transaction_id': transactionId,
    'occurred_at_iso': occurredAtIso,
  };
}

/// Response of `POST /finance/shortcuts/events`.
class ShortcutEventsResult {
  /// Creates an applied/skipped summary.
  const ShortcutEventsResult({this.applied = 0, this.skipped = 0});

  /// Tolerant parser for `{applied, skipped}`.
  factory ShortcutEventsResult.fromJson(Map<String, Object?> json) {
    final applied = _count(json['applied']);
    final skipped = _count(json['skipped']);
    return ShortcutEventsResult(applied: applied, skipped: skipped);
  }

  /// Empty result.
  static const ShortcutEventsResult empty = ShortcutEventsResult();

  /// Events applied by the server.
  final int applied;

  /// Events skipped as duplicates or non-applicable.
  final int skipped;

  static int _count(Object? raw) => switch (raw) {
    num value => value.toInt(),
    List<Object?> value => value.length,
    String value => int.tryParse(value) ?? 0,
    _ => 0,
  };
}

String? _asString(Object? raw) {
  if (raw is String) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

List<String> _stringList(Object? raw) {
  if (raw is! List) return const [];
  final values = <String>[];
  for (final item in raw) {
    final value = _asString(item);
    if (value != null) values.add(value);
  }
  return values;
}

String _humanize(String wire) {
  final cleaned = wire.replaceAll('_', ' ').trim();
  if (cleaned.isEmpty) return wire;
  return cleaned
      .split(RegExp(r'\s+'))
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
}
