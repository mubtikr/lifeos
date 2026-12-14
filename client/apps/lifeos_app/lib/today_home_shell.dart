import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Visual states the Today shell can render (Doc 01 §8-3: all five shipped).
enum TodayViewState {
  /// Calm obsidian shimmer skeletons shaped like the real cards.
  loading,

  /// Purposeful empty guidance with one clear primary action.
  empty,

  /// The primary designed state.
  populated,

  /// Muted indicator that the local cache is serving data.
  offline,

  /// Calm human copy plus a one-tap retry.
  error,
}

/// Today home shell: the daily cockpit's five states.
class TodayHomeShell extends StatelessWidget {
  /// Creates the shell; defaults to the populated state.
  const TodayHomeShell({this.state = TodayViewState.populated, super.key});

  /// Which of the five mandatory states to render.
  final TodayViewState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceLg,
            LifeOSTokens.spaceMd,
            LifeOSTokens.spaceLg,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.todayGreeting,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: l10n.settingsTitle,
                  onPressed: () => context.push('/settings'),
                  icon: Icon(
                    Icons.settings_outlined,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            ..._body(context, l10n),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l10n) {
    final highlight = _highlightCard(context, l10n);
    final nextUp = _nextUpCard(l10n);
    return switch (state) {
      TodayViewState.loading => const [
        LoadingShimmer(),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 160),
      ],
      TodayViewState.empty => [nextUp],
      TodayViewState.populated => [
        const TemporalHorizonCard(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        highlight,
        const SizedBox(height: LifeOSTokens.spaceSm),
        nextUp,
      ],
      TodayViewState.offline => [
        const TemporalHorizonCard(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        OfflineBanner(message: l10n.offlineBanner),
        const SizedBox(height: LifeOSTokens.spaceSm),
        highlight,
      ],
      TodayViewState.error => [
        LifeOsCard(
          child: ErrorStateView(
            title: l10n.errorTitle,
            message: l10n.errorMessage,
            retryLabel: l10n.retry,
            onRetry: HapticFeedback.selectionClick,
          ),
        ),
      ],
    };
  }

  Widget _highlightCard(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    return LifeOsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.todayHighlight,
            style: theme.textTheme.labelLarge?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(l10n.highlightTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            label: l10n.enterLaserMode,
            onPressed: HapticFeedback.mediumImpact,
          ),
        ],
      ),
    );
  }

  Widget _nextUpCard(AppLocalizations l10n) {
    return LifeOsCard(
      child: EmptyStateView(
        title: l10n.nextUp,
        message: l10n.nothingScheduled,
        actionLabel: l10n.planDay,
        onAction: HapticFeedback.selectionClick,
        primary: false,
      ),
    );
  }
}
