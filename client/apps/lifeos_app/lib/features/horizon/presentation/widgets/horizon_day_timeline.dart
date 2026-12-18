/// Unified day timeline for the Horizon tab (TASK-205B).
///
/// Merges the read-through events and external busy blocks in chronological
/// order. Every colour, radius and spacing value comes from [LifeOSTokens]
/// (Doc 01 §8-1); clock times use tabular numerals; layout is directional.
library;

import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

enum _EntryKind { owned, external, busy }

class _TimelineEntry {
  const _TimelineEntry({
    required this.start,
    required this.end,
    required this.title,
    required this.kind,
  });

  final DateTime start;
  final DateTime end;
  final String title;
  final _EntryKind kind;
}

String _hhmm(DateTime instant) {
  final hour = instant.hour.toString().padLeft(2, '0');
  final minute = instant.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// One timeline card: chronological list of owned events, external events
/// and busy blocks for the selected day.
class HorizonDayTimeline extends StatelessWidget {
  /// Creates the timeline card.
  const HorizonDayTimeline({required this.timeline, super.key});

  /// The composed timeline snapshot.
  final HorizonTimeline timeline;

  List<_TimelineEntry> _entries() {
    final entries = <_TimelineEntry>[
      for (final event in timeline.events)
        _TimelineEntry(
          start: event.start,
          end: event.end,
          title: event.title,
          kind: event.isOwned ? _EntryKind.owned : _EntryKind.external,
        ),
      for (final block in timeline.busy)
        _TimelineEntry(
          start: block.start,
          end: block.end,
          title: block.title ?? '',
          kind: _EntryKind.busy,
        ),
    ]..sort((a, b) => a.start.compareTo(b.start));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entries = _entries();
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.horizonTimelineTitle,
            style: theme.textTheme.labelLarge?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (entries.isEmpty)
            Text(
              l10n.horizonTimelineEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            )
          else
            for (var index = 0; index < entries.length; index++) ...[
              if (index > 0) const SizedBox(height: LifeOSTokens.spaceXs),
              _TimelineRow(entry: entries[index]),
            ],
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry});

  final _TimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (barColor, tintColor, label) = switch (entry.kind) {
      _EntryKind.owned => (
        LifeOSTokens.pillarKnowledge,
        LifeOSTokens.pillarKnowledge.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        l10n.horizonOwnedEvent,
      ),
      _EntryKind.external => (
        LifeOsTheme.secondaryText(theme.brightness),
        (dark
                ? LifeOSTokens.surfacesElevatedDark
                : LifeOSTokens.surfacesElevatedLight)
            .withValues(alpha: LifeOSTokens.pillarTintAlpha),
        l10n.horizonExternalEvent,
      ),
      _EntryKind.busy => (
        LifeOsTheme.mutedText(theme.brightness),
        (dark
                ? LifeOSTokens.surfacesElevatedDark
                : LifeOSTokens.surfacesElevatedLight)
            .withValues(alpha: LifeOSTokens.pillarTintAlpha),
        l10n.horizonBusyBlock,
      ),
    };
    final subtitle = '${_hhmm(entry.start)} – ${_hhmm(entry.end)} · $label';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: LifeOSTokens.spaceXl,
          child: LifeOsTabularText(
            _hhmm(entry.start),
            style: theme.textTheme.labelMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        DecoratedBox(
          decoration: BoxDecoration(
            color: tintColor,
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
            border: BorderDirectional(
              start: BorderSide(
                color: barColor,
                width: LifeOSTokens.spaceUnit / 2,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.title.isNotEmpty)
                  Text(
                    entry.title,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (entry.title.isNotEmpty)
                  const SizedBox(height: LifeOSTokens.spaceUnit / 2),
                Text(
                  subtitle,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
