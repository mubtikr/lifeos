import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/domain/finance_analytics.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/sandbox_idempotency_key.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';

import 'finance_test_support.dart';

void main() {
  final now = DateTime.utc(2026, 12, 15);

  group('IntentBucket', () {
    test('wire values mirror the Rust intent taxonomy', () {
      expect(IntentBucket.essentialNeed.wireValue, 'essential_need');
      expect(IntentBucket.businessInvestment.wireValue, 'business_investment');
      expect(IntentBucket.selfGrowth.wireValue, 'self_growth');
      expect(IntentBucket.charityFamily.wireValue, 'charity_family');
      expect(IntentBucket.lifestyleWant.wireValue, 'lifestyle_want');
      expect(
        IntentBucket.fromWire('internal_transfer'),
        IntentBucket.internalTransfer,
      );
      expect(IntentBucket.fromWire('nope'), isNull);
      expect(IntentBucket.spending, hasLength(5));
    });

    test('only the five spending buckets count as net spend', () {
      expect(IntentBucket.essentialNeed.isNetSpend, isTrue);
      expect(IntentBucket.lifestyleWant.isNetSpend, isTrue);
      expect(IntentBucket.internalTransfer.isNetSpend, isFalse);
      expect(IntentBucket.debtReimbursable.isNetSpend, isFalse);
    });

    test('TriageStatus decodes wire strings with a safe fallback', () {
      expect(
        TriageStatus.fromWire('pending_review'),
        TriageStatus.pendingReview,
      );
      expect(TriageStatus.fromWire('confirmed'), TriageStatus.confirmed);
      expect(TriageStatus.fromWire('auto'), TriageStatus.auto);
      expect(TriageStatus.fromWire('weird'), TriageStatus.auto);
    });
  });

  group('bucketBreakdown', () {
    test('aggregates net-spend debits and excludes transfers and wants', () {
      final txs = [
        sampleTransaction(
          id: 'a',
          amount: '100.00',
          intentBucket: IntentBucket.essentialNeed,
        ),
        sampleTransaction(
          id: 'b',
          amount: '50.00',
          intentBucket: IntentBucket.essentialNeed,
        ),
        sampleTransaction(
          id: 'c',
          amount: '40.00',
          intentBucket: IntentBucket.businessInvestment,
        ),
        sampleTransaction(
          id: 'd',
          amount: '30.00',
          intentBucket: IntentBucket.selfGrowth,
        ),
        sampleTransaction(
          id: 'e',
          amount: '20.00',
          intentBucket: IntentBucket.charityFamily,
        ),
        sampleTransaction(
          id: 'f',
          amount: '10.00',
          intentBucket: IntentBucket.lifestyleWant,
        ),
        // excluded: credit, internal transfer, paired transfer, no bucket
        sampleTransaction(
          id: 'g',
          direction: 'credit',
          amount: '999.00',
          intentBucket: IntentBucket.essentialNeed,
        ),
        sampleTransaction(
          id: 'h',
          amount: '500.00',
          intentBucket: IntentBucket.internalTransfer,
        ),
        sampleTransaction(
          id: 'i',
          amount: '77.00',
          intentBucket: IntentBucket.essentialNeed,
          transferPairId: 'pair',
        ),
        sampleTransaction(id: 'j', amount: '66.00'),
      ];
      final result = bucketBreakdown(txs);
      expect(result, hasLength(5));
      final byBucket = {for (final b in result) b.bucket: b};
      expect(byBucket[IntentBucket.essentialNeed]!.total.format(), '150.00');
      expect(
        byBucket[IntentBucket.businessInvestment]!.total.format(),
        '40.00',
      );
      expect(byBucket[IntentBucket.selfGrowth]!.total.format(), '30.00');
      expect(byBucket[IntentBucket.charityFamily]!.total.format(), '20.00');
      expect(byBucket[IntentBucket.lifestyleWant]!.total.format(), '10.00');
      expect(byBucket[IntentBucket.essentialNeed]!.sharePercent, 60);
    });

    test('empty ledger produces zero shares without division by zero', () {
      final result = bucketBreakdown(const []);
      expect(result.every((b) => b.total.isZero && b.shareTenths == 0), isTrue);
    });
  });

  group('monthlyCashflow', () {
    test('sums the civil month credits and net-spend debits only', () {
      final txs = [
        sampleTransaction(
          id: 'in',
          direction: 'credit',
          amount: '1000.00',
          createdAt: DateTime.utc(2026, 12),
        ),
        sampleTransaction(
          id: 'out',
          amount: '200.00',
          intentBucket: IntentBucket.essentialNeed,
          createdAt: DateTime.utc(2026, 12, 2),
        ),
        sampleTransaction(
          id: 'transfer',
          amount: '300.00',
          intentBucket: IntentBucket.internalTransfer,
          createdAt: DateTime.utc(2026, 12, 3),
        ),
        sampleTransaction(
          id: 'nov',
          amount: '50.00',
          intentBucket: IntentBucket.essentialNeed,
          createdAt: DateTime.utc(2026, 11, 3),
        ),
      ];
      final flow = monthlyCashflow(txs, now);
      expect(flow.income.format(), '1,000.00');
      expect(flow.expense.format(), '200.00');
      expect(flow.net.format(), '800.00');
    });
  });

  group('businessRunway', () {
    test('liquid reserves over trailing 3-month operating overhead', () {
      final accounts = [
        sampleAccount(
          id: 'a',
          name: 'Bank',
          accountType: 'bank',
          balance: '12000.00',
        ),
        sampleAccount(
          id: 'b',
          name: 'Vodafone',
          balance: '3000.00',
        ),
        sampleAccount(
          id: 'c',
          name: 'Car loan',
          accountType: 'credit_card',
          balance: '-500.00',
        ),
      ];
      final txs = [
        // three months of 1260 overhead = 3780 / 3 = 1260 avg
        sampleTransaction(
          id: '1',
          amount: '1260.00',
          intentBucket: IntentBucket.essentialNeed,
          createdAt: DateTime.utc(2026, 12),
        ),
        sampleTransaction(
          id: '2',
          amount: '1260.00',
          intentBucket: IntentBucket.businessInvestment,
          createdAt: DateTime.utc(2026, 11),
        ),
        sampleTransaction(
          id: '3',
          amount: '1260.00',
          intentBucket: IntentBucket.essentialNeed,
          createdAt: DateTime.utc(2026, 10),
        ),
        // excluded: lifestyle want and older than 3 months
        sampleTransaction(
          id: '4',
          amount: '900.00',
          intentBucket: IntentBucket.lifestyleWant,
          createdAt: DateTime.utc(2026, 12, 2),
        ),
        sampleTransaction(
          id: '5',
          amount: '4000.00',
          intentBucket: IntentBucket.essentialNeed,
          createdAt: DateTime.utc(2026, 8, 2),
        ),
      ];
      final runway = businessRunway(accounts, txs, now);
      expect(runway.liquidReserves.format(), '15,000.00');
      expect(runway.monthlyOverhead.format(), '1,260.00');
      expect(runway.hasRunway, isTrue);
      expect(runway.monthsLabel, '11.9');
    });

    test('no overhead yields the calm no-data state', () {
      final runway = businessRunway([sampleAccount()], const [], now);
      expect(runway.hasOverhead, isFalse);
      expect(runway.hasRunway, isFalse);
    });
  });

  group('searchTransactions', () {
    final txs = [
      sampleTransaction(id: '1', merchant: 'ZAYED COFFEE'),
      sampleTransaction(id: '2', merchant: 'قهوة عربية'),
      sampleTransaction(id: '3', counterparty: 'ahmed.ali@instapay'),
    ];

    test('empty query returns every row', () {
      expect(searchTransactions(txs, '  '), hasLength(3));
    });

    test('matches case-insensitive merchant and counterparty', () {
      expect(searchTransactions(txs, 'zayed').single.id, '1');
      expect(searchTransactions(txs, 'INSTAPAY').single.id, '3');
    });

    test('matches Arabic with and without diacritics/alef variants', () {
      expect(searchTransactions(txs, 'قَهْوَة').single.id, '2');
      expect(searchTransactions(txs, 'أحمد'), isEmpty);
      expect(
        searchTransactions([
          sampleTransaction(id: '4', merchant: 'أحمد'),
        ], 'احمد').single.id,
        '4',
      );
    });
  });

  group('sandboxIdempotencyKey', () {
    test('is deterministic and whitespace-insensitive', () {
      const raw = 'تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح';
      expect(sandboxIdempotencyKey(raw), startsWith('sandbox-'));
      expect(
        sandboxIdempotencyKey(raw),
        sandboxIdempotencyKey('  $raw  '),
      );
      expect(
        sandboxIdempotencyKey('a  b'),
        sandboxIdempotencyKey('a b'),
      );
    });

    test('distinct texts get distinct keys', () {
      expect(sandboxIdempotencyKey('one'), isNot(sandboxIdempotencyKey('two')));
    });
  });

  group('FinanceTransaction mapping', () {
    test(
      'maps TransactionDto including createdAt and truthful impulse flag',
      () {
        final dto = TransactionDto(
          id: 'tx-9',
          accountId: 'acc-1',
          accountName: 'Vodafone Cash',
          direction: 'debit',
          amount: '185.00',
          currency: 'EGP',
          createdAt: '2026-12-10T12:00:00Z',
          impulseFlag: false,
          source_: 'manual',
          triageStatus: 'pending_review',
          updatedAt: '2026-12-10T12:00:00Z',
          merchant: 'ZAYED COFFEE',
          intentBucket: 'lifestyle_want',
        );
        final tx = FinanceTransaction.fromDto(dto);
        expect(tx.createdAt, DateTime.utc(2026, 12, 10, 12));
        expect(tx.triageStatus, TriageStatus.pendingReview);
        expect(tx.intentBucket, IntentBucket.lifestyleWant);
        expect(tx.impulseFlagged, isFalse);
        final confirmed = tx.withConfirmation(
          IntentBucket.essentialNeed,
          'note',
        );
        expect(confirmed.triageStatus, TriageStatus.confirmed);
        expect(confirmed.effectiveBucket, IntentBucket.essentialNeed);
        expect(confirmed.note, 'note');
      },
    );

    test('round-trips cache JSON', () {
      final tx = sampleTransaction(
        id: 'tx-json',
        impulseFlagged: true,
        merchant: 'X',
      ).withConfirmation(IntentBucket.selfGrowth, 'n');
      final restored = FinanceTransaction.fromJson(tx.toJson());
      expect(restored.id, tx.id);
      expect(restored.amount, tx.amount);
      expect(restored.createdAt, tx.createdAt);
      expect(restored.triageStatus, TriageStatus.confirmed);
      expect(restored.confirmedBucket, IntentBucket.selfGrowth);
      expect(restored.impulseFlagged, isTrue);
      expect(restored.note, 'n');
    });

    test('RecurringBillAlert maps schedule fields', () {
      final alert = RecurringBillAlert(
        title: 'Netflix',
        direction: 'bill',
        amount: dec('165.00'),
        currency: 'EGP',
        cadence: 'monthly',
        nextDueDate: '2026-12-16',
        hoursUntilDue: 20,
      );
      final restored = RecurringBillAlert.fromJson(alert.toJson());
      expect(restored.title, 'Netflix');
      expect(restored.amount.format(), '165.00');
      expect(restored.hoursUntilDue, 20);
      expect(restored.isBill, isTrue);
    });
  });
}
