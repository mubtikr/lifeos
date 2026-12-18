/// Finance domain records mapped from the API wire shapes, plus their
/// offline-cache JSON forms (T-P5-01..06 contracts, tolerant to absent fields).
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';

ExactDecimal? _decimalOf(Object? value) {
  if (value == null) return null;
  if (value is ExactDecimal) return value;
  if (value is String) return ExactDecimal.tryParse(value);
  if (value is int) return ExactDecimal.tryParse('$value');
  if (value is num) return ExactDecimal.tryParse('$value');
  return null;
}

DateTime _dateOf(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value)?.toUtc() ?? DateTime.utc(1970);
  }
  return DateTime.utc(1970);
}

String? _stringOf(Object? value) {
  if (value is String) return value;
  if (value is num || value is bool) return '$value';
  return null;
}

int? _percentOf(Object? value) {
  if (value is int) return value <= 1 ? value * 100 : value;
  if (value is num) {
    final scaled = value <= 1 ? value * 100 : value;
    return scaled.round();
  }
  return null;
}

/// A multi-wallet account row (`GET /api/v1/finance/accounts`).
class FinanceAccount {
  /// Creates a wallet card model.
  const FinanceAccount({
    required this.id,
    required this.name,
    required this.accountType,
    required this.currency,
    required this.balance,
  });

  /// Maps the wire DTO into the domain model.
  factory FinanceAccount.fromDto(AccountDto dto) => FinanceAccount(
    id: dto.id,
    name: dto.name,
    accountType: dto.accountType,
    currency: dto.currency,
    balance: ExactDecimal.tryParse(dto.balance) ?? ExactDecimal.zero,
  );

  /// Rehydrates a cached or wire row (tolerant to extra/missing fields).
  factory FinanceAccount.fromJson(Map<String, Object?> json) => FinanceAccount(
    id: _stringOf(json['id']) ?? '',
    name: _stringOf(json['name']) ?? '',
    accountType: _stringOf(json['account_type']) ?? 'wallet',
    currency: _stringOf(json['currency']) ?? 'EGP',
    balance: _decimalOf(json['balance']) ?? ExactDecimal.zero,
  );

  /// Primary key.
  final String id;

  /// Display name.
  final String name;

  /// `cash | bank | credit_card | wallet | investment | business`.
  final String accountType;

  /// ISO-4217 code.
  final String currency;

  /// Exact decimal balance.
  final ExactDecimal balance;

  /// Cash-like balances count towards runway reserves (Doc 03 §4.4-10).
  bool get isLiquid => const {
    'cash',
    'bank',
    'wallet',
    'business',
  }.contains(accountType);

  /// True for credit-card liabilities.
  bool get isLiability => accountType == 'credit_card';

  /// Returns a copy with selected fields replaced.
  FinanceAccount copyWith({
    String? name,
    String? accountType,
    String? currency,
    ExactDecimal? balance,
  }) => FinanceAccount(
    id: id,
    name: name ?? this.name,
    accountType: accountType ?? this.accountType,
    currency: currency ?? this.currency,
    balance: balance ?? this.balance,
  );

  /// Cache form.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'account_type': accountType,
    'currency': currency,
    'balance': balance.toStorageString(),
  };
}

/// A ledger transaction row (`GET /api/v1/finance/transactions` or capture).
class FinanceTransaction {
  /// Creates a ledger transaction.
  const FinanceTransaction({
    required this.id,
    required this.accountId,
    required this.direction,
    required this.amount,
    required this.currency,
    required this.createdAt,
    required this.triageStatus,
    this.counterparty,
    this.merchant,
    this.intentBucket,
    this.egpEquivalent,
    this.transferPairId,
    this.impulseFlagged = false,
    this.note,
    this.confirmedBucket,
    this.accountName,
    this.primaryCategoryId,
    this.updatedAt,
    this.sourceKind,
    this.rawText,
    this.confidencePercent,
  });

