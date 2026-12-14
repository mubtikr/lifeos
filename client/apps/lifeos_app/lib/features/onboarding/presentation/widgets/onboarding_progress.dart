import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Calm three-segment stage indicator (ui-ux-pro-max: show progress for
/// multi-step processes; Doc 01 §8-1 tokens only).
class OnboardingProgress extends StatelessWidget {
  /// Creates the indicator for a zero-based [stage].
  const OnboardingProgress({required this.stage, super.key});

  /// The current zero-based stage (0–2).
  final int stage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final inactive = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).onboardingProgress(stage + 1),
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          children: [
            for (var index = 0; index < 3; index++)
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: index == 2 ? 0 : LifeOSTokens.spaceXs,
                  ),
                  child: Container(
                    height: LifeOSTokens.spaceUnit / 2,
                    decoration: BoxDecoration(
                      color: index <= stage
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
      ],
    );
  }
}
