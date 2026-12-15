/// Anti-Vision quote card inside the Drift Interceptor Banner (TASK-107).
library;

import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the user's own Anti-Vision excerpt with a muted attribution.
class AntiVisionQuoteCard extends StatelessWidget {
  /// Creates the quote card.
  const AntiVisionQuoteCard({
    required this.quote,
    required this.strings,
    super.key,
  });

  /// Sanitized Anti-Vision excerpt.
  final String quote;

  /// Localized copy.
  final FocusShieldStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tint = LifeOSTokens.statusWarning.withValues(
      alpha: LifeOSTokens.pillarTintAlpha,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '“$quote”',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dark
                    ? LifeOSTokens.textPrimaryDark
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.antiVisionAttribution,
              style: theme.textTheme.labelSmall?.copyWith(
                color: dark
                    ? LifeOSTokens.textSecondaryDark
                    : LifeOSTokens.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
