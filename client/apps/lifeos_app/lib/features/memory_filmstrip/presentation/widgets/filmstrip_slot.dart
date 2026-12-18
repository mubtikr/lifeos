/// One day slot in the Memory Filmstrip (TASK-103B, D12; T-W5-02).
library;

import 'package:api_client/api.dart';
import 'package:intl/intl.dart';
import 'package:lifeos_app/features/memory_filmstrip/l10n/filmstrip_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A single day's memory card. Tappable when [onTap] is provided.
class FilmstripSlot extends StatelessWidget {
  /// Creates the slot.
  const FilmstripSlot({required this.slot, this.today, this.onTap, super.key});

  /// The day and its anchor, when one exists.
  final FilmstripSlotDto slot;

  /// The current civil day, used for the today marker.
  final DateTime? today;

  /// Opens the day detail sheet.
  final VoidCallback? onTap;

  bool get _isToday {
    final current = today;
    if (current == null) return false;
    return slot.date.year == current.year &&
        slot.date.month == current.month &&
        slot.date.day == current.day;
  }

  @override
  Widget build(BuildContext context) {
    final strings = FilmstripStrings.of(context);
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final anchor = slot.anchor;
    final isToday = _isToday;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final weekday = DateFormat.E(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(slot.date);
    final monthDay = localizations.formatShortMonthDay(slot.date);
    final hasPhoto =
        anchor?.photoR2Key != null && anchor!.photoR2Key!.trim().isNotEmpty;
    final semanticLabel = [
      localizations.formatFullDate(slot.date),
      if (isToday) strings.today,
      anchor?.sentence ?? strings.emptyDay,
      if (anchor?.energyRating != null)
        strings.rating(strings.energyLabel, anchor!.energyRating!),
      if (anchor?.focusRating != null)
        strings.rating(strings.focusLabel, anchor!.focusRating!),
      if (hasPhoto) strings.photoAttached,
    ].join(' · ');
    Widget card = Container(
      width: LifeOSTokens.spaceXl * 2,
      decoration: BoxDecoration(
        color: elevatedColor(context),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(
          color: isToday
              ? LifeOSTokens.pillarHighlight
              : anchor == null
              ? borderColor(context)
              : LifeOSTokens.pillarSpiritual,
          width: isToday ? LifeOSTokens.spaceXs / 4 : 1,
        ),
      ),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  weekday,
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isToday)
                Tooltip(
                  message: strings.today,
                  child: Container(
                    key: const ValueKey('filmstrip-today-marker'),
                    width: LifeOSTokens.spaceXs * 0.75,
                    height: LifeOSTokens.spaceXs * 0.75,
                    decoration: const BoxDecoration(
                      color: LifeOSTokens.pillarHighlight,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          Text(
            monthDay,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          if (anchor != null) ...[
            Expanded(
              child: Text(
                anchor.sentence,
                style: theme.textTheme.bodySmall,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Row(
              children: [
                if (anchor.energyRating != null)
                  _metric(
                    context,
                    Icons.bolt_outlined,
                    anchor.energyRating!,
                    strings.rating(strings.energyLabel, anchor.energyRating!),
                  ),
                if (anchor.focusRating != null) ...[
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  _metric(
                    context,
                    Icons.center_focus_strong_outlined,
                    anchor.focusRating!,
                    strings.rating(strings.focusLabel, anchor.focusRating!),
                  ),
                ],
                const Spacer(),
                if (hasPhoto)
                  Tooltip(
                    message: strings.photoAttached,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      size: LifeOSTokens.spaceSm,
                      color: muted,
                    ),
                  ),
              ],
            ),
          ] else
            Expanded(
              child: Text(
                '—',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
        ],
      ),
    );
    if (onTap != null) {
      card = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          child: card,
        ),
      );
    }
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: ExcludeSemantics(child: card),
    );
  }

  Widget _metric(
    BuildContext context,
    IconData icon,
    int value,
    String semanticLabel,
  ) {
    final theme = Theme.of(context);
    final color = LifeOsTheme.mutedText(theme.brightness);
    return Semantics(
      label: semanticLabel,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: LifeOSTokens.spaceSm, color: color),
          LifeOsTabularText(
            '$value',
            style: theme.textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
