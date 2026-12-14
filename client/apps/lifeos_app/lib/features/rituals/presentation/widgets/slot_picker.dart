/// The 60–90 minute window picker (TASK-103B, D6; Doc 01 §5-16.3).
library;

import 'package:lifeos_app/features/rituals/domain/ritual_slots.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lists the day's Highlight windows between prayer anchors.
class SlotPicker extends StatelessWidget {
  /// Creates the picker.
  const SlotPicker({
    required this.slots,
    required this.onSelected,
    this.selected,
    super.key,
  });

  /// The offered windows.
  final List<RitualSlot> slots;

  /// The current choice.
  final RitualSlot? selected;

  /// Called when a window is tapped.
  final ValueChanged<RitualSlot> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (slots.isEmpty) {
      return Text(
        l10n.ritualSlotEmpty,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      );
    }
    return Column(
      children: [
        for (final slot in slots)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: _row(context, l10n, slot),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l10n,
    RitualSlot slot,
  ) {
    final theme = Theme.of(context);
    final isSelected = slot == selected;
    return InkWell(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
      onTap: () => onSelected(slot),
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
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
        ),
        child: Row(
          children: [
            Expanded(
              child: LifeOsTabularText(
                '${_clock(slot.start)}–${_clock(slot.end)}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            LifeOsTabularText(
              '${slot.duration.inMinutes} ${l10n.minuteShort}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _clock(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}
