import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/domain/triage_status.dart';

import 'finance_test_support.dart';

void main() {
  late FakeFinanceGateway gateway;
  late MemoryFinanceCache cache;
  late FakeFinanceCaptureHost host;

  setUp(() {
    gateway = FakeFinanceGateway()
      ..accounts = [sampleAccount()]
      ..transactions = [
        sampleTransaction(
          id: 'tx-pending',
          triageStatus: TriageStatus.pendingReview,
          merchant: 'ZAYED COFFEE',
          intentBucket: IntentBucket.lifestyleWant,
        ),
      ];
    cache = MemoryFinanceCache();
    host = FakeFinanceCaptureHost();
  });

  test('loadLedger fetches online, caches and reports offline=false', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    final ledger = await repo.loadLedger();
    expect(ledger.offline, isFalse);
    expect(ledger.accounts.single.name, 'Vodafone Cash');
    expect(ledger.transactions.single.id, 'tx-pending');
    expect(await cache.read('accounts'), isNotNull);
    expect(await cache.read('transactions'), isNotNull);
  });

  test('loadLedger falls back to the cache when the network fails', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    await repo.loadLedger();
    gateway.failure = const FinanceFailure(
      'offline',
      kind: FinanceFailureKind.offline,
    );
    final offline = await repo.loadLedger();
    expect(offline.offline, isTrue);
    expect(offline.transactions.single.id, 'tx-pending');
    expect(offline.accounts.single.name, 'Vodafone Cash');
  });

  test('loadLedger throws FinanceFailure when nothing is cached', () async {
    gateway.failure = const FinanceFailure('offline');
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    await expectLater(repo.loadLedger(), throwsA(isA<FinanceFailure>()));
  });

  test('confirmIntent persists locally and is applied on next load', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    await repo.confirmIntent(
      transactionId: 'tx-pending',
      bucket: IntentBucket.essentialNeed,
      note: '  rent  ',
    );
    final confirmations = await repo.readConfirmations();
    expect(confirmations['tx-pending']!.bucket, IntentBucket.essentialNeed);
    expect(confirmations['tx-pending']!.note, 'rent');
    final ledger = await repo.loadLedger();
    final tx = ledger.transactions.single;
    expect(tx.triageStatus, TriageStatus.confirmed);
    expect(tx.effectiveBucket, IntentBucket.essentialNeed);
    expect(tx.note, 'rent');
  });

  test('previewCapture uses only the dry-run endpoint (no capture)', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    const raw = 'تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح';
    final first = await repo.previewCapture(raw);
    final second = await repo.previewCapture(raw);
    expect(first.amount!.format(), '350.00');
    expect(second.intentBucket, IntentBucket.essentialNeed);
    expect(gateway.dryRunTexts, [raw, raw]);
    expect(gateway.dryRunSourceKinds, ['sms', 'sms']);
    expect(gateway.dryRunCalls, [
      (sourceKind: 'sms', text: raw),
      (sourceKind: 'sms', text: raw),
    ]);
    expect(gateway.capturedTexts, isEmpty);
    expect(gateway.capturedKeys, isEmpty);
  });

  test('testParseSms dry-runs the sandbox without writing', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    const raw = 'تم تحويل مبلغ 350 جنيه لرقم 01012345678 بنجاح';
    final first = await repo.testParseSms(raw);
    final second = await repo.testParseSms(raw);
    expect(gateway.dryRunCalls, [
      (sourceKind: 'sms', text: raw),
      (sourceKind: 'sms', text: raw),
    ]);
    expect(gateway.capturedTexts, isEmpty);
    expect(gateway.capturedKeys, isEmpty);
    expect(first.replayed, isFalse);
    expect(first.transaction.id, 'dry-run');
    expect(first.transaction.displayParty, 'Vodafone Cash');
    expect(second.transaction.id, 'dry-run');
  });

  test('quickAdd uses a fresh unique key per submission', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    await repo.quickAdd('50 taxi cash');
    await repo.quickAdd('50 taxi cash');
    expect(gateway.capturedTexts, ['50 taxi cash', '50 taxi cash']);
    expect(gateway.capturedKeys.toSet(), hasLength(2));
    expect(
      gateway.capturedKeys.every((k) => k.startsWith('quickadd-')),
      isTrue,
    );
  });

  test('shareShortcutTemplate delegates to the host share sheet', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    expect(
      await repo.shareShortcutTemplate('vodafone_cash'),
      'vodafone_cash.json',
    );
    expect(host.sharedTypes, ['vodafone_cash']);
  });

  test('registerAppIntents delegates to the host', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    expect(await repo.registerAppIntents(), 'ok');
    expect(host.requests, contains('register'));
  });

  test(
    'syncPendingShortcutEvents forwards native review actions and clears the '
    'outbox on success',
    () async {
      host.pendingEvents = [
        jsonEncode({
          'client_event_id': 'evt-1',
          'type': 'review_action',
          'action': 'confirm',
          'transaction_id': 'tx-pending',
          'occurred_at_iso': '2026-12-15T10:00:00Z',
        }),
        jsonEncode({
          'type': 'capture',
          'transaction_id': 'tx-captured',
        }),
      ];
      final repo = buildRepository(gateway: gateway, cache: cache, host: host);
      final result = await repo.syncPendingShortcutEvents();
      expect(result.applied, 1);
      final sent = gateway.submittedEvents.single;
      expect(sent, hasLength(1));
      expect(sent.single.clientEventId, 'evt-1');
      expect(sent.single.action, 'confirm');
      expect(sent.single.transactionId, 'tx-pending');
      expect(await cache.read('shortcut_events_outbox'), '[]');
    },
  );

  test(
    'syncPendingShortcutEvents persists the merged outbox across failures and '
    'resends only once',
    () async {
      host.pendingEvents = [
        jsonEncode({
          'type': 'review_action',
          'action': 'edit',
          'transaction_id': 'tx-pending',
          'occurred_at_iso': '2026-12-15T10:05:00Z',
        }),
      ];
      gateway.eventsFailure = const FinanceFailure(
        'offline',
        kind: FinanceFailureKind.offline,
      );
      final repo = buildRepository(gateway: gateway, cache: cache, host: host);
      await expectLater(
        repo.syncPendingShortcutEvents(),
        throwsA(isA<FinanceFailure>()),
      );
      final pending = await cache.read('shortcut_events_outbox');
      expect(pending, isNotNull);
      final stored = (jsonDecode(pending!) as List)
          .cast<Map<String, Object?>>();
      expect(stored.single['transaction_id'], 'tx-pending');

      // The native queue is empty on the next drain; the persisted outbox is
      // still forwarded.
      host.pendingEvents = [];
      gateway.eventsFailure = null;
      final result = await repo.syncPendingShortcutEvents();
      expect(result.applied, 1);
      expect(gateway.submittedEvents.single.single.action, 'edit');
      expect(
        gateway.submittedEvents.single.single.clientEventId,
        startsWith('native-edit-'),
      );
      expect(await cache.read('shortcut_events_outbox'), '[]');
    },
  );

  test(
    'listShortcutTemplates caches the API payload and falls back offline',
    () async {
      gateway.templates = const [
        ShortcutTemplate(
          type: 'qnb',
          displayNameEn: 'QNB Alahli',
          displayNameAr: 'بنك QNB الأهلي',
          senderIds: ['QNB'],
          triggerKeywordsEn: ['debited'],
          triggerKeywordsAr: ['تم خصم'],
        ),
      ];
      final repo = buildRepository(gateway: gateway, cache: cache, host: host);
      final online = await repo.listShortcutTemplates();
      expect(online.single.type, 'qnb');
      expect(online.single.senderIds, ['QNB']);
      expect(await cache.read('shortcut_templates'), isNotNull);

      gateway.templatesFailure = const FinanceFailure('offline');
      final offline = await repo.listShortcutTemplates();
      expect(offline.single.displayNameEn, 'QNB Alahli');
    },
  );

  test('listShortcutTemplates rethrows when nothing is cached', () async {
    gateway.templatesFailure = const FinanceFailure('offline');
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    await expectLater(
      repo.listShortcutTemplates(),
      throwsA(isA<FinanceFailure>()),
    );
  });

  test(
    'createWallet delegates to the gateway and returns the account',
    () async {
      final repo = buildRepository(gateway: gateway, cache: cache, host: host);
      final created = await repo.createWallet(
        name: 'CIB',
        accountType: 'bank',
        currency: 'EGP',
      );
      expect(created.id, 'acc-new');
      expect(created.name, 'CIB');
    },
  );

  test(
    'listAccounts exposes the gateway accounts for wallet resolution',
    () async {
      final repo = buildRepository(gateway: gateway, cache: cache, host: host);
      expect((await repo.listAccounts()).single.id, 'acc-vf');
    },
  );

  test('corrupt cache JSON is ignored instead of crashing', () async {
    final repo = buildRepository(gateway: gateway, cache: cache, host: host);
    await cache.write('transactions', '{not json');
    gateway.failure = const FinanceFailure('offline');
    // accounts + alerts are empty in cache, so this throws cleanly.
    await expectLater(repo.loadLedger(), throwsA(isA<FinanceFailure>()));
  });
}
