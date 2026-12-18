/// Horizon Tab: redesigned day timeline (T-W6-01; TASK-205B; Doc 02 §2.4).
///
/// One calm surface for the day: the header (title, date, tappable connector
/// status pill, refresh), the week strip with today highlighted, a two-column
/// layout on wide screens (Highlight + timeline on the left; prayer anchors,
/// screen-time ledger and ClickUp Work/Private queues on the right), and a
/// linear scroll on phones. All five mandatory states are explicit (Doc 01
/// §8-3): loading skeleton (static blocks under reduce-motion), empty (no
/// calendar vs connected-with-clear-day), populated, offline (cached + banner)
/// and calm retryable error. Every color, radius and spacing value comes from
/// [LifeOSTokens] (Doc 01 §8-1); copy comes from [HorizonStrings] (EN/AR).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_strings.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/calendar_connect_sheet.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/connector_status_pill.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/horizon_day_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/prayer_anchor_row.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/work_private_queues.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Horizon tab screen.
class HorizonScreen extends ConsumerWidget {
  /// Creates the screen.
  const HorizonScreen({this.now, super.key});

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  /// Width at which the layout splits into the timeline + side-rail columns.
  static const _wideBreakpoint = 840.0;

  /// Upper bound on content width on large windows.
  static const _contentMaxWidth = 1120.0;

