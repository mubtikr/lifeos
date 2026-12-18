/// Medical Conditions & Safety Constraints editor card (Doc 03 §3.2, plan D9).
library;

import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_disclaimer_footer.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The conditions list with edit/delete/toggle actions and the mandatory
/// non-diagnostic wellness disclaimer footer.
class ConditionsEditorCard extends StatelessWidget {
  /// Creates the conditions editor card.
  const ConditionsEditorCard({
    required this.face,
    required this.conditions,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Conditions on file.
  final List<ConditionCard> conditions;

  /// Opens the editor sheet for a new condition.
  final VoidCallback onAdd;

  /// Opens the editor sheet for an existing condition.
  final ValueChanged<ConditionCard> onEdit;

  /// Deletes a condition (after confirmation).
  final ValueChanged<ConditionCard> onDelete;

  /// Toggles a condition's active flag.
  final void Function(ConditionCard condition, bool active) onToggleActive;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.conditionsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceXl),
                SizedBox(height: LifeOSTokens.spaceXs),
                LoadingShimmer(height: LifeOSTokens.spaceXl),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.conditionsErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => EmptyStateView(
              title: strings.conditionsEmptyTitle,
              message: strings.conditionsEmptyMessage,
              actionLabel: strings.conditionsAddCta,
              onAction: onAdd,
              primary: false,
            ),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
          const HealthDisclaimerFooter(),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final strings = HealthStrings.of(context);
    if (conditions.isEmpty) {
      return EmptyStateView(
        title: strings.conditionsEmptyTitle,
        message: strings.conditionsEmptyMessage,
        actionLabel: strings.conditionsAddCta,
        onAction: onAdd,
        primary: false,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < conditions.length; i++) ...[
          _ConditionRow(
            condition: conditions[i],
            onEdit: () => onEdit(conditions[i]),
            onDelete: () => _confirmDelete(context, conditions[i]),
            onToggleActive: (active) => onToggleActive(conditions[i], active),
          ),
          if (i < conditions.length - 1)
            const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(label: strings.conditionsAddCta, onPressed: onAdd),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ConditionCard condition,
  ) async {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        title: Text(strings.deleteConfirmTitle),
        content: Text(
          '${condition.conditionName}\n${strings.deleteConfirmBody}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.deleteCta),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      onDelete(condition);
    }
  }
}

class _ConditionRow extends StatelessWidget {
  const _ConditionRow({
    required this.condition,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
  });

  final ConditionCard condition;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggleActive;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  condition.conditionName,
                  style: theme.textTheme.titleSmall,
                ),
                _TagPill(
                  label: condition.active
                      ? strings.conditionActiveLabel
                      : strings.conditionPausedLabel,
                  color: condition.active
                      ? LifeOSTokens.pillarHealth
                      : LifeOSTokens.statusWarning,
                ),
                if (condition.category != null &&
                    condition.category!.isNotEmpty)
                  _TagPill(
                    label: strings.categoryOptionLabel(condition.category!),
                    color: LifeOSTokens.textSecondaryDark,
                  ),
                if (condition.severity != null &&
                    condition.severity!.isNotEmpty)
                  _TagPill(
                    label: strings.severityOptionLabel(condition.severity!),
                    color: LifeOSTokens.statusWarning,
                  ),
              ],
            ),
            if (condition.safetyConstraints.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final key in condition.safetyConstraints)
                    _TagPill(
                      label: strings.constraintLabel(key),
                      color: LifeOSTokens.statusUrgent,
                    ),
                ],
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                LifeOsTextButton(label: strings.editCta, onPressed: onEdit),
                LifeOsTextButton(
                  label: condition.active
                      ? strings.conditionPausedLabel
                      : strings.conditionActiveLabel,
                  onPressed: () => onToggleActive(!condition.active),
                ),
                LifeOsTextButton(label: strings.deleteCta, onPressed: onDelete),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: color),
        ),
      ),
    );
  }
}
