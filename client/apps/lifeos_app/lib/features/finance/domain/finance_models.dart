/// Finance domain records mapped from the generated API DTOs, plus their
/// offline-cache JSON forms (TASK-204B plan §3).
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';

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

  /// Rehydrates a cached row.
  factory FinanceAccount.fromJson(Map<String, Object?> json) => FinanceAccount(
    id: json['id']! as String,
    name: json['name']! as String,
    accountType: json['account_type']! as String,
    currency: json['currency']! as String,
    balance: ExactDecimal.parse(json['balance']! as String),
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
  });

  /// Maps the generated DTO into the domain model.
  ///
  /// `impulseFlagged` stays false until the backend exposes `impulse_flag` on
  /// `TransactionDto` (TASK-204B plan D5, follow-up F4) — the truthful value,
  /// never invented.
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

  /// Rehydrates a cached row (local confirm fields included).
  factory FinanceTransaction.fromJson(Map<String, Object?> json) {
    final created = json['created_at'];
    return FinanceTransaction(
      id: json['id']! as String,
      accountId: json['account_id']! as String,
      direction: json['direction']! as String,
      amount: ExactDecimal.parse(json['amount']! as String),
      currency: json['currency']! as String,
      createdAt: created is String
          ? (DateTime.tryParse(created)?.toUtc() ?? DateTime.utc(1970))
          : DateTime.utc(1970),
      triageStatus: TriageStatus.fromWire(json['triage_status'] as String?),
      counterparty: json['counterparty'] as String?,
      merchant: json['merchant'] as String?,
      intentBucket: IntentBucket.fromWire(json['intent_bucket'] as String?),
      egpEquivalent: ExactDecimal.tryParse(json['egp_equivalent'] as String?),
      transferPairId: json['transfer_pair_id'] as String?,
      impulseFlagged: json['impulse_flagged'] as bool? ?? false,
      note: json['note'] as String?,
      confirmedBucket: IntentBucket.fromWire(
        json['confirmed_bucket'] as String?,
      ),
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

  /// Impulse circuit-breaker flag (backend `impulse_flag`, currently always
  /// false on the wire — see [FinanceTransaction.fromDto]).
  final bool impulseFlagged;

  /// Optional one-line user note from the triage confirm.
  final String? note;

  /// Bucket confirmed locally in the triage sheet (local overlay until the
  /// backend confirm route lands — TASK-204B plan D4 / follow-up F1).
  final IntentBucket? confirmedBucket;

  /// True for outflows.
  bool get isDebit => direction == 'debit';

  /// True for inflows.
  bool get isCredit => direction == 'credit';

  /// The merchant or counterparty shown on cards, if either exists.
  String? get displayParty {
    final m = merchant?.trim();
    if (m != null && m.isNotEmpty) return m;
    final c = counterparty?.trim();
    if (c != null && c.isNotEmpty) return c;
    return null;
  }

  /// EGP value used for analytics: the exact equivalent when present, the
  /// amount when the currency is EGP, zero otherwise (no implicit FX).
  ExactDecimal get egpValue {
    if (currency == 'EGP') return amount;
    return egpEquivalent ?? ExactDecimal.zero;
  }

  /// The effective bucket after a local confirmation, if any.
  IntentBucket? get effectiveBucket => confirmedBucket ?? intentBucket;

  /// Copy with locally confirmed triage fields.
  FinanceTransaction withConfirmation(IntentBucket bucket, String? note) =>
      FinanceTransaction(
        id: id,
        accountId: accountId,
        direction: direction,
        amount: amount,
        currency: currency,
        createdAt: createdAt,
        triageStatus: TriageStatus.confirmed,
        counterparty: counterparty,
        merchant: merchant,
        intentBucket: intentBucket,
        egpEquivalent: egpEquivalent,
        transferPairId: transferPairId,
        impulseFlagged: impulseFlagged,
        note: note,
        confirmedBucket: bucket,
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
  };
}

/// One 72h pre-charge alert (`GET /api/v1/finance/recurring/alerts`).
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
  });

  /// Maps the generated DTO into the domain model.
  factory RecurringBillAlert.fromDto(RecurringAlertDto dto) {
    final schedule = dto.schedule;
    return RecurringBillAlert(
      title: schedule.title,
      direction: schedule.direction,
      amount: ExactDecimal.tryParse(schedule.amount) ?? ExactDecimal.zero,
      currency: schedule.currency,
      cadence: schedule.cadence,
      nextDueDate: schedule.nextDueDate,
      hoursUntilDue: dto.hoursUntilDue,
    );
  }

  /// Rehydrates a cached alert.
  factory RecurringBillAlert.fromJson(Map<String, Object?> json) =>
      RecurringBillAlert(
        title: json['title']! as String,
        direction: json['direction']! as String,
        amount: ExactDecimal.parse(json['amount']! as String),
        currency: json['currency']! as String,
        cadence: json['cadence']! as String,
        nextDueDate: json['next_due_date']! as String,
        hoursUntilDue: json['hours_until_due']! as int,
      );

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

  /// True for outgoing bills.
  bool get isBill => direction == 'bill';

  /// Cache form.
  Map<String, Object?> toJson() => {
    'title': title,
    'direction': direction,
    'amount': amount.toStorageString(),
    'currency': currency,
    'cadence': cadence,
    'next_due_date': nextDueDate,
    'hours_until_due': hoursUntilDue,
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

/// A transaction waiting in the triage queue with its resolved wallet label.
class TriageEntry {
  /// Creates a triage entry.
  const TriageEntry({required this.transaction, this.walletLabel});

  /// The pending transaction.
  final FinanceTransaction transaction;

  /// Resolved source wallet label; null falls back to "Needs Review".
  final String? walletLabel;
}
