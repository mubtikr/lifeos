/// macOS Drift Interceptor Banner (TASK-107; Doc 01 §6B, Doc 04 §7).
///
/// Triggered by the macOS daemon when telemetry logs ≥10 minutes on drift
/// domains while today's Highlight is incomplete. Shows the user's
/// Anti-Vision + 1-click "Close Tab & Resume Highlight" with a single Dawn
/// Gold CTA (Doc 01 §8-7). Implements all five mandatory states (Doc 01 §8-3)
/// with directional RTL spacing (Doc 01 §8-11) and tokens only (rule 1).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/application/laser_sync_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_app/features/focus_shield/presentation/widgets/anti_vision_quote_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_bridge/native_bridge.dart';

/// The five render states of the banner.
enum DriftBannerPhase {
  /// Obsidian shimmer matching the populated geometry.
  loading,

  /// Anti-Vision + Highlight + Close Tab & Resume CTA.
  populated,

  /// No Anti-Vision narrative captured yet.
  empty,

  /// Last synced context shown muted while offline.
  offline,

  /// Calm error with 1-tap Retry.
  error,
}

/// Obsidian shimmer skeleton height derived from tokens.
const double _quoteShimmerHeight = LifeOSTokens.spaceXl + LifeOSTokens.spaceSm;

/// Pure, state-driven banner body (used by the live screen and goldens).
class DriftBannerView extends StatelessWidget {
  /// Creates the banner view.
  const DriftBannerView({
    required this.phase,
    this.driftContext,
    this.onResume,
    this.onRetry,
    this.onPrimaryAction,
    super.key,
  });

  /// Which of the five states to render.
  final DriftBannerPhase phase;

  /// Loaded drift context, when available.
  final DriftContext? driftContext;

  /// Resume-only callback (Empty/Offline faces).
  final VoidCallback? onResume;

  /// Retry callback (Error face).
  final VoidCallback? onRetry;

  /// Close Tab & Resume Highlight callback (Populated/Offline faces).
  final VoidCallback? onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final strings = FocusShieldStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;

    return Semantics(
      container: true,
      label: strings.driftBannerSemanticsLabel(strings.driftBannerTitle),
      child: Container(
        width: LifeOSTokens.driftBannerWidth,
        decoration: BoxDecoration(
          color: elevated,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          border: Border.all(color: border),
        ),
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: LifeOSTokens.spaceMd,
                  color: LifeOSTokens.statusWarning,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    strings.driftBannerTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            ..._body(context, theme, strings, dark),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    ThemeData theme,
    FocusShieldStrings strings,
    bool dark,
  ) {
    switch (phase) {
      case DriftBannerPhase.loading:
        return const [
          LoadingShimmer(height: _quoteShimmerHeight),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
        ];
      case DriftBannerPhase.empty:
        return [
          Text(
            strings.driftEmptyTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              color: dark
                  ? LifeOSTokens.textPrimaryDark
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.driftEmptyMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.textSecondaryDark
                  : LifeOSTokens.textSecondaryLight,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            label: strings.resumeHighlight,
            onPressed: onResume,
          ),
        ];
      case DriftBannerPhase.error:
        return [
          ErrorStateView(
            title: strings.driftErrorTitle,
            message: strings.driftErrorMessage,
            retryLabel: strings.driftRetry,
            onRetry: onRetry,
          ),
        ];
      case DriftBannerPhase.populated:
      case DriftBannerPhase.offline:
        final quote = driftContext?.antiVisionExcerpt;
        final highlight = driftContext?.highlightTitle;
        return [
          if (phase == DriftBannerPhase.offline) ...[
            OfflineBanner(message: strings.driftOfflineBanner),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (quote != null) ...[
            AntiVisionQuoteCard(quote: quote, strings: strings),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (highlight != null) ...[
            Text(
              strings.driftHighlightLine(highlight),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dark
                    ? LifeOSTokens.textSecondaryDark
                    : LifeOSTokens.textSecondaryLight,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          LifeOsButton(
            label: strings.closeTabAndResume,
            onPressed: onPrimaryAction ?? onResume,
          ),
        ];
    }
  }
}

/// Live banner screen: fetches the drift context and performs the actions.
class DriftBannerScreen extends ConsumerStatefulWidget {
  /// Creates the live banner screen.
  const DriftBannerScreen({
    this.closeTab = _defaultCloseTab,
    super.key,
  });

  /// Native close-tab seam (overridable in tests).
  final Future<bool> Function() closeTab;

  @override
  ConsumerState<DriftBannerScreen> createState() => _DriftBannerScreenState();
}

Future<bool> _defaultCloseTab() async {
  try {
    return await MacTelemetryService().closeFrontmostBrowserTab();
  } on Object {
    return false;
  }
}

class _DriftBannerScreenState extends ConsumerState<DriftBannerScreen> {
  DriftBannerPhase _phase = DriftBannerPhase.loading;
  DriftContext? _context;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _phase = DriftBannerPhase.loading;
      _hidden = false;
    });
    try {
      final context = await ref
          .read(laserSyncGatewayProvider)
          .fetchDriftContext();
      if (!mounted) return;
      setState(() {
        _context = context;
        // Doc 01 §6B: the banner exists only while today's Highlight is
        // incomplete (locked); a completed or absent Highlight hides it.
        _hidden = !context.highlightIncomplete;
        _phase = context.antiVisionExcerpt == null
            ? DriftBannerPhase.empty
            : DriftBannerPhase.populated;
      });
    } on GatewayNetwork {
      if (!mounted) return;
      setState(() {
        // No cached context yet: a calm Error face with 1-tap Retry, never
        // the misleading "no Anti-Vision" Empty face (Doc 01 §8-3).
        _phase = _context == null
            ? DriftBannerPhase.error
            : DriftBannerPhase.offline;
      });
    } on GatewayFailure {
      if (!mounted) return;
      setState(() => _phase = DriftBannerPhase.error);
    }
  }

  Future<void> _closeTabAndResume() async {
    await widget.closeTab();
    final mode = switch (ref.read(laserSyncControllerProvider)) {
      LaserSyncActive(:final mode) => mode,
      _ => 'standard',
    };
    await ref
        .read(laserSyncControllerProvider.notifier)
        .startRemote(mode: mode);
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    return ColoredBox(
      color: Colors.transparent,
      child: DriftBannerView(
        phase: _phase,
        driftContext: _context,
        onResume: _closeTabAndResume,
        onPrimaryAction: _closeTabAndResume,
        onRetry: () => unawaited(_load()),
      ),
    );
  }
}
