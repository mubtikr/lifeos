/// Connected Wearable / DIY Webhook status card (Doc 03 §3.2, plan D10).
///
/// Renders only truthful states: the iOS HealthKit authorization verdict, the
/// other-platform guidance face, and the live DIY ingest endpoint with its
/// mandatory headers. No fake "synced" state exists while no connection
/// status endpoint ships (follow-up F4).
library;

import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Wearable and DIY webhook status card.
class WearableStatusCard extends StatelessWidget {
  /// Creates the wearable status card.
  const WearableStatusCard({
    required this.face,
    required this.usesHealthKit,
    required this.permissionGranted,
    required this.trends,
    required this.onConnect,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Whether the running platform has the iOS HealthKit host.
  final bool usesHealthKit;

  /// HealthKit authorization verdict: null unknown, false denied, true granted.
  final bool? permissionGranted;

  /// Trend bundle (carries the observed sample source when present).
  final HealthTrends? trends;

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
          Text(strings.wearableTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
                SizedBox(height: LifeOSTokens.spaceXs),
                LoadingShimmer(height: LifeOSTokens.spaceXl),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.wearableErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => _platformStatus(context),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _platformStatus(context),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.wearableIngestTitle,
          style: theme.textTheme.labelMedium,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.wearableIngestEndpoint,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.wearableIngestHint,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }

  Widget _platformStatus(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    if (!usesHealthKit) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.wearableOtherTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.wearableOtherMessage,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        ],
      );
    }
    final granted = permissionGranted ?? false;
    if (granted) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: LifeOSTokens.pillarHealth,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: LifeOSTokens.spaceXs),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  strings.wearableConnected,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (trends?.observedSource != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.wearableSource(trends!.observedSource!),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.wearableNeedsPermission,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.wearableConnectCta,
          onPressed: onConnect,
        ),
      ],
    );
  }
}
