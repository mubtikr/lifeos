import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/data/finance_gateway.dart';
import 'package:lifeos_app/features/finance/data/finance_repository.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';

import 'finance_test_support.dart';

void main() {
  late FakeFinanceGateway gateway;
  late MemoryFinanceCache cache;
  late FakeFinanceCaptureHost host;
  late CachedFinanceRepository repo;
  late ProviderContainer container;

  setUp(() {
    gateway = FakeFinanceGateway()..accounts = [sampleAccount()];
    cache = MemoryFinanceCache();
    host = FakeFinanceCaptureHost();
    repo = buildRepository(gateway: gateway, cache: cache, host: host);
    container = ProviderContainer(
      overrides: [financeRepositoryProvider.overrideWith((ref) async => repo)],
    );
    addTearDown(container.dispose);
  });

  ShortcutsWizardController controller() =>
      container.read(shortcutsWizardControllerProvider.notifier);

  ShortcutsWizardState state() =>
      container.read(shortcutsWizardControllerProvider);

  test(
    'ensureInitialized registers AppIntents, flushes pending events and '
    'merges fetched template metadata',
    () async {
      host.pendingEvents = [
        jsonEncode({
          'client_event_id': 'evt-9',
          'type': 'review_action',
          'action': 'confirm',
          'transaction_id': 'tx-1',
          'occurred_at_iso': '2026-12-15T10:00:00Z',
        }),
      ];
      gateway.templates = const [
        ShortcutTemplate(
          type: 'qnb',
          displayNameEn: 'QNB Alahli Bank',
          displayNameAr: 'بنك QNB الأهلي',
          senderIds: ['QNB-API'],
          triggerKeywordsEn: ['debited'],
          triggerKeywordsAr: ['تم خصم'],
        ),
        ShortcutTemplate(
          type: 'misr_bank_new',
          displayNameEn: 'New Bank',
          displayNameAr: 'بنك جديد',
          senderIds: ['NEWBANK'],
        ),
      ];
      await controller().ensureInitialized();
      expect(host.requests, containsAll(['register', 'drain']));
      expect(gateway.submittedEvents.single.single.clientEventId, 'evt-9');
      expect(state().templatesPhase, TemplatesPhase.loaded);
      expect(state().templateFor('qnb')!.displayNameEn, 'QNB Alahli Bank');
      expect(state().templateFor('qnb')!.senderIds, ['QNB-API']);
      // Bundled sources the API omitted stay present through the fallback.
      expect(state().templateFor('cib')!.senderIds, isNotEmpty);
      expect(state().extraTemplates.single.type, 'misr_bank_new');
    },
  );

  test(
    'loadTemplates falls back to the bundled catalog and can retry',
    () async {
      gateway.templatesFailure = const FinanceFailure('offline');
      await controller().loadTemplates();
      expect(state().templatesPhase, TemplatesPhase.failed);
      expect(state().templateFor('qnb')!.senderIds, contains('QNB'));
      expect(state().templatesPhase, isNot(TemplatesPhase.loaded));

      gateway
        ..templatesFailure = null
        ..templates = const [
          ShortcutTemplate(
            type: 'qnb',
            displayNameEn: 'QNB Live',
            displayNameAr: 'QNB المباشر',
          ),
        ];
      await controller().loadTemplates();
      expect(state().templatesPhase, TemplatesPhase.loaded);
      expect(state().templateFor('qnb')!.displayNameEn, 'QNB Live');
    },
  );

  test('selectSource and goToStep drive the stepped flow', () async {
    controller().goToStep(WizardStep.automation);
    expect(state().step, WizardStep.source);

    controller().selectSource('qnb');
    expect(state().selectedSource, 'qnb');
    expect(state().step, WizardStep.automation);

    controller().goToStep(WizardStep.test);
    expect(state().step, WizardStep.test);

    controller().selectSource(null);
    expect(state().selectedSource, isNull);
    expect(state().step, WizardStep.source);
  });

  test(
    'runSandbox previews through dry-run only and resolves the wallet name',
    () async {
      gateway.dryRunPreview = CaptureDryRunPreview(
        direction: 'debit',
        amount: dec('350.00'),
        currency: 'EGP',
        merchant: 'Vodafone Cash',
        intentBucket: IntentBucket.essentialNeed,
        accountId: 'acc-vf',
      );
      controller().updateSandboxText('تم تحويل مبلغ 350 جنيه');
      await controller().runSandbox();
      expect(state().sandboxPhase, SandboxPhase.parsed);
      expect(state().sandboxPreview!.accountName, 'Vodafone Cash');
      expect(state().sandboxPreview!.amount!.format(), '350.00');
      expect(gateway.dryRunTexts, ['تم تحويل مبلغ 350 جنيه']);
      expect(gateway.capturedTexts, isEmpty);
    },
  );

  test('runSandbox rejects empty text without calling the API', () async {
    controller().updateSandboxText('   ');
    await controller().runSandbox();
    expect(state().sandboxPhase, SandboxPhase.invalid);
    expect(gateway.dryRunTexts, isEmpty);
  });

  test('runSandbox maps 422 unparseable_sms and offline failures', () async {
    gateway.dryRunFailure = const FinanceFailure(
      'unparseable',
      statusCode: 422,
      code: 'unparseable_sms',
    );
    controller().updateSandboxText('hello world');
    await controller().runSandbox();
    expect(state().sandboxPhase, SandboxPhase.unparseable);

    gateway.dryRunFailure = const FinanceFailure(
      'connection error',
      kind: FinanceFailureKind.offline,
    );
    controller().updateSandboxText('hello again');
    await controller().runSandbox();
    expect(state().sandboxPhase, SandboxPhase.offline);
  });

  test(
    'runSandbox marks parse errors reported in the dry-run preview',
    () async {
      gateway.dryRunPreview = const CaptureDryRunPreview(
        parseErrors: ['amount_missing'],
      );
      controller().updateSandboxText('no amount');
      await controller().runSandbox();
      expect(state().sandboxPhase, SandboxPhase.unparseable);
      expect(state().sandboxPreview!.parseErrors, ['amount_missing']);
    },
  );

  test('shareTemplate delegates to the host and surfaces failures', () async {
    controller().selectSource('qnb');
    await controller().shareTemplate('qnb');
    expect(host.sharedTypes, ['qnb']);
    expect(state().templateSharePhase, TemplateSharePhase.shared);
    expect(state().sharedTemplateName, 'qnb.json');

    host.error = Exception('no host');
    await controller().shareTemplate('qnb');
    expect(state().templateSharePhase, TemplateSharePhase.failed);
    expect(state().sharedTemplateName, isNull);

    host.sharedTypes.clear();
    await controller().shareTemplate('apple_pay');
    expect(host.sharedTypes, isEmpty);
  });
}
