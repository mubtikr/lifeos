/// Today Home's Temporal Horizon card (TASK-102, D10).
///
/// A self-contained provider-driven card so the constructor-state shell needs
/// only one insertion per branch. Implements all five mandatory states
/// (Doc 01 §8-3): loading shimmer shaped like the strip, purposeful empty
/// guidance with one CTA, the populated strip, the offline banner, and a calm
/// retryable error.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/fasted_buffer_pill.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/city_picker_sheet.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The prayer-anchor strip card for the Today shell.
class TemporalHorizonCard extends ConsumerWidget {
  /// Creates the card.
  const TemporalHorizonCard({
    this.isOffline = false,
    this.now,
    this.live = true,
    super.key,
  });

  /// True when the device reports no connectivity (cached-mode banner).
  final bool isOffline;

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  /// Whether the countdown advances once per minute.
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(prayerHorizonProvider);
    final regimenAsync = ref.watch(regimenStackControllerProvider);
    final buffer = switch (regimenAsync) {
      AsyncData<RegimenStackState>(:final value) =>
        value is RegimenStackData ? value.buffer : null,
      _ => null,
    };

    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.horizonTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
              if (async case AsyncData(value: PrayerHorizonPopulated()))
                Flexible(
                  child: LifeOsTextButton(
                    label: l10n.horizonChangeCity,
                    onPressed: () => showPrayerCityPicker(context, ref),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          _content(context, ref, l10n, async, buffer),
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<PrayerHorizonState> async,
    RegimenBufferView? buffer,
  ) {
    final content = switch (async) {
      AsyncLoading() => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LoadingShimmer(height: 16),
          SizedBox(height: LifeOSTokens.spaceXs),
          LoadingShimmer(height: 72),
        ],
      ),
      AsyncError() => ErrorStateView(
        title: l10n.horizonErrorTitle,
        message: l10n.horizonErrorGeneric,
        retryLabel: l10n.retry,
        onRetry: () => ref.read(prayerHorizonProvider.notifier).refresh(),
      ),
      AsyncData(value: PrayerHorizonEmpty()) => EmptyStateView(
        title: l10n.horizonEmptyTitle,
        message: l10n.horizonEmptyMessage,
        actionLabel: l10n.horizonChooseCity,
        onAction: () => showPrayerCityPicker(context, ref),
        // Today Home already shows one Dawn Gold CTA (Doc 01 §8-7), so the
        // horizon's action is the quiet secondary button.
        primary: false,
      ),
      AsyncData(value: PrayerHorizonFailureState(:final failure)) =>
        ErrorStateView(
          title: l10n.horizonErrorTitle,
          message: failure == PrayerHorizonFailure.polarDayNight
              ? l10n.horizonErrorPolar
              : l10n.horizonErrorGeneric,
          retryLabel: l10n.retry,
          onRetry: () => ref.read(prayerHorizonProvider.notifier).refresh(),
        ),
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => _populated(
        context,
        l10n,
        snapshot,
        buffer,
      ),
    };
    if (!isOffline) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OfflineBanner(message: l10n.horizonOfflineBanner),
        const SizedBox(height: LifeOSTokens.spaceXs),
        content,
      ],
    );
  }

  Widget _populated(
    BuildContext context,
    AppLocalizations l10n,
    PrayerHorizonSnapshot snapshot,
    RegimenBufferView? buffer,
  ) {
    final theme = Theme.of(context);
    final clock = snapshot.clockTimes;
    // Anchors are the city's wall clock; the marker and countdown must use
    // the same clock, not the device's (a traveler still prays Cairo time).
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
        TemporalHorizonAnchor(
          label: l10n.prayerMaghrib,
          at: clock['maghrib']!,
        ),
        TemporalHorizonAnchor(label: l10n.prayerIsha, at: clock['isha']!),
        TemporalHorizonAnchor(
          label: l10n.prayerSleep,
          at: snapshot.sleepAt,
        ),
      ],
      now: reference,
      youAreHereLabel: l10n.youAreHere,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (snapshot.schedule.isRamadan) ...[
          _RamadanBadge(label: l10n.ramadanSchedule),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (buffer != null) ...[
          // Fasted coffee/meal buffer countdown pill (TASK-304B, Doc 07
          // §6.7-60) — Vitality Emerald, ticking once per minute.
          FastedBufferPill(
            buffer: buffer,
            tick: live,
            clock: now == null ? null : () => now!,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        TemporalHorizonStrip(data: data),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          children: [
            Expanded(
              child: AwakeCountdown(
                sleepAt: snapshot.sleepAt,
                now: reference,
                tick: live,
                // The ticker must advance on the city clock, not the device's.
                clock: () => cityWallClock(
                  DateTime.now(),
                  snapshot.city.utcOffsetSeconds,
                ),
                format: (remaining) =>
                    l10n.awakeLeft(formatAwakeRemaining(remaining)),
              ),
            ),
            Text(
              _cityName(snapshot.city, Localizations.localeOf(context)),
              style: theme.textTheme.labelMedium?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static String _cityName(LifeOsCity city, Locale locale) =>
      locale.languageCode == 'ar' ? city.nameAr : city.nameEn;
}

/// The wall clock of a city at [instant], as a local-flagged [DateTime] so it
/// compares directly with the engine's minute anchors.
DateTime cityWallClock(DateTime instant, int utcOffsetSeconds) {
  final shifted = instant.toUtc().add(Duration(seconds: utcOffsetSeconds));
  return DateTime(
    shifted.year,
    shifted.month,
    shifted.day,
    shifted.hour,
    shifted.minute,
  );
}

/// Muted Sanctuary-Teal badge marking the Ramadan schedule (calm, no pulse).
class _RamadanBadge extends StatelessWidget {
  const _RamadanBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarSpiritual.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: LifeOSTokens.pillarSpiritual,
          ),
        ),
      ),
    );
  }
}
