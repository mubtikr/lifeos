/// The three motivational-primitive pills (TASK-103B, D6; Doc 02 §2.2).
library;

import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A single-select list of Urgency / Satisfaction / Joy.
class CategoryPills extends StatelessWidget {
  /// Creates the selector.
  const CategoryPills({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// The chosen primitive.
  final HighlightCategory selected;

  /// Called when a primitive is tapped.
  final ValueChanged<HighlightCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        for (final category in HighlightCategory.values)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: _row(context, l10n, category),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l10n,
    HighlightCategory category,
  ) {
    final theme = Theme.of(context);
    final isSelected = category == selected;
    final (title, detail) = switch (category) {
      HighlightCategory.urgency => (
        l10n.ritualCategoryUrgency,
        l10n.ritualCategoryUrgencyDetail,
      ),
      HighlightCategory.satisfaction => (
        l10n.ritualCategorySatisfaction,
        l10n.ritualCategorySatisfactionDetail,
      ),
      HighlightCategory.joy => (
        l10n.ritualCategoryJoy,
        l10n.ritualCategoryJoyDetail,
      ),
    };
    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        onTap: () => onSelected(category),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          decoration: BoxDecoration(
            color: elevatedColor(context),
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            border: Border.all(
              color: isSelected
                  ? LifeOSTokens.pillarHighlight
                  : borderColor(context),
            ),
          ),
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