  /// Width of the side rail on wide layouts.
  static const _railWidth = 320.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = HorizonStrings.of(context);
    final caps = ref.watch(platformCapabilitiesProvider);
    final async = ref.watch(horizonControllerProvider);
    final reference = now ?? DateTime.now();
    final state = async.value;
    final busy = state == null || state is HorizonLoading;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceMd,
          // Clear the floating capture button (Doc 01 §8-12 thumb zone).
          LifeOSTokens.spaceXl * 2,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  reference: reference,
                  status: _pillStatus(state),
                  refreshEnabled: !busy,
                  onRefresh: () => unawaited(
                    ref.read(horizonControllerProvider.notifier).refresh(),
                  ),
                  onOpenConnectors: () =>
                      unawaited(showCalendarConnectSheet(context)),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                _WeekStrip(reference: reference),
                const SizedBox(height: LifeOSTokens.spaceSm),
                switch (async) {
                  AsyncData(value: HorizonLoading()) => _loading(
                    context,
                    strings,
                  ),
                  AsyncData(value: HorizonError()) => _error(
                    context,
                    strings,
                    onRetry: () => unawaited(
                      ref.read(horizonControllerProvider.notifier).refresh(),
                    ),
                  ),
                  AsyncData(value: HorizonEmpty(:final timeline)) => _empty(
                    context,
                    strings,
                    caps,
                    timeline,
                  ),
                  AsyncData(value: HorizonPopulated(:final timeline)) =>
                    _loaded(
                      context,
                      strings,
                      timeline,
                      offline: false,
                    ),
                  AsyncData(value: HorizonOffline(:final timeline)) => _loaded(
                    context,
                    strings,
                    timeline,
                    offline: true,
                  ),
                  AsyncError() => _error(
                    context,
                    strings,
                    onRetry: () => unawaited(
                      ref.read(horizonControllerProvider.notifier).refresh(),
                    ),
                  ),
                  _ => _loading(context, strings),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  ConnectorPillStatus _pillStatus(HorizonState? state) {
    if (state == null || state is HorizonLoading) {
      return ConnectorPillStatus.checking;
    }
    final status = state.googleStatus;
    if (status.connected && status.needsReconnect) {
      return ConnectorPillStatus.reconnect;
    }
    final appleAllowed = switch (state) {
      HorizonPopulated(:final timeline) ||
      HorizonEmpty(:final timeline) ||
      HorizonOffline(:final timeline) => timeline.appleCalendarAllowed,
      HorizonLoading() || HorizonError() => false,
    };
    if ((status.connected && !status.needsReconnect) || appleAllowed) {
      return ConnectorPillStatus.connected;
    }
    return ConnectorPillStatus.disconnected;
  }

  Widget _loading(BuildContext context, HorizonStrings strings) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    Widget block(double height) => reduceMotion
        ? _StaticBlock(height: height, dark: dark)
        : LoadingShimmer(height: height);
    return Semantics(
      container: true,
      liveRegion: true,
      label: strings.loadingSemantics,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            block(88),
            const SizedBox(height: LifeOSTokens.spaceSm),
            block(160),
            const SizedBox(height: LifeOSTokens.spaceSm),
            block(96),
            const SizedBox(height: LifeOSTokens.spaceSm),
            block(96),
          ],
        ),
      ),
    );
  }

  Widget _error(
    BuildContext context,
    HorizonStrings strings, {
    required VoidCallback onRetry,
  }) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.errorTitle,
        message: strings.errorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
    );
  }

  Widget _empty(
    BuildContext context,
    HorizonStrings strings,
    PlatformCapabilities caps,
    HorizonTimeline timeline,
  ) {
    final connected = timeline.hasConnectedCalendar;
    final face = LifeOsSurface(
      child: connected
          ? EmptyStateView(
              title: strings.connectedClearTitle,
              message: strings.connectedClearMessage,
              actionLabel: strings.manageCalendarsCta,
              onAction: () => unawaited(showCalendarConnectSheet(context)),
              primary: false,
            )
          : EmptyStateView(
              title: strings.emptyTitle,
              message: caps.canUseAppleCalendar
                  ? strings.emptyMessageWithApple
                  : strings.emptyMessage,
              actionLabel: strings.emptyConnectCta,
              onAction: () => unawaited(showCalendarConnectSheet(context)),
            ),
    );
    final highlight = _HighlightBlock(
      title: timeline.highlightTitle,
      start: timeline.highlightStart,
      end: timeline.highlightEnd,
    );
    final ledger = (timeline.telemetry?.hasData ?? false)
        ? _FocusLedger(telemetry: timeline.telemetry)
        : null;
    final prayer = PrayerAnchorRow(now: now);
    final queues = WorkPrivateQueues(timeline: timeline, now: now);
    final mobile = <Widget>[
      face,
      const SizedBox(height: LifeOSTokens.spaceSm),
      highlight,
      const SizedBox(height: LifeOSTokens.spaceSm),
      prayer,
      if (ledger != null) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        ledger,
      ],
      const SizedBox(height: LifeOSTokens.spaceSm),
      queues,
    ];
    final left = <Widget>[
      face,
      const SizedBox(height: LifeOSTokens.spaceSm),
      highlight,
      if (ledger != null) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        ledger,
      ],
    ];
    final right = <Widget>[
      prayer,
      const SizedBox(height: LifeOSTokens.spaceSm),
      queues,
    ];
    return _responsive(mobile: mobile, left: left, right: right);
  }

  Widget _loaded(
    BuildContext context,
    HorizonStrings strings,
    HorizonTimeline timeline, {
    required bool offline,
  }) {
    final highlight = _HighlightBlock(
      title: timeline.highlightTitle,
      start: timeline.highlightStart,
      end: timeline.highlightEnd,
    );
    final dayTimeline = HorizonDayTimeline(timeline: timeline, now: now);
    final ledger = _FocusLedger(telemetry: timeline.telemetry);
    final prayer = PrayerAnchorRow(now: now);
    final queues = WorkPrivateQueues(timeline: timeline, now: now);
    final banner = offline ? _offlineBanner(strings, timeline) : null;
    final mobile = <Widget>[
      highlight,
      const SizedBox(height: LifeOSTokens.spaceSm),
      prayer,
      const SizedBox(height: LifeOSTokens.spaceSm),
      dayTimeline,
      const SizedBox(height: LifeOSTokens.spaceSm),
      ledger,
      const SizedBox(height: LifeOSTokens.spaceSm),
      queues,
    ];
    final left = <Widget>[
      highlight,
      const SizedBox(height: LifeOSTokens.spaceSm),
      dayTimeline,
      const SizedBox(height: LifeOSTokens.spaceSm),
      ledger,
    ];
    final right = <Widget>[
      prayer,
      const SizedBox(height: LifeOSTokens.spaceSm),
      queues,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (banner != null) ...[
          banner,
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        _responsive(mobile: mobile, left: left, right: right),
      ],
    );
  }

  Widget _offlineBanner(HorizonStrings strings, HorizonTimeline timeline) {
    final cachedAt = timeline.cachedAt;
    final message = cachedAt == null
        ? strings.offlineBanner
        : '${strings.offlineBanner} · '
              '${strings.offlineUpdatedAt(
                horizonClock(cachedAt, isArabic: strings.isArabic),
              )}';
    return OfflineBanner(message: message);
  }

  Widget _responsive({
    required List<Widget> mobile,
    required List<Widget> left,
    required List<Widget> right,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _wideBreakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: left,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceMd),
              SizedBox(
                width: _railWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: right,
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: mobile,
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.reference,
    required this.status,
    required this.refreshEnabled,
    required this.onRefresh,
    required this.onOpenConnectors,
  });

  final DateTime reference;
  final ConnectorPillStatus status;
  final bool refreshEnabled;
  final VoidCallback onRefresh;
  final VoidCallback onOpenConnectors;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final label = switch (status) {
      ConnectorPillStatus.checking => strings.connectorChecking,
      ConnectorPillStatus.connected => strings.connectorConnected,
      ConnectorPillStatus.reconnect => strings.connectorReconnect,
      ConnectorPillStatus.disconnected => strings.connectorNotConnected,
    };
    final date =
        '${strings.todayLabel} · '
        '${horizonDate(reference, isArabic: strings.isArabic)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  strings.title,
                  style: theme.textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            ConnectorStatusPill(
              status: status,
              label: label,
              hint: strings.connectorPillHint,
              onTap: onOpenConnectors,
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                date,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ),
            IconButton(
              tooltip: strings.refresh,
              icon: const Icon(Icons.refresh),
              onPressed: refreshEnabled ? onRefresh : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.reference});

  final DateTime reference;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final today = DateTime(reference.year, reference.month, reference.day);
    final days = [
      for (var offset = 0; offset < 7; offset++)
        DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - 1) + offset,
        ),
    ];
    return Row(
      key: const ValueKey('horizon_week_strip'),
      children: [
        for (final day in days)
          Expanded(
            child: Builder(
              builder: (context) {
                final isToday =
                    day.year == today.year &&
                    day.month == today.month &&
                    day.day == today.day;
                final weekday = horizonWeekdayShort(
                  day,
                  isArabic: strings.isArabic,
                );
                final number = horizonDigits(
                  '${day.day}',
                  isArabic: strings.isArabic,
                );
                final onAccent = isToday
                    ? LifeOSTokens.textOnAccentDark
                    : theme.colorScheme.onSurface;
                return Semantics(
                  selected: isToday,
                  label: '$weekday $number',
                  excludeSemantics: true,
                  child: Container(
                    margin: const EdgeInsetsDirectional.symmetric(
                      horizontal: LifeOSTokens.spaceXs / 4,
                    ),
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: LifeOSTokens.spaceXs,
                    ),
                    decoration: BoxDecoration(
                      color: isToday
                          ? LifeOSTokens.pillarHighlight
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusCardMacos,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          weekday,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isToday ? onAccent : muted,
                          ),
                        ),
                        const SizedBox(height: LifeOSTokens.spaceXs / 4),
                        LifeOsTabularText(
                          number,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: onAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _StaticBlock extends StatelessWidget {
  const _StaticBlock({required this.height, required this.dark});

  final double height;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
      ),
    );
  }
}

/// Today's Highlight block with the Dawn Gold accent (Doc 01 §3-B).
class _HighlightBlock extends StatelessWidget {
  const _HighlightBlock({required this.title, this.start, this.end});

  final String? title;
  final DateTime? start;
  final DateTime? end;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final hasTitle = title != null && title!.trim().isNotEmpty;
    final range = start != null && end != null
        ? horizonClockRange(start!, end!, isArabic: strings.isArabic)
        : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarHighlight.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: const BorderDirectional(
          start: BorderSide(
            color: LifeOSTokens.pillarHighlight,
            width: LifeOSTokens.spaceUnit / 2,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.highlightTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: dark
                    ? LifeOSTokens.pillarHighlight
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceUnit / 2),
            Text(
              hasTitle ? title! : strings.noHighlight,
              style: hasTitle
                  ? theme.textTheme.titleMedium
                  : theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
            if (hasTitle && range != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                range,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Screen-time ledger: deep work / maintenance / drift spans + focus score.
class _FocusLedger extends StatelessWidget {
  const _FocusLedger({required this.telemetry});

  final HorizonTelemetry? telemetry;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final data = telemetry;
    final hasData = data != null && data.hasData;
    final accent = dark
        ? LifeOSTokens.pillarHighlight
        : LifeOSTokens.textPrimaryLight;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.telemetryTitle,
            style: theme.textTheme.labelLarge?.copyWith(color: secondary),
          ),
          if (data?.laserActive ?? false) ...[
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: LifeOSTokens.spaceSm,
                  color: accent,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs / 2),
                Expanded(
                  child: Text(
                    strings.laserActive,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (!hasData)
            Text(
              strings.noTelemetry,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            )
          else ...[
            _LedgerRow(
              label: strings.deepWork,
              value: horizonSpan(
                Duration(seconds: data.deepWorkSeconds),
                isArabic: strings.isArabic,
              ),
            ),
            _LedgerRow(
              label: strings.workMaintenance,
              value: horizonSpan(
                Duration(seconds: data.maintenanceSeconds),
                isArabic: strings.isArabic,
              ),
            ),
            _LedgerRow(
              label: strings.drift,
              value: horizonSpan(
                Duration(seconds: data.driftSeconds),
                isArabic: strings.isArabic,
              ),
            ),
            if (data.focusScore != null)
              _LedgerRow(
                label: strings.focusScoreLabel,
                value: horizonDigits(
                  '${data.focusScore}',
                  isArabic: strings.isArabic,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceXs / 2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          LifeOsTabularText(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
