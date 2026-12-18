import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';

/// Records requests and serves canned JSON responses through Dio's adapter.
class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int statusCode = 200;
  Object? payload;
  DioExceptionType? throwType;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final failure = throwType;
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure);
    }
    return ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late DioFinanceGateway gateway;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    gateway = DioFinanceGateway(dio, () async => 'device-123');
  });

  final captureJson = {
    'replayed': false,
    'transaction': {
      'id': 'tx-1',
      'account_id': 'acc-vf',
      'direction': 'debit',
      'amount': '350.00',
      'currency': 'EGP',
      'created_at': '2026-12-10T12:00:00Z',
      'triage_status': 'pending_review',
      'merchant': 'Vodafone Cash',
      'intent_bucket': 'essential_need',
    },
  };

  test(
    'captureSms posts the SMS source with idempotency + device headers',
    () async {
      adapter.payload = captureJson;
      final outcome = await gateway.captureSms(
        rawText: 'تم تحويل مبلغ 350 جنيه',
        idempotencyKey: 'sandbox-abc',
      );
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/finance/capture');
      expect(request.headers['Idempotency-Key'], 'sandbox-abc');
      expect(request.headers['X-Device-Id'], 'device-123');
      expect(request.data, {
        'source': {
          'source_kind': 'sms',
          'raw_text': 'تم تحويل مبلغ 350 جنيه',
        },
      });
      expect(outcome.replayed, isFalse);
      expect(outcome.transaction.id, 'tx-1');
      expect(outcome.transaction.amount.format(), '350.00');
      expect(outcome.transaction.intentBucket, IntentBucket.essentialNeed);
    },
  );

  test('captureQuickAdd posts the quick_add source', () async {
    adapter.payload = captureJson;
    await gateway.captureQuickAdd(
      text: '50 taxi cash',
      idempotencyKey: 'quickadd-1',
    );
    final request = adapter.requests.single;
    expect(request.data, {
      'source': {'source_kind': 'quick_add', 'text': '50 taxi cash'},
    });
  });

  test(
    'listAccounts, listTransactions and listRecurringAlerts parse arrays',
    () async {
      adapter.payload = [
        {
          'id': 'acc-vf',
          'name': 'Vodafone Cash',
          'account_type': 'wallet',
          'currency': 'EGP',
          'balance': '2500.00',
        },
      ];
      final accounts = await gateway.listAccounts();
      expect(accounts.single.name, 'Vodafone Cash');
      expect(accounts.single.balance.format(), '2,500.00');

      adapter.payload = [
        {
          'id': 'tx-1',
          'account_id': 'acc-vf',
          'direction': 'debit',
          'amount': '185.00',
          'currency': 'EGP',
          'created_at': '2026-12-10T12:00:00Z',
          'triage_status': 'auto',
        },
      ];
      final transactions = await gateway.listTransactions();
      expect(transactions.single.amount.format(), '185.00');

      adapter.payload = [
        {
          'alert_opens_at': '2026-12-15T00:00:00Z',
          'hours_until_due': 20,
          'schedule': {
            'id': 'sched-1',
            'direction': 'bill',
            'title': 'Netflix',
            'amount': '165.00',
            'currency': 'EGP',
            'cadence': 'monthly',
            'anchor_date': '2026-01-01',
            'next_due_date': '2026-12-16',
            'alert_lead_hours': 72,
            'active': true,
          },
        },
      ];
      final alerts = await gateway.listRecurringAlerts();
      expect(alerts.single.title, 'Netflix');
      expect(alerts.single.hoursUntilDue, 20);
    },
  );

  test('createAccount posts the account body and returns the row', () async {
    adapter.payload = {
      'id': 'acc-new',
      'name': 'CIB Current',
      'account_type': 'bank',
      'currency': 'EGP',
      'balance': '0.00',
    };
    final account = await gateway.createAccount(
      name: 'CIB Current',
      accountType: 'bank',
      currency: 'EGP',
    );
    expect(adapter.requests.single.path, '/api/v1/finance/accounts');
    expect(adapter.requests.single.data, {
      'name': 'CIB Current',
      'account_type': 'bank',
      'currency': 'EGP',
    });
    expect(account.id, 'acc-new');
  });

  test('maps connection failures to FinanceFailureKind.offline', () async {
    adapter.throwType = DioExceptionType.connectionError;
    await expectLater(
      gateway.listAccounts(),
      throwsA(
        isA<FinanceFailure>().having(
          (failure) => failure.kind,
          'kind',
          FinanceFailureKind.offline,
        ),
      ),
    );
  });

  test('maps HTTP errors to FinanceFailureKind.server', () async {
    adapter
      ..statusCode = 500
      ..payload = {'detail': 'boom'};
    await expectLater(
      gateway.listTransactions(),
      throwsA(
        isA<FinanceFailure>().having(
          (failure) => failure.kind,
          'kind',
          FinanceFailureKind.server,
        ),
      ),
    );
  });

  test(
    'dryRunCapture posts to dry-run with device header and no key',
    () async {
      adapter.payload = {
        'direction': 'debit',
        'amount': '350.00',
        'currency': 'EGP',
        'merchant': 'Vodafone Cash',
        'intent_bucket': 'essential_need',
        'triage_status': 'pending_review',
        'account_id': 'acc-vf',
        'account_name': 'Vodafone Cash',
        'institution': 'vodafone_cash',
        'account_confidence': 0.92,
      };
      final preview = await gateway.dryRunCapture(
        sourceKind: 'sms',
        text: 'تم تحويل مبلغ 350 جنيه',
      );
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/finance/capture/dry-run');
      expect(request.headers['X-Device-Id'], 'device-123');
      expect(request.headers.containsKey('Idempotency-Key'), isFalse);
      expect(request.data, {
        'source': {
          'source_kind': 'sms',
          'raw_text': 'تم تحويل مبلغ 350 جنيه',
        },
      });
      expect(preview.amount!.format(), '350.00');
      expect(preview.currency, 'EGP');
      expect(preview.merchant, 'Vodafone Cash');
      expect(preview.intentBucket, IntentBucket.essentialNeed);
      expect(preview.accountName, 'Vodafone Cash');
      expect(preview.institution, 'vodafone_cash');
      expect(preview.confidence, 0.92);
      expect(preview.hasErrors, isFalse);
    },
  );

  test('dryRunCapture surfaces 422 unparseable_sms failures', () async {
    adapter
      ..statusCode = 422
      ..payload = {'code': 'unparseable_sms', 'message': 'no amount found'};
    await expectLater(
      gateway.dryRunCapture(sourceKind: 'sms', text: 'hello there'),
      throwsA(
        isA<FinanceFailure>()
            .having(
              (failure) => failure.kind,
              'kind',
              FinanceFailureKind.server,
            )
            .having((failure) => failure.statusCode, 'statusCode', 422)
            .having((failure) => failure.code, 'code', 'unparseable_sms')
            .having(
              (failure) => failure.isUnparseableSms,
              'unparseable',
              true,
            ),
      ),
    );
  });

  test('listShortcutTemplates parses the wrapped template list', () async {
    adapter.payload = {
      'templates': [
        {
          'type': 'qnb',
          'display_name_en': 'QNB Alahli',
          'display_name_ar': 'بنك QNB الأهلي',
          'sender_ids': ['QNB', 'QNBAhli'],
          'trigger_keywords_en': ['QNB', 'debited'],
          'trigger_keywords_ar': ['QNB', 'تم خصم'],
          'install_url': 'https://example.test/qnb.json',
        },
        {'display_name_en': 'Missing type'},
      ],
    };
    final templates = await gateway.listShortcutTemplates();
    expect(adapter.requests.single.path, '/api/v1/finance/shortcuts/templates');
    expect(templates, hasLength(1));
    final qnb = templates.single;
    expect(qnb.type, 'qnb');
    expect(qnb.displayNameAr, 'بنك QNB الأهلي');
    expect(qnb.senderIds, ['QNB', 'QNBAhli']);
    expect(qnb.triggerKeywordsAr, contains('تم خصم'));
    expect(qnb.installUrl, 'https://example.test/qnb.json');
  });

  test('submitShortcutEvents posts review actions and parses counts', () async {
    adapter.payload = {'applied': 2, 'skipped': 1};
    const events = [
      ShortcutEvent(
        clientEventId: 'evt-1',
        type: 'review_action',
        action: 'confirm',
        transactionId: 'tx-1',
        occurredAtIso: '2026-12-15T10:00:00Z',
      ),
      ShortcutEvent(
        clientEventId: 'evt-2',
        type: 'review_action',
        action: 'edit',
        transactionId: 'tx-2',
        occurredAtIso: '2026-12-15T10:01:00Z',
      ),
    ];
    final result = await gateway.submitShortcutEvents(events);
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/finance/shortcuts/events');
    expect(request.headers['X-Device-Id'], 'device-123');
    expect(request.data, {
      'events': [
        {
          'client_event_id': 'evt-1',
          'type': 'review_action',
          'action': 'confirm',
          'transaction_id': 'tx-1',
          'occurred_at_iso': '2026-12-15T10:00:00Z',
        },
        {
          'client_event_id': 'evt-2',
          'type': 'review_action',
          'action': 'edit',
          'transaction_id': 'tx-2',
          'occurred_at_iso': '2026-12-15T10:01:00Z',
        },
      ],
    });
    expect(result.applied, 2);
    expect(result.skipped, 1);
  });
}