  /// Maps the generated DTO into the domain model.
  factory FinanceTransaction.fromDto(TransactionDto dto) => FinanceTransaction(
    id: dto.id,
    accountId: dto.accountId,
    direction: dto.direction,
    amount: ExactDecimal.tryParse(dto.amount) ?? ExactDecimal.zero,
    currency: dto.currency,
    createdAt: DateTime.tryParse(dto.createdAt)?.toUtc() ?? DateTime.utc(1970),
    triageStatus: TriageStatus.fromWire(dto.triageStatus),
    counterparty: dto.counterparty,
    merchant: dto.merchant,
    intentBucket: IntentBucket.fromWire(dto.intentBucket),
    egpEquivalent: ExactDecimal.tryParse(dto.egpEquivalent),
    transferPairId: dto.transferPairId,
  );

  /// Rehydrates a cached or wire row (local confirm fields included, tolerant
  /// to absent new-contract fields such as `impulse_flag` / `account_name`).
  factory FinanceTransaction.fromJson(Map<String, Object?> json) {
    final source = json['source'];
    final sourceKind =
        _stringOf(json['source_kind']) ??
        (source is Map ? _stringOf(source['source_kind']) : _stringOf(source));
    final rawText =
        _stringOf(json['raw_text']) ??
        _stringOf(json['raw_source']) ??
        (source is Map
            ? _stringOf(source['raw_text'] ?? source['text'])
            : null);
    return FinanceTransaction(
      id: _stringOf(json['id']) ?? '',
      accountId: _stringOf(json['account_id']) ?? '',
      direction: _stringOf(json['direction']) ?? 'debit',
      amount: _decimalOf(json['amount']) ?? ExactDecimal.zero,
      currency: _stringOf(json['currency']) ?? 'EGP',
      createdAt: _dateOf(json['created_at']),
      triageStatus: TriageStatus.fromWire(_stringOf(json['triage_status'])),
      counterparty: _stringOf(json['counterparty']),
      merchant: _stringOf(json['merchant']),
      intentBucket: IntentBucket.fromWire(_stringOf(json['intent_bucket'])),
      egpEquivalent: _decimalOf(json['egp_equivalent']),
      transferPairId: _stringOf(json['transfer_pair_id']),
      impulseFlagged:
          (json['impulse_flag'] as bool?) ??
          (json['impulse_flagged'] as bool?) ??
          false,
      note: _stringOf(json['note']),
      confirmedBucket: IntentBucket.fromWire(
        _stringOf(json['confirmed_bucket']),
      ),
      accountName: _stringOf(json['account_name']),
      primaryCategoryId: _stringOf(json['primary_category_id']),
      updatedAt: json['updated_at'] == null
          ? null
          : _dateOf(json['updated_at']),
      sourceKind: sourceKind,
      rawText: rawText,
      confidencePercent: _percentOf(json['confidence']),
    );
  }

  /// Primary key.
  final String id;

  /// Owning wallet account id.
  final String accountId;

  /// `debit` or `credit`.
  final String direction;

  /// Exact decimal amount in [currency].
  final ExactDecimal amount;

  /// ISO-4217 code.
  final String currency;

  /// RFC 3339 capture timestamp (UTC).
  final DateTime createdAt;

  /// Current triage lifecycle.
  final TriageStatus triageStatus;

  /// InstaPay handle or wallet phone number.
  final String? counterparty;

  /// Merchant display name.
  final String? merchant;

  /// Predicted / assigned intent bucket.
  final IntentBucket? intentBucket;

  /// Exact EGP equivalent when supplied through an FX rate.
  final ExactDecimal? egpEquivalent;

  /// Linked leg when this row is part of a paired transfer.
  final String? transferPairId;

  /// Impulse circuit-breaker flag from the server (`impulse_flag`).
  final bool impulseFlagged;

  /// Optional one-line user note from the triage confirm.
  final String? note;

  /// Bucket confirmed in the triage sheet (local overlay until a refetch).
  final IntentBucket? confirmedBucket;

  /// Server-resolved account name when present (`account_name`).
  final String? accountName;

  /// Primary category id when the backend supplies it.
  final String? primaryCategoryId;

  /// Last server update instant when present.
  final DateTime? updatedAt;

  /// Capture source kind (`sms`, `quick_add`, `manual`) when present.
  final String? sourceKind;

  /// Original SMS / capture text when present.
  final String? rawText;

  /// Parser confidence percentage (0–100) when present.
  final int? confidencePercent;

  /// True for outflows.
  bool get isDebit => direction == 'debit';

  /// True for inflows.
  bool get isCredit => direction == 'credit';

