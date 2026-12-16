import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_audit.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';

import 'knowledge_support.dart';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

void main() {
  group('5-day renewal audit rule (mirror of backend audit.rs)', () {
    final today = _day(2026, 12, 16);

    test('flags renewal in 5 days with zero usage', () {
      expect(
        isRenewalAuditDue(
          today: today,
          nextRenewalDate: _day(2026, 12, 21),
          usageMinutes30d: '0',
        ),
        isTrue,
      );
    });

    test('flags renewal today with null usage (null counts as zero)', () {
      expect(
        isRenewalAuditDue(today: today, nextRenewalDate: _day(2026, 12, 16)),
        isTrue,
      );
    });

    test('flags the near-zero band just below 30 minutes', () {
      expect(
        isRenewalAuditDue(
          today: today,
          nextRenewalDate: _day(2026, 12, 18),
          usageMinutes30d: '29.99',
        ),
        isTrue,
      );
    });

    test('stays silent when usage is healthy', () {
      expect(
        isRenewalAuditDue(
          today: today,
          nextRenewalDate: _day(2026, 12, 21),
          usageMinutes30d: '240.00',
        ),
        isFalse,
      );
    });

    test('stays silent at exactly 30 minutes of usage', () {
      expect(
        isRenewalAuditDue(
          today: today,
          nextRenewalDate: _day(2026, 12, 21),
          usageMinutes30d: '30',
        ),
        isFalse,
      );
    });

    test('stays silent when renewal is 6 days away', () {
      expect(
        isRenewalAuditDue(
          today: today,
          nextRenewalDate: _day(2026, 12, 22),
          usageMinutes30d: '0',
        ),
        isFalse,
      );
    });

    test('stays silent when the renewal date already passed', () {
      expect(
        isRenewalAuditDue(
          today: today,
          nextRenewalDate: _day(2026, 12, 15),
          usageMinutes30d: '0',
        ),
        isFalse,
      );
    });

    test('stays silent when renewal date is unknown', () {
      expect(
        isRenewalAuditDue(today: today, usageMinutes30d: '0'),
        isFalse,
      );
    });

    test('daysUntilRenewal counts whole days or null when unknown', () {
      expect(daysUntilRenewal(today, _day(2026, 12, 21)), 5);
      expect(daysUntilRenewal(today, _day(2026, 12, 16)), 0);
      expect(daysUntilRenewal(today, null), isNull);
      expect(parseDateOnly('2026-12-21'), _day(2026, 12, 21));
      expect(parseDateOnly(null), isNull);
      expect(parseDateOnly('not-a-date'), isNull);
    });
  });

  group('exact annual savings math (mirror of backend subscription.rs)', () {
    test('monthly ×12', () {
      expect(
        annualSubscriptionCost(
          '299.0000',
          BillingCycle.monthly,
        )!.toStorageString(),
        '3588.0000',
      );
    });

    test('quarterly ×4', () {
      expect(
        annualSubscriptionCost(
          '99.9900',
          BillingCycle.quarterly,
        )!.toStorageString(),
        '399.9600',
      );
    });

    test('yearly ×1', () {
      expect(
        annualSubscriptionCost(
          '1200.0000',
          BillingCycle.yearly,
        )!.toStorageString(),
        '1200.0000',
      );
    });

    test('weekly ×52', () {
      expect(
        annualSubscriptionCost(
          '25.0000',
          BillingCycle.weekly,
        )!.toStorageString(),
        '1300.0000',
      );
    });

    test('negative or malformed cost yields null', () {
      expect(annualSubscriptionCost('-1', BillingCycle.monthly), isNull);
      expect(annualSubscriptionCost('abc', BillingCycle.monthly), isNull);
    });
  });

  group('owned shelf ordering by Goal Relevance Score', () {
    test('sorts score descending and unscored last', () {
      final sorted = sortByGoalRelevance(sampleItems());
      expect(
        sorted.map((item) => item.id).toList(),
        ['item-lean', 'item-persuasion', 'item-chess'],
      );
    });

    test('breaks score ties by most recently updated then title', () {
      const base = KnowledgeItemView(
        id: 'a',
        title: 'Alpha',
        itemType: KnowledgeItemType.book,
        topics: [],
        progressPct: '0',
        goalRelevanceScore: '0.5000',
        primaryCategoryId: null,
        createdAt: '2026-12-01T00:00:00Z',
        updatedAt: '2026-12-01T00:00:00Z',
      );
      const newer = KnowledgeItemView(
        id: 'b',
        title: 'Beta',
        itemType: KnowledgeItemType.book,
        topics: [],
        progressPct: '0',
        goalRelevanceScore: '0.5000',
        primaryCategoryId: null,
        createdAt: '2026-12-01T00:00:00Z',
        updatedAt: '2026-12-05T00:00:00Z',
      );
      const older = KnowledgeItemView(
        id: 'c',
        title: 'Gamma',
        itemType: KnowledgeItemType.book,
        topics: [],
        progressPct: '0',
        goalRelevanceScore: '0.5000',
        primaryCategoryId: null,
        createdAt: '2026-12-01T00:00:00Z',
        updatedAt: '2026-12-01T00:00:00Z',
      );
      final sorted = sortByGoalRelevance([base, older, newer]);
      expect(sorted.map((item) => item.id).toList(), ['b', 'a', 'c']);
    });
  });

  group('30-day usage meter', () {
    test('null or zero usage reads 0 %', () {
      expect(usageMeterPercent(null), 0);
      expect(usageMeterPercent('0'), 0);
    });

    test('240 minutes reads 100 % and larger values clamp', () {
      expect(usageMeterPercent('240.00'), 100);
      expect(usageMeterPercent('99999'), 100);
    });

    test('120 minutes reads 50 %', () {
      expect(usageMeterPercent('120.00'), 50);
    });
  });

  group('exact decimal formatting', () {
    test('groups thousands with two decimals', () {
      expect(KnowledgeAmount.parse('12350.5').format(), '12,350.50');
      expect(KnowledgeAmount.parse('299.0000').format(), '299.00');
    });

    test('parses Arabic-Indic digits and decimal separator', () {
      expect(KnowledgeAmount.parse('٤٥٠').format(), '450.00');
    });

    test('formatWhole rounds half-up', () {
      expect(
        KnowledgeAmount.parse('0.8560').multiplyInt(100).formatWhole(),
        '86',
      );
      expect(KnowledgeAmount.parse('35.00').formatWhole(), '35');
    });

    test('malformed input fails parse and tryParse returns null', () {
      expect(KnowledgeAmount.tryParse('not-a-number'), isNull);
      expect(KnowledgeAmount.tryParse(null), isNull);
      expect(() => KnowledgeAmount.parse('1.2.3'), throwsFormatException);
    });
  });

  group('wire enum parsing', () {
    test('parses every contract wire string', () {
      expect(KnowledgeTier.tryParse('tier_1_owned'), KnowledgeTier.tier1Owned);
      expect(
        KnowledgeTier.tryParse('tier_2_active_subscription'),
        KnowledgeTier.tier2ActiveSubscription,
      );
      expect(
        KnowledgeTier.tryParse('tier_3_free_alternatives'),
        KnowledgeTier.tier3FreeAlternatives,
      );
      expect(
        KnowledgeTier.tryParse('tier_4_cheapest_paid'),
        KnowledgeTier.tier4CheapestPaid,
      );
      expect(KnowledgeTier.tryParse('unknown'), isNull);
      expect(
        ConvertTarget.tryParse('seven_day_experiment'),
        ConvertTarget.sevenDayExperiment,
      );
      expect(ConvertTarget.tryParse('micro_habit'), ConvertTarget.microHabit);
      expect(ConvertTarget.tryParse('clickup_task'), ConvertTarget.clickUpTask);
      expect(BillingCycle.tryParse('Quarterly'), BillingCycle.quarterly);
      expect(KnowledgeItemType.tryParse('skill'), KnowledgeItemType.skill);
    });

    test('ROI view exposes the parsed resolved tier', () {
      expect(sampleRoi().resolvedTier, KnowledgeTier.tier4CheapestPaid);
    });
  });
}
