/// Connected Wearable / DIY Webhook status card (Doc 03 §3.2, plan D10;
/// T-W3-01 real status + ingest token management).
///
/// Renders only truthful states: the real backend wearable status when
/// available, the iOS HealthKit authorization verdict, the other-platform
/// guidance face, and the DIY ingest endpoint with its mandatory headers
/// behind an Advanced disclosure. No fake "synced" state exists.
library;

import 'package:lifeos_app/features/health_habits/domain/health_today.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Wearable and DIY webhook status card.
class WearableStatusCard extends StatefulWidget {
  /// Creates the wearable status card.
  const WearableStatusCard({
    required this.face,
    required this.usesHealthKit,
    required this.permissionGranted,
    required this.trends,
    required this.onConnect,
    required this.onRetry,
    this.status,
    this.ingestToken,
    this.onCreateToken,
    this.onRevokeToken,
    this.onClearToken,
    this.tokenBusy = false,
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

  /// Backend wearable status (`GET /health/wearables/status`), when present.
  final WearableStatusView? status;

  /// Ephemeral newly-created ingest token (shown once).
  final WearableIngestToken? ingestToken;

  /// Creates a custom ingest token.
  final VoidCallback? onCreateToken;

  /// Revokes the active custom ingest token.
  final VoidCallback? onRevokeToken;

  /// Dismisses the ephemeral token from state.
  final VoidCallback? onClearToken;

  /// True while a token mutation is in flight.
  final bool tokenBusy;

  @override
  State<WearableStatusCard> createState() => _WearableStatusCardState();
}

class _WearableStatusCardState extends State<WearableStatusCard> {
  bool _advanced = false;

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
          switch (widget.face) {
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
              onRetry: widget.onRetry,
            ),
            HealthCardFace.empty ||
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
    final status = widget.status;
    final token = widget.ingestToken;
    final hasToken = token != null || (status?.ingestTokenActive ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _platformStatus(context),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Semantics(
          button: true,
          child: LifeOsTextButton(
            label: _advanced
                ? strings.lessToggle
                : strings.wearableAdvancedToggle,
            onPressed: () => setState(() => _advanced = !_advanced),
          ),
        ),
        if (_advanced) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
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
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.wearableTokenTitle,
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (token != null) ...[
            SelectableText(
              token.token,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.wearableTokenCreated,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ] else if (hasToken)
            Text(
              strings.wearableTokenActive,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            )
          else
            Text(
              strings.wearableTokenUnavailable,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              if (!hasToken &&
                  (widget.status?.available ?? true) &&
                  widget.onCreateToken != null)
                LifeOsTextButton(
                  label: strings.wearableTokenCta,
                  onPressed: widget.tokenBusy ? null : widget.onCreateToken,
                ),
              if (hasToken && widget.onRevokeToken != null)
                LifeOsTextButton(
                  label: strings.wearableTokenRevoke,
                  onPressed: widget.tokenBusy ? null : widget.onRevokeToken,
                ),
              if (token != null && widget.onClearToken != null)
                LifeOsTextButton(
                  label: strings.close,
                  onPressed: widget.onClearToken,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _platformStatus(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final status = widget.status;
    final lastSynced = status?.lastSyncedAt;
    if (status?.connected ?? false) {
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
                  lastSynced == null
                      ? strings.wearableConnected
                      : strings.wearableLastSynced(strings.clock(lastSynced)),
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (widget.trends?.observedSource != null ||
              status?.provider != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.wearableSource(
                widget.trends?.observedSource ?? status!.provider!,
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      );
    }
    if (!widget.usesHealthKit) {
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
    final granted = widget.permissionGranted ?? false;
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
          if (widget.trends?.observedSource != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.wearableSource(widget.trends!.observedSource!),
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
          onPressed: widget.onConnect,
        ),
      ],
    );
  }
}
