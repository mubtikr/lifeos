/// The Regimen & Labs stack card (TASK-304B plan §4.4/§4.5, Doc 07 §6.7-61).
///
/// Groups the day's slots into Morning Fasted / With Lunch / Before Sleep /
/// Fixed time, each with 1-tap dose pills and Take all in slot; implements all
/// five mandatory states (Doc 01 §8-9).
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_group_block.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The daily regimen stack card.
class RegimenStackCard extends StatelessWidget {
  /// Creates the stack card.
  const RegimenStackCard({
    required this.face,
    required this.stack,
    required this.pendingGroupKeys,
    required this.onTake,
    required this.onTakeAll,
    required this.onAdd,
    required this.onRetry,
    this.onSkip,
    this.onUndo,
    this.pendingRegimenIds = const {},
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// The deterministic day stack.
  final DayStackView stack;

  /// Groups whose take-all fan-out is in flight.
  final Set<SlotGroupKey> pendingGroupKeys;

  /// Regimen ids whose single-dose log is in flight.
  final Set<String> pendingRegimenIds;

  /// Called when a pending dose pill is tapped.
  final ValueChanged<RegimenSlotView> onTake;

  /// Called when Take all in slot is tapped.
  final ValueChanged<SlotGroupView> onTakeAll;

  /// Called when a pending dose is skipped.
  final ValueChanged<RegimenSlotView>? onSkip;

  /// Called when a logged/skipped dose is undone.
  final ValueChanged<RegimenSlotView>? onUndo;

  /// Opens the Add regimen sheet.
  final VoidCallback onAdd;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.regimenStackCardTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Flexible(
                child: LifeOsTextButton(
                  label: strings.regimenAddCta,
                  onPressed: onAdd,
                ),
              ),
            ],
          ),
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
              title: strings.regimenErrorTitle,
              message: strings.regimenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => EmptyStateView(
              title: strings.regimenEmptyTitle,
              message: strings.regimenEmptyMessage,
              actionLabel: strings.regimenEmptyCta,
              onAction: onAdd,
              primary: false,
            ),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context, strings),
          },
        ],
      ),
    );
  }

  Widget _content(BuildContext context, HealthStrings strings) {
    if (stack.groups.isEmpty) {
      return EmptyStateView(
        title: strings.regimenEmptyTitle,
        message: strings.regimenEmptyMessage,
        actionLabel: strings.regimenEmptyCta,
        onAction: onAdd,
        primary: false,
      );
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < stack.groups.length; i++) ...[
          RegimenGroupBlock(
            group: stack.groups[i],
            busy: pendingGroupKeys.contains(stack.groups[i].key),
            busyRegimenIds: pendingRegimenIds,
            onTake: onTake,
            onTakeAll: onTakeAll,
            onSkip: onSkip,
            onUndo: onUndo,
          ),
          if (i < stack.groups.length - 1)
            const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (stack.rippleShifts.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final shift in stack.rippleShifts)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: LifeOsTabularText(
                strings.rippleShiftLine(
                  shift.name,
                  shift.newScheduledFor == null
                      ? '—'
                      : _clock(shift.newScheduledFor!),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ),
        ],
      ],
    );
  }

  String _clock(DateTime at) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(at.hour)}:${two(at.minute)}';
  }
}