  /// True when this row is waiting for the user's category.
  bool get needsReview => triageStatus == TriageStatus.pendingReview;

  /// The merchant or counterparty shown on cards, if either exists.
  String? get displayParty {
    final m = merchant?.trim();
    if (m != null && m.isNotEmpty) return m;
    final c = counterparty?.trim();
    if (c != null && c.isNotEmpty) return c;
    return null;
  }

  /// EGP value used by the default-currency analytics helpers.
  ExactDecimal get egpValue {
    if (currency == 'EGP') return amount;
    return egpEquivalent ?? ExactDecimal.zero;
  }

  /// Exact value for analytics in [currency].
  ///
  /// Only rows denominated in [currency] (or carrying an explicit equivalent)
  /// count — currencies are never summed blindly.
  ExactDecimal? valueIn(String currency) {
    if (this.currency == currency) return amount;
    if (currency == 'EGP') return egpEquivalent;
    return null;
  }

  /// The effective bucket after a local confirmation, if any.
  IntentBucket? get effectiveBucket => confirmedBucket ?? intentBucket;

  /// Copy with locally confirmed triage fields.
  FinanceTransaction withConfirmation(IntentBucket bucket, String? note) =>
      copyWith(
        triageStatus: TriageStatus.confirmed,
        note: note,
        confirmedBucket: bucket,
      );

  /// Returns a copy with selected fields replaced.
  FinanceTransaction copyWith({
    String? accountId,
    String? direction,
    ExactDecimal? amount,
    String? currency,
    DateTime? createdAt,
    TriageStatus? triageStatus,
    String? counterparty,
    String? merchant,
    IntentBucket? intentBucket,
    bool clearIntentBucket = false,
    ExactDecimal? egpEquivalent,
    String? transferPairId,
    bool? impulseFlagged,
    String? note,
    IntentBucket? confirmedBucket,
    bool clearConfirmedBucket = false,
    String? accountName,
    String? primaryCategoryId,
    DateTime? updatedAt,
    String? sourceKind,
    String? rawText,
    int? confidencePercent,
  }) => FinanceTransaction(
    id: id,
    accountId: accountId ?? this.accountId,
    direction: direction ?? this.direction,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    createdAt: createdAt ?? this.createdAt,
    triageStatus: triageStatus ?? this.triageStatus,
    counterparty: counterparty ?? this.counterparty,
    merchant: merchant ?? this.merchant,
    intentBucket: clearIntentBucket
        ? null
        : (intentBucket ?? this.intentBucket),
    egpEquivalent: egpEquivalent ?? this.egpEquivalent,
    transferPairId: transferPairId ?? this.transferPairId,
    impulseFlagged: impulseFlagged ?? this.impulseFlagged,
    note: note ?? this.note,
    confirmedBucket: clearConfirmedBucket
        ? null
        : (confirmedBucket ?? this.confirmedBucket),
    accountName: accountName ?? this.accountName,
    primaryCategoryId: primaryCategoryId ?? this.primaryCategoryId,
    updatedAt: updatedAt ?? this.updatedAt,
    sourceKind: sourceKind ?? this.sourceKind,
    rawText: rawText ?? this.rawText,
    confidencePercent: confidencePercent ?? this.confidencePercent,
  );

  /// Cache form.
  Map<String, Object?> toJson() => {
    'id': id,
    'account_id': accountId,
    'direction': direction,
    'amount': amount.toStorageString(),
    'currency': currency,
    'created_at': createdAt.toIso8601String(),
    'triage_status': triageStatus.wireValue,
    'counterparty': counterparty,
    'merchant': merchant,
    'intent_bucket': intentBucket?.wireValue,
    'egp_equivalent': egpEquivalent?.toStorageString(),
    'transfer_pair_id': transferPairId,
    'impulse_flagged': impulseFlagged,
    'note': note,
    'confirmed_bucket': confirmedBucket?.wireValue,
    'account_name': accountName,
    'primary_category_id': primaryCategoryId,
    'updated_at': updatedAt?.toIso8601String(),
    'source_kind': sourceKind,
    'raw_text': rawText,
    'confidence': confidencePercent,
  };
}

