/// Token-colored pills for buckets, statuses and selector chips.
///
/// `lifeos_ui` has no pill primitive (TASK-204B plan D9); this feature-local
/// widget composes one from tokens only (Doc 01 §8-1) with a 48dp touch
/// target when tappable (Doc 01 §8-12).
library;

import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Maps a bucket to its semantic token color (plan D7).
Color bucketColor(IntentBucket bucket) => switch (bucket) {
  IntentBucket.essentialNeed => LifeOSTokens.pillarFinance,
  IntentBucket.businessInvestment => LifeOSTokens.pillarHighlight,
  IntentBucket.selfGrowth => LifeOSTokens.pillarKnowledge,
  IntentBucket.charityFamily => LifeOSTokens.pillarFamily,
  IntentBucket.lifestyleWant => LifeOSTokens.statusWarning,
  IntentBucket.internalTransfer => LifeOSTokens.textSecondaryDark,
  IntentBucket.debtReimbursable => LifeOSTokens.textSecondaryDark,
};

/// A compact rounded label pill.
class FinancePill extends StatelessWidget {
  /// Creates a finance pill.
  const FinancePill({
    required this.label,
    required this.color,
    this.selected = false,
    this.onTap,
    super.key,
  });

  /// Localized pill text.
  final String label;

  /// Semantic token color for the tint and border.
  final Color color;

  /// Whether the pill is currently selected in a selector group.
  final bool selected;

  /// Tap handler; when non-null the pill meets the 48dp touch target.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final subtleBorder = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final primaryText = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    final background = selected
        ? color.withValues(alpha: LifeOSTokens.pillarTintAlpha)
        : elevated;
    // Tint foregrounds derived from light pillar colors fail AA on Warm
    // Paper; darken them while keeping the semantic hue and border.
    final selectedForeground = dark
        ? color
        : Color.alphaBlend(
            LifeOSTokens.textPrimaryLight.withValues(alpha: 0.62),
            color,
          );
    final foreground = selected ? selectedForeground : primaryText;
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: onTap == null ? 0 : LifeOSTokens.spaceTouchTarget,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          border: Border.all(color: selected ? color : subtleBorder),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceSm,
            vertical: LifeOSTokens.spaceXs,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(color: foreground),
          ),
        ),
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}
