/// Weekly Scorecard inline card: pillar momentum rings + the Memory Strip
/// rendered from real `memoryDays` anchors with a count fallback
/// (TASK-404; Doc 07 §6.4-51; T-W5-03).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/future_self_time.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/pillar_color.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the weekly scorecard with per-pillar momentum rings.
class WeeklyScorecardCard extends ConsumerWidget {
  /// Creates the card.
  const WeeklyScorecardCard({required this.card, super.key});

  /// Card payload.
  final WeeklyScorecardCardView card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final days = card.memoryStripDays < 0 ? 0 : card.memoryStripDays;
    final shownDays = days > 7 ? 7 : days;
    final memoryDays = card.memoryDays;
    final sending = ref.watch(
      coachThreadProvider.select((thread) => thread.sending),
    );
    final weekStart = card.weekStart;

    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.weeklyScorecardTitle,
            style: theme.textTheme.titleSmall,
          ),
          if (weekStart != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Text(
              strings.weekOf(formatFutureSelfDate(context, weekStart)),
              key: const ValueKey<String>('weekly-scorecard-week'),
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (card.headline.isNotEmpty)
            Text(card.headline, style: theme.textTheme.bodyMedium),
          if (card.pillarMomentum.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Wrap(
              spacing: LifeOSTokens.spaceSm,
              runSpacing: LifeOSTokens.spaceSm,
              children: [
                for (final line in card.pillarMomentum)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MomentumRing(
                        value: line.momentum,
                        pillarColor: pillarColor(line.pillar),
                        size: LifeOSTokens.spaceXl,
                        strokeWidth: LifeOSTokens.spaceXs / 2,
                        semanticLabel:
                            '${strings.pillar(line.pillar)} '
                            '${line.momentum.round()}%',
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs / 2),
                      Text(
                        strings.pillar(line.pillar),
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (memoryDays.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            SizedBox(
              height: LifeOSTokens.spaceXl + LifeOSTokens.spaceSm,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: memoryDays.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: LifeOSTokens.spaceXs),
                itemBuilder: (context, index) => _MemoryDayThumb(
                  day: memoryDays[index],
                  strings: strings,
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.memoryStripDays(memoryDays.length),
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ] else if (days > 0) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                for (var day = 0; day < shownDays; day += 1)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: LifeOSTokens.spaceXs / 2,
                    ),
                    child: Container(
                      width: LifeOSTokens.spaceMd,
                      height: LifeOSTokens.spaceMd,
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark
                            ? LifeOSTokens.surfacesElevatedDark
                            : LifeOSTokens.surfacesElevatedLight,
                        borderRadius: BorderRadius.circular(
                          LifeOSTokens.spaceXs / 2,
                        ),
                        border: Border.all(
                          color: theme.brightness == Brightness.dark
                              ? LifeOSTokens.surfacesBorderSubtleDark
                              : LifeOSTokens.surfacesBorderSubtleLight,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.memoryStripDays(days),
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey<String>('weekly-scorecard-ask'),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  LifeOSTokens.spaceTouchTarget,
                  LifeOSTokens.spaceTouchTarget,
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceXs,
                ),
                foregroundColor: theme.colorScheme.onSurface,
              ),
              onPressed: sending
                  ? null
                  : () => unawaited(
                      ref
                          .read(coachThreadProvider.notifier)
                          .send(strings.askAboutReview),
                    ),
              child: Text(strings.askAboutReview),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryDayThumb extends StatelessWidget {
  const _MemoryDayThumb({required this.day, required this.strings});

  final MemoryDayView day;
  final FutureSelfStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final dateLabel = formatFutureSelfDate(context, day.date);
    final sentence = day.sentence.trim();
    final semanticLabel = sentence.isEmpty
        ? dateLabel
        : '$dateLabel · $sentence';
    final photoUrl = day.photoUrl;
    final hasNetworkPhoto =
        photoUrl != null &&
        (photoUrl.startsWith('http://') || photoUrl.startsWith('https://'));

    final Widget visual;
    if (hasNetworkPhoto) {
      visual = Image.network(
        photoUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PhotoFallback(),
      );
    } else if (day.hasPhoto) {
      visual = const _PhotoFallback();
    } else if (sentence.isNotEmpty) {
      visual = Icon(
        Icons.edit_note_rounded,
        size: LifeOSTokens.spaceMd,
        color: muted,
      );
    } else {
      visual = Icon(
        Icons.circle_outlined,
        size: LifeOSTokens.spaceSm,
        color: muted,
      );
    }

    final thumb = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: LifeOSTokens.spaceXl,
          height: LifeOSTokens.spaceXl,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs),
              border: Border.all(
                color: dark
                    ? LifeOSTokens.surfacesBorderSubtleDark
                    : LifeOSTokens.surfacesBorderSubtleLight,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs),
              child: Center(child: visual),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTabularText(
          day.date.day.toString(),
          style: theme.textTheme.labelSmall?.copyWith(color: muted),
        ),
      ],
    );
    final labelled = Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(child: thumb),
    );
    if (sentence.isEmpty) return labelled;
    return Tooltip(message: sentence, child: labelled);
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Icon(
      Icons.photo_camera_outlined,
      size: LifeOSTokens.spaceMd,
      color: LifeOsTheme.mutedText(theme.brightness),
    );
  }
}
