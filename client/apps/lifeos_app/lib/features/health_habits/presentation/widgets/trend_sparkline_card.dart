/// Sleep / HRV trend sparklines card (Doc 01 §5-34, TASK-303B plan D4).
library;

import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_numerals.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/trend_sparkline.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Sleep and HRV trend card with platform-gated guidance faces.
class TrendSparklineCard extends StatelessWidget {
  /// Creates the trends card.
  const TrendSparklineCard({
    required this.face,
    required this.trends,
    required this.usesHealthKit,
    required this.onConnect,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// On-device series, when available.
  final HealthTrends? trends;

  /// Whether the running platform has the iOS HealthKit host.
  final bool usesHealthKit;

  /// Connects HealthKit (permission request).
  final VoidCallback onConnect;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.trendsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceXl),
                SizedBox(height: LifeOSTokens.spaceXs),
                LoadingShimmer(height: LifeOSTokens.spaceXl),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.trendsErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => _guidance(context),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
        ],
      ),
    );
  }

  Widget _guidance(BuildContext context) {
    final strings = HealthStrings.of(context);
    if (usesHealthKit) {
      return EmptyStateView(
        title: strings.trendsEmptyIosTitle,
        message: strings.trendsEmptyIosMessage,
        actionLabel: strings.trendsConnectCta,
        onAction: onConnect,
        primary: false,
      );
    }
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.trendsOtherTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.trendsOtherMessage,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final data = trends;
    if (data == null || !data.hasData) return _guidance(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _seriesRow(
          context,
          label: strings.sleepLabel,
          series: data.sleepHours,
          unit: 'h',
          semantics: strings.trendsSemanticsSleep,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _seriesRow(
          context,
          label: strings.hrvLabel,
          series: data.hrvMs,
          unit: 'ms',
          semantics: strings.trendsSemanticsHrv,
        ),
        if (data.sleepHours.points.length < 2 || data.hrvMs.points.length < 2)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: LifeOSTokens.spaceXs,
            ),
            child: Text(
              strings.trendsNotEnough,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
        if (data.observedSource != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: LifeOSTokens.spaceXs,
            ),
            child: Text(
              strings.wearableSource(data.observedSource!),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
      ],
    );
  }

  Widget _seriesRow(
    BuildContext context, {
    required String label,
    required TrendSeries series,
    required String unit,
    required String Function(String latest, String? change) semantics,
  }) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    if (series.isNotEmpty == false) {
      return Text(
        '$label · ${strings.trendsNotEnough}',
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      );
    }
    final latest = series.latest ?? 0;
    final change = series.changePct;
    final latestText = latest.toStringAsFixed(1);
    final changeText = change == null
        ? null
        : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: theme.textTheme.bodySmall),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            HealthNumerals(
              '$latestText $unit',
              style: theme.textTheme.bodyMedium,
            ),
            if (changeText != null) ...[
              const SizedBox(width: LifeOSTokens.spaceXs),
              HealthNumerals(
                changeText,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TrendSparkline(
          points: series.points,
          semanticLabel: semantics(latestText, changeText),
        ),
      ],
    );
  }
}
