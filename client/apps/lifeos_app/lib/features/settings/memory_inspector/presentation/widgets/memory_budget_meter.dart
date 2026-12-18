/// Core memory token budget meter for the Memory Inspector (T-W7-02).
///
/// Renders the 800-token core block usage as a token-driven linear meter with
/// an explicit text caption (never colour alone — Doc 01 §8-9 accessibility).
library;

import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/l10n/memory_inspector_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Core token budget meter.
class MemoryBudgetMeter extends StatelessWidget {
  /// Creates the meter.
  const MemoryBudgetMeter({required this.budget, super.key});

  /// Budget payload from the envelope or stats.
  final MemoryBudget budget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final strings = MemoryInspectorStrings.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final track = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final full = budget.isFull;
    final fillColor = full
        ? LifeOSTokens.statusWarning
        : LifeOSTokens.pillarHighlight;
    return Semantics(
      container: true,
      label: strings.budget(budget.usedTokens, budget.limitTokens),
      value: '${(budget.fraction * 100).round()}%',
      child: Column(
        key: const ValueKey<String>('memory-budget-meter'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
            child: LinearProgressIndicator(
              value: budget.limitTokens > 0 ? budget.fraction : 0,
              minHeight: 6,
              backgroundColor: track,
              valueColor: AlwaysStoppedAnimation<Color>(fillColor),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            full
                ? '${strings.budget(budget.usedTokens, budget.limitTokens)} · '
                      '${strings.budgetFull}'
                : strings.budget(budget.usedTokens, budget.limitTokens),
            style: theme.textTheme.labelSmall?.copyWith(
              color: full ? LifeOSTokens.statusWarning : secondary,
            ),
          ),
        ],
      ),
    );
  }
}
