/// Stock & Refill counter card (TASK-304B plan §4.7, D11; Doc 07 §6.7-61,
/// Doc 07 §4.5 #36).
library;

import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Remaining pills, refill due state and 1-tap Restock.
class StockRefillCard extends StatelessWidget {
  /// Creates the stock card.
  const StockRefillCard({
    required this.face,
    required this.items,
    required this.regimens,
    required this.actionInFlight,
    required this.onRestock,
    required this.onEdit,
    required this.onPause,
    required this.onResume,
    required this.onDelete,
    required this.onAdd,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Stock rows derived from regimens + today's stack.
  final List<StockItemView> items;

  /// Regimen rows (used to prefill the edit sheet).
  final List<RegimenView> regimens;

  /// True while a restock call is in flight.
  final bool actionInFlight;

  /// Called with the item and the pill count to add.
  final void Function(StockItemView item, int pillsAdded) onRestock;

  /// Opens the edit sheet for a regimen.
  final ValueChanged<RegimenView> onEdit;

  /// Pauses an active regimen.
  final ValueChanged<RegimenView> onPause;

  /// Resumes a paused regimen.
  final ValueChanged<RegimenView> onResume;

  /// Deletes a regimen after confirmation.
  final ValueChanged<RegimenView> onDelete;

  /// Opens the Add regimen sheet.
  final VoidCallback onAdd;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.stockTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
                SizedBox(height: LifeOSTokens.spaceXs),
                LoadingShimmer(),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.stockErrorTitle,
              message: strings.regimenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => EmptyStateView(
              title: strings.stockEmptyTitle,
              message: strings.stockEmptyMessage,
              actionLabel: strings.regimenEmptyCta,
              onAction: onAdd,
              primary: false,
            ),
            HealthCardFace.populated || HealthCardFace.offline =>
              items.isEmpty
                  ? EmptyStateView(
                      title: strings.stockEmptyTitle,
                      message: strings.stockEmptyMessage,
                      actionLabel: strings.regimenEmptyCta,
                      onAction: onAdd,
                      primary: false,
                    )
                  : _rows(context, strings),
          },
        ],
      ),
    );
  }

  Widget _rows(BuildContext context, HealthStrings strings) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final dueCount = items.where((item) => item.refillDue).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (dueCount > 0) ...[
          Text(
            strings.stockWarningsDue(dueCount),
            style: theme.textTheme.labelMedium?.copyWith(
              color: LifeOSTokens.statusWarning,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        for (var i = 0; i < items.length; i++) ...[
          _StockRow(
            item: items[i],
            regimen: _regimenFor(items[i].regimenId),
            actionInFlight: actionInFlight,
            onRestock: onRestock,
            onEdit: onEdit,
            onPause: onPause,
            onResume: onResume,
            onDelete: onDelete,
            strings: strings,
            theme: theme,
            secondary: secondary,
            muted: muted,
          ),
          if (i < items.length - 1)
            const SizedBox(height: LifeOSTokens.spaceSm),
        ],
      ],
    );
  }

  RegimenView? _regimenFor(String id) {
    for (final regimen in regimens) {
      if (regimen.id == id) return regimen;
    }
    return null;
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow({
    required this.item,
    required this.regimen,
    required this.actionInFlight,
    required this.onRestock,
    required this.onEdit,
    required this.onPause,
    required this.onResume,
    required this.onDelete,
    required this.strings,
    required this.theme,
    required this.secondary,
    required this.muted,
  });

  final StockItemView item;
  final RegimenView? regimen;
  final bool actionInFlight;
  final void Function(StockItemView item, int pillsAdded) onRestock;
  final ValueChanged<RegimenView> onEdit;
  final ValueChanged<RegimenView> onPause;
  final ValueChanged<RegimenView> onResume;
  final ValueChanged<RegimenView> onDelete;
  final HealthStrings strings;
  final ThemeData theme;
  final Color secondary;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final pills = item.pillsRemaining;
    final days = item.daysLeft;
    final cost = item.estimatedPackCostEgp;
    final pillsAdded = item.packSize ?? defaultRestockPills;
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
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(item.name, style: theme.textTheme.titleSmall),
                if (item.refillDue) _RefillPill(label: strings.refillDuePill),
                if (pills != null)
                  LifeOsTabularText(
                    strings.stockCount(pills),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                if (days != null)
                  LifeOsTabularText(
                    strings.stockDaysLeft(days),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
              ],
            ),
            if (cost != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.stockCostLabel(cost),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                if (pills != null || item.refillDue)
                  LifeOsTextButton(
                    label: strings.restockCta(pillsAdded),
                    onPressed: actionInFlight
                        ? null
                        : () => onRestock(item, pillsAdded),
                  ),
                if (regimen != null) ...[
                  LifeOsTextButton(
                    label: strings.editCta,
                    onPressed: () => onEdit(regimen!),
                  ),
                  LifeOsTextButton(
                    label: regimen!.active
                        ? strings.pauseRegimenCta
                        : strings.resumeRegimenCta,
                    onPressed: actionInFlight
                        ? null
                        : () => regimen!.active
                        ? onPause(regimen!)
                        : onResume(regimen!),
                  ),
                  LifeOsTextButton(
                    label: strings.deleteRegimenCta,
                    onPressed: actionInFlight
                        ? null
                        : () => onDelete(regimen!),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RefillPill extends StatelessWidget {
  const _RefillPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.statusWarning.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: LifeOSTokens.statusWarning),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.brightness == Brightness.dark
                ? LifeOSTokens.statusWarning
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}
