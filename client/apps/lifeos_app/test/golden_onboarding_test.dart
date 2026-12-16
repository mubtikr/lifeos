@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/presentation/stage1_vision_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/stage2_reality_audit_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/stage3_season_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/deficit_banner.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_progress.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

OnboardingDraft _seededDraft() => OnboardingDraft(
  started: true,
  antiVision:
      'The unlived Tuesday at 41: scrolling while the work stays '
      'unshipped, the pitch undrafted, the father unvisited.',
  vision: {
    for (final pillar in onboardingPillars)
      pillar: 'An ordinary Tuesday that honours $pillar',
  },
  statements: const [
    'I am an engineer who ships verified code before consuming feeds',
  ],
  sleepHours: '49',
  jobHours: '45',
  commuteHours: '5',
  baselineHours: '21',
  nonNegotiablesHours: '6',
  healthBaseline: 'No chronic conditions; lower-back care',
  fixedJobSchedule: 'Sun–Thu 09:00–18:00',
  nonNegotiables: const ['Fajr in jamaa', 'Friday family lunch'],
  floors: const {
    'deen': '8.5',
    'business': '10',
    'career': '6',
    'health': '5',
    'finance': '2',
    'family': '7',
    'growth': '3.5',
  },
);

OnboardingDraft _stage3Draft() {
  const fight = OnboardingBossFight(
    id: '11111111-1111-4111-8111-111111111111',
    pillar: 'business',
    title: 'Ship the paid pilot',
  );
  return _seededDraft().copyWith(
    stage: 2,
    seasonName: 'Seed Capitalisation Sprint',
    bossFights: [
      fight,
      const OnboardingBossFight(
        id: '22222222-2222-4222-8222-222222222222',
        pillar: 'health',
        title: 'Run 100 km',
      ),
    ],
    dailyLevers: [
      const OnboardingDailyLever(
        id: '33333333-3333-4333-8333-333333333333',
        parentId: '11111111-1111-4111-8111-111111111111',
        title: '10-minute walk after Dhuhr',
      ),
    ],
  );
}

Widget _frame(Widget child) => Scaffold(
  body: SafeArea(
    child: Padding(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: SingleChildScrollView(child: child),
    ),
  ),
);

Widget _stage0(OnboardingDraft draft) => _frame(
  Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const OnboardingProgress(stage: 0),
      const SizedBox(height: LifeOSTokens.spaceMd),
      Stage1VisionScreen(draft: draft),
    ],
  ),
);

Widget _stage1(OnboardingDraft draft) => _frame(
  Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const OnboardingProgress(stage: 1),
      const SizedBox(height: LifeOSTokens.spaceMd),
      Stage2RealityAuditScreen(draft: draft),
    ],
  ),
);

Widget _stage2(OnboardingDraft draft) => _frame(
  Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const OnboardingProgress(stage: 2),
      const SizedBox(height: LifeOSTokens.spaceMd),
      Stage3SeasonScreen(draft: draft),
    ],
  ),
);

void main() {
  setUpAll(loadAppFonts);

  final screens = <String, Widget Function(AppLocalizations)>{
    'onboarding_empty': (l10n) => _frame(
      EmptyStateView(
        title: l10n.onboardingEmptyTitle,
        message: l10n.onboardingEmptyMessage,
        actionLabel: l10n.onboardingBegin,
        onAction: () {},
      ),
    ),
    'onboarding_stage1': (_) => _stage0(_seededDraft()),
    'onboarding_stage2': (_) => _stage1(_seededDraft()),
    'onboarding_stage2_deficit': (_) => _frame(
      const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnboardingProgress(stage: 1),
          SizedBox(height: LifeOSTokens.spaceMd),
          DeficitBanner(
            failure: OverConstraintFailure(
              detail: '',
              requested: '54.5',
              available: '48',
              deficit: '6.5',
            ),
          ),
        ],
      ),
    ),
    'onboarding_stage3': (_) => _stage2(_stage3Draft()),
    'onboarding_offline': (l10n) => _frame(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OfflineBanner(message: l10n.onboardingOffline),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(l10n.onboardingStage2Title),
        ],
      ),
    ),
    'onboarding_error': (l10n) => _frame(
      ErrorStateView(
        title: l10n.onboardingErrorTitle,
        message: l10n.onboardingLoadError,
        retryLabel: l10n.retry,
        onRetry: () {},
      ),
    ),
    'onboarding_stage3_complete_failed': (l10n) => _frame(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OnboardingProgress(stage: 2),
          const SizedBox(height: LifeOSTokens.spaceMd),
          CalmErrorView(
            title: l10n.onboardingErrorTitle,
            message: l10n.onboardingCompleteFailed,
          ),
          const SizedBox(height: LifeOSTokens.spaceMd),
          LifeOsButton(label: l10n.onboardingCompleteRetry, onPressed: () {}),
        ],
      ),
    ),
  };

  for (final entry in screens.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        await tester.pumpWidget(
          goldenApp(
            home: Builder(
              builder: (context) => entry.value(AppLocalizations.of(context)),
            ),
            variant: variant,
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${entry.key}_${variant.name}.png'),
        );
      });
    }
  }
}
