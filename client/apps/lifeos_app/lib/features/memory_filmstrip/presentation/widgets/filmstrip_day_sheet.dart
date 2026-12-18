/// Adaptive day detail sheet for the Memory Filmstrip (T-W5-02).
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/memory_filmstrip/l10n/filmstrip_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the day sheet for [slot]: a dialog on desktop (>=720 logical px),
/// otherwise a bottom sheet. [onAddTodayMemory] opens the Evening memory flow
/// for the current day.
Future<void> showFilmstripDaySheet(
  BuildContext context, {
  required FilmstripSlotDto slot,
  DateTime? today,
  Future<void> Function()? onAddTodayMemory,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final content = FilmstripDaySheet(
    slot: slot,
    today: today,
    onAddTodayMemory: onAddTodayMemory,
  );
  if (width >= 720) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(LifeOSTokens.spaceLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
            child: content,
          ),
        ),
      ),
    );
  }
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Material(
      color: scheme.surface,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Padding(
            padding: const EdgeInsets.all(LifeOSTokens.spaceMd),
            child: content,
          ),
        ),
      ),
    ),
  );
}

/// Day detail content: date, sentence, ratings, photo, and today CTA.
class FilmstripDaySheet extends StatelessWidget {
  /// Creates the day sheet body.
  const FilmstripDaySheet({
    required this.slot,
    this.today,
    this.onAddTodayMemory,
    super.key,
  });

  /// The day slot being inspected.
  final FilmstripSlotDto slot;

  /// The current civil day.
  final DateTime? today;

  /// Opens the Evening memory flow for today.
  final Future<void> Function()? onAddTodayMemory;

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
    final hasPhoto =
        anchor?.photoR2Key != null && anchor!.photoR2Key!.trim().isNotEmpty;
    final canAddToday = isToday && onAddTodayMemory != null;
    return SingleChildScrollView(
      key: const ValueKey('filmstrip-day-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  localizations.formatFullDate(slot.date),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: const ValueKey('filmstrip-day-close'),
                tooltip: strings.close,
                constraints: const BoxConstraints(
                  minWidth: LifeOSTokens.spaceTouchTarget,
                  minHeight: LifeOSTokens.spaceTouchTarget,
                ),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          if (isToday) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            DecoratedBox(
              decoration: BoxDecoration(
                color: LifeOSTokens.pillarHighlight.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardMacos,
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceXs,
                  vertical: LifeOSTokens.spaceXs / 2,
                ),
                child: Text(
                  strings.today,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOSTokens.pillarHighlight,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (anchor != null) ...[
            Text(anchor.sentence, style: theme.textTheme.bodyLarge),
            if (anchor.energyRating != null || anchor.focusRating != null) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              Wrap(
                spacing: LifeOSTokens.spaceSm,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  if (anchor.energyRating != null)
                    _RatingRow(
                      icon: Icons.bolt_outlined,
                      label: strings.energyLabel,
                      value: anchor.energyRating!,
                      semanticLabel: strings.rating(
                        strings.energyLabel,
                        anchor.energyRating!,
                      ),
                    ),
                  if (anchor.focusRating != null)
                    _RatingRow(
                      icon: Icons.center_focus_strong_outlined,
                      label: strings.focusLabel,
                      value: anchor.focusRating!,
                      semanticLabel: strings.rating(
                        strings.focusLabel,
                        anchor.focusRating!,
                      ),
                    ),
                ],
              ),
            ],
            if (hasPhoto) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              _PhotoBlock(photoKey: anchor.photoR2Key!, strings: strings),
            ],
          ] else ...[
            Text(
              strings.emptyDay,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ],
          if (canAddToday) ...[
            const SizedBox(height: LifeOSTokens.spaceMd),
            LifeOsButton(
              key: ValueKey(
                anchor != null
                    ? 'filmstrip-day-add'
                    : 'filmstrip-day-add-empty',
              ),
              label: strings.addTodayMemory,
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(onAddTodayMemory!());
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.semanticLabel,
  });

  final IconData icon;
  final String label;
  final int value;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: LifeOSTokens.spaceSm, color: muted),
          const SizedBox(width: LifeOSTokens.spaceXs / 2),
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(width: LifeOSTokens.spaceXs / 2),
          LifeOsTabularText(
            '$value / 5',
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}

class _PhotoBlock extends StatelessWidget {
  const _PhotoBlock({required this.photoKey, required this.strings});

  final String photoKey;
  final FilmstripStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final isUrl =
        photoKey.startsWith('http://') || photoKey.startsWith('https://');
    if (!isUrl) {
      return Row(
        key: const ValueKey('filmstrip-day-photo'),
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: LifeOSTokens.spaceSm,
            color: muted,
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Text(
              strings.photoAttached,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
        ],
      );
    }
    return ClipRRect(
      key: const ValueKey('filmstrip-day-photo'),
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
      child: Image.network(
        photoKey,
        height: LifeOSTokens.spaceXl * 3,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: strings.photoLabel,
        errorBuilder: (context, error, stackTrace) => Container(
          height: LifeOSTokens.spaceXl * 3,
          width: double.infinity,
          color: elevatedColor(context),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.photo_camera_outlined,
                size: LifeOSTokens.spaceSm,
                color: muted,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Text(
                strings.photoAttached,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
