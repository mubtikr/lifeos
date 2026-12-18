import 'package:lifeos_app/features/onboarding/l10n/onboarding_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom navigation for an onboarding micro-step: a quiet Back affordance
/// (hidden on the first step) beside the single Dawn Gold primary CTA
/// (T-W1-04, Doc 01 §8-7).
class OnboardingStepNav extends StatelessWidget {
  /// Creates the step navigation row.
  const OnboardingStepNav({
    required this.primaryLabel,
    required this.onPrimary,
    this.onBack,
    super.key,
  });

  /// Label of the primary CTA (Continue, Save my reality, Enter my season…).
  final String primaryLabel;

  /// Primary CTA handler.
  final VoidCallback onPrimary;

  /// Back handler; hidden when null (first micro-step).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final strings = OnboardingStrings.of(context);
    return Row(
      children: [
        if (onBack != null) ...[
          Expanded(
            child: LifeOsTextButton(label: strings.back, onPressed: onBack),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
        ],
        Expanded(
          flex: 2,
          child: LifeOsButton(label: primaryLabel, onPressed: onPrimary),
        ),
      ],
    );
  }
}
