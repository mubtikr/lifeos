/// Horizon Tab: calendar & ClickUp unified timeline (TASK-205B; Doc 02 §2.4).
///
/// Shows prayer anchors, external busy blocks, today's Highlight and the
/// Work vs Private ClickUp queues. All five mandatory states are explicit
/// (Doc 01 §8-3); every value comes from [LifeOSTokens] (Doc 01 §8-1).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/calendar_connect_sheet.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/connector_status_pill.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/horizon_day_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/prayer_anchor_row.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/work_private_queues.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Horizon tab screen.
class HorizonScreen extends ConsumerWidget {
  /// Creates the screen.
  const HorizonScreen({this.now, super.key});

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(horizonControllerProvider);
    final timeline = switch (async) {
      AsyncData(value: HorizonPopulated(:final timeline)) => timeline,
      AsyncData(value: HorizonOffline(:final timeline)) => timeline,
      _ => null,
    };
    return SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceLg,
          LifeOSTokens.spaceMd,
          // Clear the floating capture button (Doc 01 §8-12 thumb zone).
          LifeOSTokens.spaceXl * 2,
        ),
        children: [
          _header(context, l10n, theme, timeline),
          const SizedBox(height: LifeOSTokens.spaceSm),
          ..._body(context, ref, l10n, async),
        ],
      ),
    );
  }

  Widget _header(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    HorizonTimeline? timeline,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(l10n.tabHorizon, style: theme.textTheme.headlineSmall),
        ),
        if (timeline != null)
          ConnectorStatusPill(
            connected:
                timeline.googleConnected || timeline.appleCalendarAllowed,
            label: timeline.googleConnected || timeline.appleCalendarAllowed
                ? l10n.horizonConnectedPill
                : l10n.horizonNotConnectedPill,
          ),
      ],
    );
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<HorizonState> async,
  ) {
    return switch (async) {
      AsyncLoading() || AsyncData(value: HorizonLoading()) => const [
        // Skeleton geometry matches the real timeline layout (Doc 01 §8-3).
        LoadingShimmer(height: 88),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 160),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 96),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 96),
      ],
      AsyncData(value: HorizonError()) || AsyncError() => [
        LifeOsSurface(
          child: ErrorStateView(
            title: l10n.horizonTabErrorTitle,
            message: l10n.horizonTabErrorMessage,
            retryLabel: l10n.retry,
            onRetry: () =>
                ref.read(horizonControllerProvider.notifier).refresh(),
          ),
        ),
      ],
      AsyncData(value: HorizonEmpty()) => [
        LifeOsSurface(
          child: EmptyStateView(
            title: l10n.horizonTabEmptyTitle,
            message: l10n.horizonTabEmptyMessage,
            actionLabel: l10n.horizonConnectCta,
            onAction: () => showCalendarConnectSheet(context),
          ),
        ),
      ],
      AsyncData(value: HorizonOffline(:final timeline)) => [
        OfflineBanner(message: l10n.offlineBanner),
        const SizedBox(height: LifeOSTokens.spaceSm),
        ..._timeline(context, ref, l10n, timeline),
      ],
      AsyncData(value: HorizonPopulated(:final timeline)) => _timeline(
        context,
        ref,
        l10n,
        timeline,
      ),
    };
  }

  List<Widget> _timeline(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    HorizonTimeline timeline,
  ) {
    return [
      _HighlightBlock(title: timeline.highlightTitle),
      const SizedBox(height: LifeOSTokens.spaceSm),
      PrayerAnchorRow(now: now),
      const SizedBox(height: LifeOSTokens.spaceSm),
      HorizonDayTimeline(timeline: timeline),
      const SizedBox(height: LifeOSTokens.spaceSm),
      WorkPrivateQueues(timeline: timeline),
    ];
  }
}

/// Today's Highlight block with the Dawn Gold accent (Doc 01 §3-B).
class _HighlightBlock extends StatelessWidget {
  const _HighlightBlock({required this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hasTitle = title != null && title!.isNotEmpty;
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
              l10n.horizonHighlightTitle,
              style: theme.textTheme.labelMedium?.copyWith(
                color: LifeOSTokens.pillarHighlight,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceUnit / 2),
            Text(
              hasTitle ? title! : l10n.horizonNoHighlight,
              style: hasTitle
                  ? theme.textTheme.titleMedium
                  : theme.textTheme.bodyMedium?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
