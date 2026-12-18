import 'package:lifeos_app/features/onboarding/l10n/onboarding_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Calm micro-step header for the Onboarding Excavation wizard (T-W1-04,
/// Doc 01 §5-15.1, ui-ux-pro-max: show progress for multi-step processes).
///
/// One question per screen: the position line ("Step 2 of 3"), a slim
/// segmented bar for the steps in this stage, the question itself and one
/// supporting line. Token-driven and RTL-safe.
class OnboardingStepHeader extends StatelessWidget {
  /// Creates the header for a one-based [step] out of [total] in the stage.
  const OnboardingStepHeader({
    required this.step,
    required this.total,
    required this.title,
    required this.hint,
    super.key,
  });

  /// Current one-based micro-step inside the stage.
  final int step;

  /// Total micro-steps in the stage.
  final int total;

  /// The single question this micro-step asks.
  final String title;

  /// One calm supporting line under the question.
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = OnboardingStrings.of(context);
    final dark = theme.brightness == Brightness.dark;
    final inactive = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.stepOf(step, total),
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          children: [
            for (var index = 0; index < total; index++)
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: index == total - 1 ? 0 : LifeOSTokens.spaceUnit / 2,
                  ),
                  child: Container(
                    height: LifeOSTokens.spaceUnit / 2,
                    decoration: BoxDecoration(
                      color: index < step
                          ? LifeOSTokens.pillarHighlight
                          : inactive,
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusSheet,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          hint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ],
    );
  }
}
