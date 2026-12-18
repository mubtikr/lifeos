import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The calm Over-Constraint banner (TASK-101 AC1): the exact hour deficit in
/// a statusWarning-tinted card, never a red flash or a raw HTTP code
/// (Doc 01 §8-14 calm motion, §8-3 calm error copy).
class DeficitBanner extends StatelessWidget {
  /// Creates the banner from a mapped 422 failure.
  const DeficitBanner({required this.failure, super.key});

  /// The parsed over-constraint failure.
  final OverConstraintFailure failure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final requested = failure.requested;
    final available = failure.available;
    final deficit = failure.deficit;
    final message = requested != null && available != null && deficit != null
        ? l10n.onboardingDeficit(requested, available, deficit)
        : failure.detail.isNotEmpty
        ? failure.detail
        : l10n.onboardingServerRejected;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.onboardingDeficitTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              // statusWarning only passes AA on Obsidian; Warm Paper uses the
              // primary text token (Doc 01 §8-15).
              color: theme.brightness == Brightness.dark
                  ? LifeOSTokens.statusWarning
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ],
      ),
    );
  }
}
