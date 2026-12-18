/// Unified day timeline for the Horizon tab (TASK-205B; T-W6-01; H-P1-1).
///
/// Renders the deduped [HorizonTimeline.entries] (all-day strip + timed
/// chapters): LifeOS-owned blocks carry the Dawn Gold start rule, external
/// events an outline, busy blocks a low-contrast neutral treatment and
/// supervisor proposals a Sanctuary Teal rule. A "Now" divider marks the
/// current moment; tapping any block opens its details sheet. Clock times are
/// locale-aware (12-hour with Arabic-Indic digits in Arabic). Every color,
/// radius and spacing value comes from [LifeOSTokens] (Doc 01 §8-1).
library;

import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One timeline card: chronological chapters of the day.
class HorizonDayTimeline extends StatelessWidget {
  /// Creates the timeline card.
  const HorizonDayTimeline({required this.timeline, this.now, super.key});

  /// The composed timeline snapshot.
  final HorizonTimeline timeline;

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final timed = timeline.timedEntries;
    final allDay = timeline.allDayEntries;
    final reference = now ?? DateTime.now();
    final dayStart = DateTime(reference.year, reference.month, reference.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final showNowLine =
        !reference.isBefore(dayStart) && reference.isBefore(dayEnd);
    final nowIndex = showNowLine
        ? timed.indexWhere((entry) => entry.end.isAfter(reference))
        : -1;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.timelineTitle,
            style: theme.textTheme.labelLarge?.copyWith(color: secondary),
          ),
          if (allDay.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs / 2,
              children: [
                for (final entry in allDay)
                  _AllDayChip(entry: entry, isArabic: strings.isArabic),
              ],
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (timed.isEmpty)
            Text(
              timeline.hasConnectedCalendar
                  ? strings.timelineEmptyConnected
                  : strings.timelineEmptyDisconnected,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            )
          else
            for (var index = 0; index < timed.length; index++) ...[
              if (showNowLine && index == nowIndex)
                _NowDivider(reference: reference, isArabic: strings.isArabic),
              if (index > 0 && !(showNowLine && index == nowIndex))
                const SizedBox(height: LifeOSTokens.spaceXs),
              _TimelineRow(entry: timed[index], isArabic: strings.isArabic),
            ],
          if (showNowLine && nowIndex == -1) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _NowDivider(reference: reference, isArabic: strings.isArabic),
          ],
        ],
      ),
    );
  }
}

class _AllDayChip extends StatelessWidget {
  const _AllDayChip({required this.entry, required this.isArabic});

  final HorizonTimelineEntry entry;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final title = entry.title.trim().isEmpty ? strings.eventBusy : entry.title;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.allDay,
              style: theme.textTheme.labelSmall?.copyWith(
                color: LifeOSTokens.pillarHighlight,
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs / 2),
            Flexible(
              child: Text(
                title,
                style: theme.textTheme.labelMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NowDivider extends StatelessWidget {
  const _NowDivider({required this.reference, required this.isArabic});

  final DateTime reference;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final clock = horizonClock(reference, isArabic: isArabic);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceXs / 2,
      ),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: LifeOSTokens.pillarHighlight.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs / 4),
              ),
              child: const SizedBox(height: 1),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          LifeOsTabularText(
            '${strings.nowLabel} · $clock',
            style: theme.textTheme.labelSmall?.copyWith(
              color: LifeOSTokens.pillarHighlight,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.isArabic});

  final HorizonTimelineEntry entry;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final title = entry.title.trim().isEmpty ? strings.eventBusy : entry.title;
    final kindLabel = switch (entry.kind) {
      HorizonEntryKind.owned => strings.eventOwned,
      HorizonEntryKind.external => strings.eventExternal,
      HorizonEntryKind.busy => strings.eventBusy,
      HorizonEntryKind.proposal => strings.eventProposal,
    };
    final (Color bar, Color background, Color? outline) = switch (entry.kind) {
      HorizonEntryKind.owned => (
        LifeOSTokens.pillarHighlight,
        LifeOSTokens.pillarHighlight.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        null,
      ),
      HorizonEntryKind.external => (secondary, elevated, border),
      HorizonEntryKind.busy => (
        muted,
        elevated.withValues(alpha: 0.6),
        border,
      ),
      HorizonEntryKind.proposal => (
        LifeOSTokens.pillarSpiritual,
        LifeOSTokens.pillarSpiritual.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        null,
      ),
    };
    final clock = horizonClockRange(entry.start, entry.end, isArabic: isArabic);
    final subtitle = '$clock · $kindLabel';
    return Semantics(
      button: true,
      label: '$title — $subtitle',
      excludeSemantics: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
          side: outline != null ? BorderSide(color: outline) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showHorizonEventDetails(context, entry: entry),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(color: bar),
                    child: const SizedBox(width: LifeOSTokens.spaceXs / 2),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: LifeOSTokens.spaceXs,
                        vertical: LifeOSTokens.spaceXs,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: LifeOSTokens.spaceXs / 4),
                          Text(
                            subtitle,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: muted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the read-only details sheet for [entry].
Future<void> showHorizonEventDetails(
  BuildContext context, {
  required HorizonTimelineEntry entry,
}) {
  final brightness = Theme.of(context).brightness;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: brightness == Brightness.dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
    ),
    builder: (_) => _EventDetailsSheet(entry: entry),
  );
}

class _EventDetailsSheet extends StatelessWidget {
  const _EventDetailsSheet({required this.entry});

  final HorizonTimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final title = entry.title.trim().isEmpty ? strings.eventBusy : entry.title;
    final kindLabel = switch (entry.kind) {
      HorizonEntryKind.owned => strings.eventOwned,
      HorizonEntryKind.external => strings.eventExternal,
      HorizonEntryKind.busy => strings.eventBusy,
      HorizonEntryKind.proposal => strings.eventProposal,
    };
    final timeLabel = entry.allDay
        ? strings.allDay
        : horizonClockRange(
            entry.start,
            entry.end,
            isArabic: strings.isArabic,
          );
    final location = entry.location?.trim();
    final notes = entry.notes?.trim();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.surfacesBorderSubtleDark
                      : LifeOSTokens.surfacesBorderSubtleLight,
                  borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs / 2),
                ),
                child: const SizedBox(
                  width: LifeOSTokens.spaceXl,
                  height: LifeOSTokens.spaceXs / 2,
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(
              strings.eventDetailsTitle,
              style: theme.textTheme.labelLarge?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: LifeOSTokens.spaceXs),
            _DetailRow(label: strings.timeLabel, value: timeLabel),
            const SizedBox(height: LifeOSTokens.spaceXs),
            _DetailRow(label: strings.eventKindLabel, value: kindLabel),
            if (location != null && location.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              _DetailRow(label: strings.locationLabel, value: location),
            ],
            if (notes != null && notes.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              _DetailRow(label: strings.notesLabel, value: notes),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
            LifeOsTextButton(
              label: strings.closeSheet,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 4),
        Text(value, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
