/// The 90-second Morning Highlight Ritual sheet (TASK-103B, D6;
/// Doc 01 §5-16).
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/rituals/application/morning_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/domain/ritual_slots.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/category_pills.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/sheet_chrome.dart';
import 'package:lifeos_app/features/rituals/presentation/widgets/slot_picker.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Morning Highlight Ritual.
Future<void> showMorningRitual(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const MorningRitualSheet(),
  );
}

/// The Morning ritual's three steps.
class MorningRitualSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const MorningRitualSheet({super.key});

  @override
  ConsumerState<MorningRitualSheet> createState() => _MorningRitualSheetState();
}

class _MorningRitualSheetState extends ConsumerState<MorningRitualSheet> {
  final _titleController = TextEditingController();
  bool _seeded = false;
  int _step = 0;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(morningRitualProvider);
    final body = switch (async) {
      AsyncData(:final value) => _content(context, l10n, value),
      AsyncError() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ErrorStateView(
            title: l10n.errorTitle,
            message: l10n.ritualErrorNote,
            retryLabel: l10n.retry,
            onRetry: () => ref.invalidate(morningRitualProvider),
          ),
        ],
      ),
      _ => const Column(
        children: [
          LoadingShimmer(height: 24),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: 96),
        ],
      ),
    };
    return RitualSheetSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.ritualMorningTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: l10n.ritualBack,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body,
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l10n,
    MorningRitualState value,
  ) {
    if (!_seeded) {
      _seeded = true;
      _titleController.text = value.title;
    }
    if (value.status == MorningRitualStatus.locked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.ritualLockedTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceMd),
          LifeOsButton(
            label: l10n.ritualContinue,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (value.status == MorningRitualStatus.offline) ...[
          OfflineBanner(message: l10n.ritualOfflineNote),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (value.status == MorningRitualStatus.error) ...[
          ErrorStateView(
            title: l10n.errorTitle,
            message: l10n.ritualErrorNote,
            retryLabel: l10n.retry,
            onRetry: () =>
                unawaited(ref.read(morningRitualProvider.notifier).lock()),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        ...switch (_step) {
          0 => _stepHighlight(context, l10n, value),
          1 => _stepSlot(context, l10n, value),
          _ => _stepConfirm(context, l10n, value),
        },
      ],
    );
  }

  List<Widget> _stepHighlight(
    BuildContext context,
    AppLocalizations l10n,
    MorningRitualState value,
  ) {
    final theme = Theme.of(context);
    return [
      Text(l10n.ritualHighlightQuestion, style: theme.textTheme.titleSmall),
      const SizedBox(height: LifeOSTokens.spaceXs),
      TextField(
        controller: _titleController,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(hintText: l10n.ritualHighlightHint),
        onChanged: (text) => unawaited(
          ref.read(morningRitualProvider.notifier).updateTitle(text),
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceMd),
      CategoryPills(
        selected: value.category,
        onSelected: (category) => unawaited(
          ref.read(morningRitualProvider.notifier).updateCategory(category),
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      LifeOsButton(
        label: l10n.ritualContinue,
        onPressed: value.canLock ? () => setState(() => _step = 1) : null,
      ),
    ];
  }

  List<Widget> _stepSlot(
    BuildContext context,
    AppLocalizations l10n,
    MorningRitualState value,
  ) {
    final theme = Theme.of(context);
    final slots = _slots();
    return [
      Text(l10n.ritualSlotTitle, style: theme.textTheme.titleSmall),
      Text(
        l10n.ritualSlotSubtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: LifeOsTheme.mutedText(theme.brightness),
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      SlotPicker(
        slots: slots,
        selected: value.slot,
        onSelected: (slot) => unawaited(
          ref.read(morningRitualProvider.notifier).selectSlot(slot),
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      Row(
        children: [
          Flexible(
            child: LifeOsTextButton(
              label: l10n.ritualBack,
              onPressed: () => setState(() => _step = 0),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: LifeOsButton(
              label: l10n.ritualContinue,
              onPressed: () => setState(() => _step = 2),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _stepConfirm(
    BuildContext context,
    AppLocalizations l10n,
    MorningRitualState value,
  ) {
    final theme = Theme.of(context);
    final locking = value.status == MorningRitualStatus.locking;
    final category = switch (value.category) {
      HighlightCategory.urgency => l10n.ritualCategoryUrgency,
      HighlightCategory.satisfaction => l10n.ritualCategorySatisfaction,
      HighlightCategory.joy => l10n.ritualCategoryJoy,
    };
    return [
      Text(l10n.ritualConfirmTitle, style: theme.textTheme.titleSmall),
      const SizedBox(height: LifeOSTokens.spaceXs),
      Text(value.title, style: theme.textTheme.titleLarge),
      const SizedBox(height: LifeOSTokens.spaceXs),
      Text(
        category,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
      if (value.slot != null)
        LifeOsTabularText(
          '${_clock(value.slot!.start)}–${_clock(value.slot!.end)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      Row(
        children: [
          Flexible(
            child: LifeOsTextButton(
              label: l10n.ritualBack,
              onPressed: locking ? null : () => setState(() => _step = 1),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: LifeOsButton(
              label: l10n.ritualLockCta,
              onPressed: locking
                  ? null
                  : () {
                      // Medium impact on the Highlight lock (Doc 01 §8-10.1).
                      HapticFeedback.mediumImpact();
                      unawaited(
                        ref.read(morningRitualProvider.notifier).lock(),
                      );
                    },
            ),
          ),
        ],
      ),
    ];
  }

  List<RitualSlot> _slots() {
    final horizon = ref.watch(prayerHorizonProvider);
    final snapshot = switch (horizon) {
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => snapshot,
      _ => null,
    };
    if (snapshot == null) return const [];
    return ritualSlotsFor(
      anchors: snapshot.clockTimes,
      sleepAt: snapshot.sleepAt,
    );
  }

  String _clock(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }
}