/// A recurring schedule row (`GET /api/v1/finance/recurring`).
class RecurringSchedule {
  /// Creates a recurring schedule.
  const RecurringSchedule({
    required this.id,
    required this.title,
    required this.direction,
    required this.amount,
    required this.currency,
    required this.cadence,
    required this.anchorDate,
    required this.nextDueDate,
    required this.alertLeadHours,
    required this.active,
    this.accountId,
  });

  /// Rehydrates a schedule from wire or cache JSON.
  factory RecurringSchedule.fromJson(Map<String, Object?> json) =>
      RecurringSchedule(
        id: _stringOf(json['id']) ?? '',
        title: _stringOf(json['title']) ?? '',
        direction: _stringOf(json['direction']) ?? 'bill',
        amount: _decimalOf(json['amount']) ?? ExactDecimal.zero,
        currency: _stringOf(json['currency']) ?? 'EGP',
        cadence: _stringOf(json['cadence']) ?? 'monthly',
        anchorDate: _stringOf(json['anchor_date']) ?? '',
        nextDueDate: _stringOf(json['next_due_date']) ?? '',
        alertLeadHours: (json['alert_lead_hours'] as num?)?.toInt() ?? 72,
        active: json['active'] as bool? ?? true,
        accountId: _stringOf(json['account_id']),
      );

  /// Primary key.
  final String id;

  /// Display title.
  final String title;

  /// `income` or `bill`.
  final String direction;

  /// Exact decimal amount.
  final ExactDecimal amount;

  /// ISO-4217 code.
  final String currency;

  /// `weekly`, `monthly` or `custom`.
  final String cadence;

  /// Anchor date `YYYY-MM-DD`.
  final String anchorDate;

  /// Next occurrence `YYYY-MM-DD`.
  final String nextDueDate;

  /// Pre-charge alert lead in hours.
  final int alertLeadHours;

  /// Active flag.
  final bool active;

  /// Optional linked account id.
  final String? accountId;

  /// True for outgoing bills.
  bool get isBill => direction == 'bill';

  /// Cache form.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'direction': direction,
    'amount': amount.toStorageString(),
    'currency': currency,
    'cadence': cadence,
    'anchor_date': anchorDate,
    'next_due_date': nextDueDate,
    'alert_lead_hours': alertLeadHours,
    'active': active,
    'account_id': accountId,
  };
}

/// One pre-charge alert (`GET /api/v1/finance/recurring/alerts`).
class RecurringBillAlert {
  /// Creates an upcoming bill/income alert.
  const RecurringBillAlert({
    required this.title,
    required this.direction,
    required this.amount,
    required this.currency,
    required this.cadence,
    required this.nextDueDate,
    required this.hoursUntilDue,
    this.id,
    this.accountId,
    this.alertLeadHours,
  });

  /// Parses a wire alert (tolerant to a flattened schedule shape).
  factory RecurringBillAlert.fromJsonLoose(Map<String, Object?> json) {
    final schedule = json['schedule'];
    final source = schedule is Map
        ? {
            ...schedule.cast<String, Object?>(),
            if (json['hours_until_due'] != null)
              'hours_until_due': json['hours_until_due'],
          }
        : json;
    return RecurringBillAlert(
      id: _stringOf(source['id']),
      title: _stringOf(source['title']) ?? '',
      direction: _stringOf(source['direction']) ?? 'bill',
      amount: _decimalOf(source['amount']) ?? ExactDecimal.zero,
      currency: _stringOf(source['currency']) ?? 'EGP',
      cadence: _stringOf(source['cadence']) ?? 'monthly',
      nextDueDate: _stringOf(source['next_due_date']) ?? '',
      hoursUntilDue: (source['hours_until_due'] as num?)?.toInt() ?? 0,
      accountId: _stringOf(source['account_id']),
      alertLeadHours: (source['alert_lead_hours'] as num?)?.toInt(),
    );
  }

  /// Maps the generated DTO into the domain model.
  factory RecurringBillAlert.fromDto(RecurringAlertDto dto) {
    final schedule = dto.schedule;
    return RecurringBillAlert(
      id: schedule.id,
      title: schedule.title,
      direction: schedule.direction,
      amount: ExactDecimal.tryParse(schedule.amount) ?? ExactDecimal.zero,
      currency: schedule.currency,
      cadence: schedule.cadence,
      nextDueDate: schedule.nextDueDate,
      hoursUntilDue: dto.hoursUntilDue,
      accountId: schedule.accountId,
      alertLeadHours: schedule.alertLeadHours,
    );
  }

