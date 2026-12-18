/// A grouped day-stack slot block: group label, Take All in Slot action and
/// the dose pills (TASK-304B plan §4.1/§4.4, Doc 07 §6.7-59).
///
/// Shared by Today Home Card 4 (`RegimenSlotSection`) and the Regimen & Labs
/// sub-tab card (`RegimenStackCard`) so both surfaces present identical,
/// token-only pills and the deterministic take-all action.
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/dose_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One ordered group of slots (Morning Fasted / With Lunch / Before Sleep…).
class RegimenGroupBlock extends StatelessWidget {
  /// Creates a group block.
  const RegimenGroupBlock({
    required this.group,
    required this.busy,
    required this.onTake,
    required this.onTakeAll,
    this.onSkip,
    this.onUndo,
    this.busyRegimenIds = const {},
    super.key,
  });

  /// The slot group to render.
  final SlotGroupView group;

  /// True while this group's take-all fan-out is in flight (buttons disabled).
  final bool busy;

  /// Regimen ids whose single-dose log is in flight (their pill is inert).
  final Set<String> busyRegimenIds;

  /// Called when one pending pill is tapped.
  final ValueChanged<RegimenSlotView> onTake;

  /// Called when "Take all in slot" is tapped for this group.
  final ValueChanged<SlotGroupView> onTakeAll;

  /// Called when a pending dose is skipped.
  final ValueChanged<RegimenSlotView>? onSkip;

  /// Called when a logged/skipped dose is undone.
  final ValueChanged<RegimenSlotView>? onUndo;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final label = strings.slotGroupLabel(group.key);
    final accentFasted = group.key == SlotGroupKey.morningFasted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            if (group.hasPending)
              Semantics(
                label: strings.takeAllSemantics(label),
                button: true,
                child: LifeOsTextButton(
                  label: strings.takeAllInSlot,
                  onPressed: busy ? null : () => onTakeAll(group),
                ),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          // ≥8px between adjacent touch targets (ui-ux-pro-max touch rule).
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final slot in group.slots) ...[
              DosePill(
                slot: slot,
                accentFasted: accentFasted,
                onTap:
                    slot.canTake &&
                        !busy &&
                        !busyRegimenIds.contains(slot.regimenId)
                    ? () => onTake(slot)
                    : null,
              ),
              if (slot.canSkip && onSkip != null)
                Semantics(
                  button: true,
                  child: LifeOsTextButton(
                    label: strings.doseSkipCta,
                    onPressed: busy || busyRegimenIds.contains(slot.regimenId)
                        ? null
                        : () => onSkip!(slot),
                  ),
                ),
              if (slot.canUndo && onUndo != null)
                Semantics(
                  button: true,
                  child: LifeOsTextButton(
                    label: strings.doseUndoCta,
                    onPressed: busy || busyRegimenIds.contains(slot.regimenId)
                        ? null
                        : () => onUndo!(slot),
                  ),
                ),
            ],
          ],
        ),
      ],
    );
  }
}
