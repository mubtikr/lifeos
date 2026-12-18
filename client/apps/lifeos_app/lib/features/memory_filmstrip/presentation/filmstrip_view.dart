/// The Memory Filmstrip (TASK-103B, D12; T-W5-02; Doc 02 §2.2).
///
/// Lives in the Future Self tab — the Memory Timeline's home (Doc 01 §5-12) —
/// because Today Home's top-level card count is fixed at four (AC1). Shows the
/// current week by default with a week/month toggle over real memory anchors.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/l10n/filmstrip_strings.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/widgets/filmstrip_day_sheet.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/widgets/filmstrip_slot.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/presentation/evening_ritual_sheet.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The horizontal day-slot strip with all five mandatory faces.
class FilmstripView extends ConsumerWidget {
  /// Creates the strip. [today] overrides the current civil day in tests.
  const FilmstripView({super.key, this.today});

  /// Optional fixed "today" for deterministic tests.
  final DateTime? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(filmstripRangeProvider);
    final rangeKey = range == FilmstripRange.month ? 'month' : 'week';
    final strings = FilmstripStrings.of(context, range: rangeKey);
    final theme = Theme.of(context);
    final async = ref.watch(filmstripProvider);
    final todayDay = today ?? DateTime.now();

    Future<void> openEvening() async {
      await showEveningRitual(context, step: EveningStep.memory);
      if (!context.mounted) return;
      unawaited(ref.read(filmstripProvider.notifier).refresh());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(strings.title, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            _RangeToggle(
              range: range,
              strings: strings,
              onChanged: (next) =>
                  ref.read(filmstripRangeProvider.notifier).select(next),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        switch (async) {
          AsyncData(value: FilmstripPopulated(:final slots, :final offline)) =>
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (offline) ...[
                  OfflineBanner(message: strings.offlineMessage),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                ],
                SizedBox(
                  height: LifeOSTokens.spaceXl * 3,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: slots.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: LifeOSTokens.spaceXs),
                    itemBuilder: (context, index) {
                      final slot = slots[index];
                      return FilmstripSlot(
                        key: ValueKey('filmstrip-slot-${dayString(slot.date)}'),
                        slot: slot,
                        today: todayDay,
                        onTap: () => unawaited(
                          showFilmstripDaySheet(
                            context,
                            slot: slot,
                            today: todayDay,
                            onAddTodayMemory: openEvening,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          AsyncData(value: FilmstripEmpty()) => EmptyStateView(
            title: strings.title,
            message: strings.emptyMessage,
            actionLabel: strings.addTodayMemory,
            onAction: () => unawaited(openEvening()),
            primary: false,
          ),
          AsyncData(value: FilmstripError()) => ErrorStateView(
            title: strings.errorTitle,
            message: strings.errorMessage,
            retryLabel: strings.retry,
            onRetry: () =>
                unawaited(ref.read(filmstripProvider.notifier).refresh()),
          ),
          _ => _LoadingStrip(label: strings.title),
        },
      ],
    );
  }
}

class _RangeToggle extends StatelessWidget {
  const _RangeToggle({
    required this.range,
    required this.strings,
    required this.onChanged,
  });

  final FilmstripRange range;
  final FilmstripStrings strings;
  final ValueChanged<FilmstripRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RangeChip(
          key: const ValueKey('filmstrip-range-week'),
          label: strings.weekLabel,
          selected: range == FilmstripRange.week,
          onTap: () => onChanged(FilmstripRange.week),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs / 2),
        _RangeChip(
          key: const ValueKey('filmstrip-range-month'),
          label: strings.monthLabel,
          selected: range == FilmstripRange.month,
          onTap: () => onChanged(FilmstripRange.month),
        ),
      ],
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: LifeOSTokens.spaceTouchTarget,
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected
                  ? LifeOSTokens.pillarHighlight.withValues(alpha: 0.16)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected ? LifeOSTokens.pillarHighlight : muted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingStrip extends StatelessWidget {
  const _LoadingStrip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      liveRegion: true,
      child: SizedBox(
        height: LifeOSTokens.spaceXl * 3,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 7,
          separatorBuilder: (_, _) =>
              const SizedBox(width: LifeOSTokens.spaceXs),
          itemBuilder: (_, _) => const SizedBox(
            width: LifeOSTokens.spaceXl * 2,
            child: LoadingShimmer(height: LifeOSTokens.spaceXl * 3),
          ),
        ),
      ),
    );
  }
}