  /// Rehydrates a cached alert.
  factory RecurringBillAlert.fromJson(Map<String, Object?> json) =>
      RecurringBillAlert(
        id: _stringOf(json['id']),
        title: _stringOf(json['title']) ?? '',
        direction: _stringOf(json['direction']) ?? 'bill',
        amount: _decimalOf(json['amount']) ?? ExactDecimal.zero,
        currency: _stringOf(json['currency']) ?? 'EGP',
        cadence: _stringOf(json['cadence']) ?? 'monthly',
        nextDueDate: _stringOf(json['next_due_date']) ?? '',
        hoursUntilDue: (json['hours_until_due'] as num?)?.toInt() ?? 0,
        accountId: _stringOf(json['account_id']),
        alertLeadHours: (json['alert_lead_hours'] as num?)?.toInt(),
      );

  /// Schedule id when the alert carries one (enables mark-paid/snooze).
  final String? id;

  /// Display title.
  final String title;

  /// `income` or `bill`.
  final String direction;

  /// Exact decimal amount.
  final ExactDecimal amount;

  /// ISO-4217 code.
  final String currency;

  /// `weekly`, `monthly` or `custom`.
  final String cadence;

  /// Next occurrence `YYYY-MM-DD`.
  final String nextDueDate;

  /// Whole hours until the charge (negative when overdue).
  final int hoursUntilDue;

  /// Optional linked account id.
  final String? accountId;

  /// Pre-charge alert lead in hours when known.
  final int? alertLeadHours;

  /// True for outgoing bills.
  bool get isBill => direction == 'bill';

  /// Cache form.
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'direction': direction,
    'amount': amount.toStorageString(),
    'currency': currency,
    'cadence': cadence,
    'next_due_date': nextDueDate,
    'hours_until_due': hoursUntilDue,
    'account_id': accountId,
    'alert_lead_hours': alertLeadHours,
  };
}

/// Result of a capture call: the stored/replayed row plus the replay flag.
class CaptureOutcome {
  /// Creates the capture outcome.
  const CaptureOutcome({required this.transaction, required this.replayed});

  /// The parsed, stored (or replayed) transaction.
  final FinanceTransaction transaction;

  /// True when the Idempotency-Key had already been used.
  final bool replayed;
}

/// A non-persisted dry-run parse preview (`POST /finance/capture/dry-run`).
class DryRunPreview {
  /// Creates a dry-run preview.
  const DryRunPreview({
    required this.direction,
    required this.amount,
    required this.currency,
    required this.triageStatus,
    this.merchant,
    this.counterparty,
    this.intentBucket,
    this.accountId,
    this.accountName,
    this.institution,
    this.parseErrors = const [],
    this.confidencePercent,
    this.sourceKind,
    this.rawText,
  });

  /// Parses the dry-run response tolerantly.
  factory DryRunPreview.fromJson(
    Map<String, Object?> json, {
    String? sourceKind,
    String? rawText,
  }) => DryRunPreview(
    direction: _stringOf(json['direction']) ?? 'debit',
    amount: _decimalOf(json['amount']) ?? ExactDecimal.zero,
    currency: _stringOf(json['currency']) ?? 'EGP',
    triageStatus: TriageStatus.fromWire(
      _stringOf(json['triage_status']),
    ),
    merchant: _stringOf(json['merchant']),
    counterparty: _stringOf(json['counterparty']),
    intentBucket: IntentBucket.fromWire(_stringOf(json['intent_bucket'])),
    accountId: _stringOf(json['account_id']),
    accountName: _stringOf(json['account_name']),
    institution: _stringOf(json['institution']),
    parseErrors: [
      for (final error in (json['parse_errors'] as List? ?? const []))
        if (error != null) '$error',
    ],
    confidencePercent: _percentOf(json['confidence']),
    sourceKind: sourceKind,
    rawText: rawText,
  );

  /// `debit` or `credit`.
  final String direction;

  /// Parsed exact amount.
  final ExactDecimal amount;

  /// ISO-4217 code.
  final String currency;

