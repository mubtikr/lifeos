/// Prayer anchors card for the Horizon tab (TASK-205B; T-W6-01; H-P1-4).
///
/// Reuses the `lifeos_ui` [TemporalHorizonStrip] and the existing
/// `prayerHorizonProvider` snapshot — the prayer engine is never reinvented.
/// Loading renders a calm skeleton (never the "choose city" text), the empty
/// face makes "Choose city" a real button that opens the city picker, and the
/// populated face adds the next anchor + awake-left countdown in the active
/// locale.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_strings.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/city_picker_sheet.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Prayer-anchor card embedded in the Horizon timeline.
class PrayerAnchorRow extends ConsumerWidget {
  /// Creates the row.
  const PrayerAnchorRow({this.now, super.key});

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(prayerHorizonProvider);
    final populated = switch (async) {
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => snapshot,
      _ => null,
    };
    final content = switch (async) {
      AsyncLoading() => const LoadingShimmer(height: 88),
      AsyncError() => _Message(
        text: strings.prayerError,
        actionLabel: strings.retry,
        onAction: () =>
            unawaited(ref.read(prayerHorizonProvider.notifier).refresh()),
      ),
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => _Populated(
        snapshot: snapshot,
        now: now,
      ),
      AsyncData(value: PrayerHorizonEmpty()) => _Message(
        text: strings.prayerUnset,
        actionLabel: strings.chooseCityCta,
        onAction: () => unawaited(showPrayerCityPicker(context, ref)),
      ),
      AsyncData(value: PrayerHorizonFailureState()) => _Message(
        text: strings.prayerError,
        actionLabel: strings.retry,
        onAction: () =>
            unawaited(ref.read(prayerHorizonProvider.notifier).refresh()),
      ),
    };
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.prayerAnchorsTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
              if (populated != null)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, LifeOSTokens.spaceTouchTarget),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: LifeOSTokens.spaceXs,
                    ),
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                  ),
                  onPressed: () =>
                      unawaited(showPrayerCityPicker(context, ref)),
                  child: Text(strings.changeCityCta),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          content,
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        LifeOsTextButton(label: actionLabel, onPressed: onAction),
      ],
    );
  }
}

class _Populated extends StatelessWidget {
  const _Populated({required this.snapshot, this.now});

  final PrayerHorizonSnapshot snapshot;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final clock = snapshot.clockTimes;
    final reference =
        now ?? cityWallClock(DateTime.now(), snapshot.city.utcOffsetSeconds);
    final dhuhrLabel = snapshot.schedule.isJumuah
        ? strings.prayerJumuah
        : strings.prayerDhuhr;
    final anchors = <(String, DateTime)>[
      (strings.prayerFajr, clock['fajr']!),
      (dhuhrLabel, clock['dhuhr']!),
      (strings.prayerAsr, clock['asr']!),
      (strings.prayerMaghrib, clock['maghrib']!),
      (strings.prayerIsha, clock['isha']!),
      (strings.prayerSleep, snapshot.sleepAt),
    ];
    (String, DateTime)? next;
    for (final anchor in anchors) {
      if (anchor.$2.isAfter(reference)) {
        next = anchor;
        break;
      }
    }
    final remaining = snapshot.sleepAt.difference(reference);
    final awake = remaining.isNegative ? Duration.zero : remaining;
    final data = TemporalHorizonData(
      anchors: [
        for (final anchor in anchors)
          TemporalHorizonAnchor(label: anchor.$1, at: anchor.$2),
      ],
      now: reference,
      youAreHereLabel: strings.prayerAnchorsTitle,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TemporalHorizonStrip(data: data),
        if (next != null || awake > Duration.zero) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceSm,
            runSpacing: LifeOSTokens.spaceXs / 2,
            children: [
              if (next != null)
                Text(
                  strings.nextPrayer(
                    next.$1,
                    horizonClock(next.$2, isArabic: strings.isArabic),
                  ),
                  style: theme.textTheme.labelMedium,
                ),
              if (awake > Duration.zero)
                Text(
                  strings.awakeLeft(
                    horizonSpan(awake, isArabic: strings.isArabic),
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(color: muted),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
