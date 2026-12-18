/// Prayer anchors row for the Horizon tab (TASK-205B).
///
/// Reuses the `lifeos_ui` [TemporalHorizonStrip] and the existing
/// `prayerHorizonProvider` snapshot — the prayer engine is never reinvented.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(prayerHorizonProvider);
    final content = switch (async) {
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => _strip(
        l10n,
        snapshot,
      ),
      AsyncData(value: PrayerHorizonEmpty()) ||
      AsyncLoading() ||
      AsyncError() => Text(
        l10n.horizonPrayerUnset,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
      AsyncData(value: PrayerHorizonFailureState()) => Text(
        l10n.horizonErrorGeneric,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
    };
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.horizonPrayerAnchors,
            style: theme.textTheme.labelLarge?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          content,
        ],
      ),
    );
  }

  Widget _strip(AppLocalizations l10n, PrayerHorizonSnapshot snapshot) {
    final clock = snapshot.clockTimes;
    final reference =
        now ?? cityWallClock(DateTime.now(), snapshot.city.utcOffsetSeconds);
    final data = TemporalHorizonData(
      anchors: [
        TemporalHorizonAnchor(label: l10n.prayerFajr, at: clock['fajr']!),
        TemporalHorizonAnchor(
          label: snapshot.schedule.isJumuah
              ? l10n.prayerJumuah
              : l10n.prayerDhuhr,
          at: clock['dhuhr']!,
        ),
        TemporalHorizonAnchor(label: l10n.prayerAsr, at: clock['asr']!),
        TemporalHorizonAnchor(label: l10n.prayerMaghrib, at: clock['maghrib']!),
        TemporalHorizonAnchor(label: l10n.prayerIsha, at: clock['isha']!),
        TemporalHorizonAnchor(label: l10n.prayerSleep, at: snapshot.sleepAt),
      ],
      now: reference,
      youAreHereLabel: l10n.youAreHere,
    );
    return TemporalHorizonStrip(data: data);
  }
}
