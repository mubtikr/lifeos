import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/presentation/stage1_vision_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/stage2_reality_audit_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/stage3_season_screen.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_progress.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The distraction-free 3-stage Onboarding Excavation wizard (TASK-101).
///
/// Five states (Doc 01 §8-3): Loading = obsidian shimmer; Empty = the
/// introduction card with one clear CTA; Populated = the current stage;
/// Offline/Cached = the draft is serving from Drift while submissions wait;
/// Error = calm message + one-tap retry.
class OnboardingScreen extends ConsumerWidget {
  /// Creates the wizard.
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(onboardingControllerProvider);
    if (controller.isLoading) return const _WizardLoading();
    if (controller.hasError) {
      return _WizardFrame(
        child: ErrorStateView(
          title: l10n.onboardingErrorTitle,
          message: l10n.onboardingLoadError,
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(onboardingControllerProvider),
        ),
      );
    }
    final state = controller.value;
    return switch (state) {
      OnboardingCompleted() => const _WizardLoading(),
      OnboardingReady(draft: final draft, stage: final stage) =>
        draft.isPristine
            ? _WizardFrame(
                child: EmptyStateView(
                  title: l10n.onboardingEmptyTitle,
                  message: l10n.onboardingEmptyMessage,
                  actionLabel: l10n.onboardingBegin,
                  onAction: () =>
                      ref.read(onboardingControllerProvider.notifier).start(),
                ),
              )
            : _WizardFrame(
                child: Column(
                  children: [
                    OnboardingProgress(stage: stage),
                    const SizedBox(height: LifeOSTokens.spaceMd),
                    Expanded(child: _stage(draft, stage)),
                  ],
                ),
              ),
      OnboardingSubmitting(draft: final draft, stage: final stage) =>
        _WizardFrame(
          child: Column(
            children: [
              OnboardingProgress(stage: stage),
              const SizedBox(height: LifeOSTokens.spaceMd),
              Expanded(child: _stage(draft, stage)),
            ],
          ),
        ),
      null => const _WizardLoading(),
    };
  }

  Widget _stage(OnboardingDraft draft, int stage) => switch (stage) {
    0 => Stage1VisionScreen(draft: draft),
    1 => Stage2RealityAuditScreen(draft: draft),
    _ => Stage3SeasonScreen(draft: draft),
  };
}

class _WizardFrame extends StatelessWidget {
  const _WizardFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: child,
        ),
      ),
    );
  }
}

/// The Loading state: an obsidian shimmer shaped like the wizard.
class _WizardLoading extends StatelessWidget {
  const _WizardLoading();

  @override
  Widget build(BuildContext context) {
    return const _WizardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoadingShimmer(height: LifeOSTokens.spaceSm),
          SizedBox(height: LifeOSTokens.spaceMd),
          LoadingShimmer(height: LifeOSTokens.spaceLg),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
        ],
      ),
    );
  }
}