  /// Server-suggested triage lifecycle.
  final TriageStatus triageStatus;

  /// Merchant when parsed.
  final String? merchant;

  /// Counterparty when parsed.
  final String? counterparty;

  /// Predicted bucket when parsed.
  final IntentBucket? intentBucket;

  /// Resolved account id when matching succeeded.
  final String? accountId;

  /// Resolved account name when supplied.
  final String? accountName;

  /// Parsed institution when supplied.
  final String? institution;

  /// Reasons parsing failed or partially failed.
  final List<String> parseErrors;

  /// Parser confidence percentage (0–100) when supplied.
  final int? confidencePercent;

  /// Source kind echoed from the request.
  final String? sourceKind;

  /// Raw text echoed from the request.
  final String? rawText;

  /// True when the preview has a positive amount and no hard parse error.
  bool get isUsable => amount.isPositive && parseErrors.isEmpty;

  /// The party label if either merchant or counterparty parsed.
  String? get displayParty {
    final m = merchant?.trim();
    if (m != null && m.isNotEmpty) return m;
    final c = counterparty?.trim();
    if (c != null && c.isNotEmpty) return c;
    return null;
  }
}

/// One page of cursor-paginated ledger rows.
class TransactionPage {
  /// Creates a transaction page.
  const TransactionPage({required this.items, this.nextCursor});

  /// Rows in this page.
  final List<FinanceTransaction> items;

  /// Opaque cursor for the next page, or null when exhausted.
  final String? nextCursor;
}

/// One item in a bulk triage confirmation.
class TriageConfirmItem {
  /// Creates a bulk confirm item.
  const TriageConfirmItem({
    required this.transactionId,
    required this.bucket,
    this.note,
    this.primaryCategoryId,
  });

  /// Transaction being classified.
  final String transactionId;

  /// Chosen spending bucket.
  final IntentBucket bucket;

  /// Optional note.
  final String? note;

  /// Optional category id.
  final String? primaryCategoryId;

  /// Wire form.
  Map<String, Object?> toJson() => {
    'transaction_id': transactionId,
    'intent_bucket': bucket.wireValue,
    if (note != null && note!.isNotEmpty) 'note': note,
    if (primaryCategoryId != null) 'primary_category_id': primaryCategoryId,
  };
}

/// A failed row inside a bulk triage response.
class TriageBulkFailure {
  /// Creates a failed row report.
  const TriageBulkFailure({required this.transactionId, required this.code});

  /// Transaction that failed.
  final String transactionId;

  /// Machine error code (mapped to calm UI copy).
  final String code;
}

/// Outcome of a bulk triage confirmation.
class TriageBulkResult {
  /// Creates a bulk result.
  const TriageBulkResult({required this.confirmed, required this.failed});

  /// Successfully confirmed rows.
  final List<FinanceTransaction> confirmed;

  /// Rows the server rejected.
  final List<TriageBulkFailure> failed;
}

/// Result of reconciling a wallet balance.
class ReconcileOutcome {
  /// Creates a reconcile outcome.
  const ReconcileOutcome({required this.account, this.adjustment});

  /// Wallet after the adjustment.
  final FinanceAccount account;

  /// Adjustment ledger row when one was created.
  final FinanceTransaction? adjustment;
}

/// Result of a paired transfer.
class TransferOutcome {
  /// Creates a transfer outcome.
  const TransferOutcome({
    required this.outTransaction,
    required this.inTransaction,
  });

  /// Outgoing leg.
  final FinanceTransaction outTransaction;

  /// Incoming leg.
  final FinanceTransaction inTransaction;
}

/// Result of marking a recurring schedule paid.
class RecurringPayResult {
  /// Creates a pay result.
  const RecurringPayResult({required this.schedule, this.transaction});

  /// Updated schedule (next due advanced).
  final RecurringSchedule schedule;

  /// Created bill transaction when the server returned one.
  final FinanceTransaction? transaction;
}

/// A transaction waiting in the triage queue with its resolved wallet label.
class TriageEntry {
  /// Creates a triage entry.
  const TriageEntry({required this.transaction, this.walletLabel});

  /// The pending transaction.
  final FinanceTransaction transaction;

  /// Resolved source wallet label; null falls back to the localized
  /// "Not set" label on the triage card.
  final String? walletLabel;
}
