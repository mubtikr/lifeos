/// Today Home's Temporal Horizon card (TASK-102, D10; T-W4-02).
///
/// A self-contained provider-driven card so the constructor-state shell needs
/// only one insertion per branch. Implements all five mandatory states
/// (Doc 01 §8-3): loading shimmer shaped like the strip, purposeful empty
/// guidance with one CTA, the populated strip, the offline banner, and a calm
/// retryable error. T-W4-02 adds the next-prayer countdown, an expandable day
/// schedule with live status, localized clock/countdown digits and the wide
/// desktop timeline header.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/fasted_buffer_pill.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/l10n/prayer_strings.dart';
import 'package:lifeos_app/features/spiritual/presentation/city_picker_sheet.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The prayer-anchor strip card for the Today shell.
class TemporalHorizonCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const TemporalHorizonCard({
    this.isOffline = false,
    this.now,
    this.live = true,
    this.initiallyExpanded = false,
    super.key,
  });

  /// True when the device reports no connectivity (cached-mode banner).
  final bool isOffline;

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  /// Whether the countdown advances once per minute.
  final bool live;

  /// Whether the day schedule starts expanded (goldens/tests).
  final bool initiallyExpanded;

  @override
  ConsumerState<TemporalHorizonCard> createState() =>
      _TemporalHorizonCardState();
}

class _TemporalHorizonCardState extends ConsumerState<TemporalHorizonCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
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
                    onPressed: () => showPrayerCityPicker(context),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          _content(context, l10n, async, buffer),
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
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
        onAction: () => showPrayerCityPicker(context),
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
    if (!widget.isOffline) return content;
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
    final strings = PrayerStrings.of(context);
    final clock = snapshot.clockTimes;
    // Anchors are the city's wall clock; the marker and countdown must use
    // the same clock, not the device's (a traveler still prays Cairo time).
    final reference =
        widget.now ?? cityWallClock(DateTime.now(), snapshot.utcOffsetSeconds);
    final schedule = _scheduleEntries(l10n, snapshot);
    final nextEntry = _nextPrayer(reference, schedule);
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
    final method = snapshot.method;
    final methodName = strings.methodLabel(method);
    final cityName = _cityName(snapshot.city, Localizations.localeOf(context));

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 620;
        final strip = TemporalHorizonStrip(data: data);
        final status = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (buffer != null) ...[
              // Fasted coffee/meal buffer countdown pill (TASK-304B, Doc 07
              // §6.7-60) — Vitality Emerald, ticking once per minute.
              FastedBufferPill(
                buffer: buffer,
                tick: widget.live,
                clock: widget.now == null ? null : () => widget.now!,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
            ],
            if (nextEntry != null) ...[
              Text(
                strings.nextPrayerLine(
                  nextEntry.name,
                  nextEntry.at.difference(reference),
                ),
                key: const ValueKey<String>('horizon-next-prayer'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: LifeOSTokens.pillarSpiritual,
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
            ],
            AwakeCountdown(
              sleepAt: snapshot.sleepAt,
              now: reference,
              tick: widget.live,
              // The ticker must advance on the city clock, not the device's.
              clock: () => cityWallClock(
                DateTime.now(),
                snapshot.utcOffsetSeconds,
              ),
              format: (remaining) =>
                  l10n.awakeLeft(strings.formatCountdown(remaining)),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  cityName,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                ),
                Text(
                  '· $methodName',
                  key: const ValueKey<String>('horizon-method'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                ),
              ],
            ),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (snapshot.schedule.isRamadan) ...[
              _RamadanBadge(label: l10n.ramadanSchedule),
              const SizedBox(height: LifeOSTokens.spaceXs),
            ],
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: strip),
                  const SizedBox(width: LifeOSTokens.spaceMd),
                  Expanded(flex: 2, child: status),
                ],
              )
            else ...[
              strip,
              const SizedBox(height: LifeOSTokens.spaceXs),
              status,
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              key: const ValueKey<String>('horizon-toggle-schedule'),
              label: _expanded ? strings.hideSchedule : strings.showSchedule,
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
            if (_expanded)
              _schedule(
                context,
                strings,
                reference,
                schedule,
                nextEntry,
              ),
          ],
        );
      },
    );
  }

  Widget _schedule(
    BuildContext context,
    PrayerStrings strings,
    DateTime reference,
    List<_PrayerEntry> entries,
    _PrayerEntry? nextEntry,
  ) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      key: const ValueKey<String>('horizon-schedule'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries)
          Semantics(
            label: strings.scheduleRowSemantics(
              entry.name,
              strings.formatClock(entry.at),
              _statusLabel(strings, reference, entry, nextEntry),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(entry.name, style: theme.textTheme.bodyMedium),
                  ),
                  LifeOsTabularText(
                    strings.formatClock(entry.at),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  SizedBox(
                    width: 72,
                    child: Text(
                      _statusLabel(strings, reference, entry, nextEntry),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: entry == nextEntry
                            ? LifeOSTokens.pillarSpiritual
                            : secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _statusLabel(
    PrayerStrings strings,
    DateTime reference,
    _PrayerEntry entry,
    _PrayerEntry? nextEntry,
  ) {
    if (entry == nextEntry) return strings.statusNext;
    return entry.at.isAfter(reference)
        ? strings.statusUpcoming
        : strings.statusPassed;
  }

  List<_PrayerEntry> _scheduleEntries(
    AppLocalizations l10n,
    PrayerHorizonSnapshot snapshot,
  ) {
    final clock = snapshot.clockTimes;
    return [
      _PrayerEntry(l10n.prayerFajr, clock['fajr']!),
      _PrayerEntry(
        snapshot.schedule.isJumuah ? l10n.prayerJumuah : l10n.prayerDhuhr,
        clock['dhuhr']!,
      ),
      _PrayerEntry(l10n.prayerAsr, clock['asr']!),
      _PrayerEntry(l10n.prayerMaghrib, clock['maghrib']!),
      _PrayerEntry(l10n.prayerIsha, clock['isha']!),
      _PrayerEntry(l10n.prayerSleep, snapshot.sleepAt),
    ];
  }

  _PrayerEntry? _nextPrayer(DateTime reference, List<_PrayerEntry> entries) {
    for (final entry in entries) {
      if (entry.at.isAfter(reference)) return entry;
    }
    return null;
  }

  static String _cityName(LifeOsCity city, Locale locale) =>
      locale.languageCode == 'ar' ? city.nameAr : city.nameEn;
}

class _PrayerEntry {
  const _PrayerEntry(this.name, this.at);

  final String name;
  final DateTime at;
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
