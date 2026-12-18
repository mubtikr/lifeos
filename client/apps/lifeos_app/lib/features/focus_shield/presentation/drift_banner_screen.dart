/// macOS Drift Interceptor Banner (TASK-107; Doc 01 §6B, Doc 04 §7;
/// T-W4-03 redesign).
///
/// Triggered by the macOS daemon when telemetry logs ≥10 minutes on drift
/// domains while today's Highlight is incomplete. Shows the drift summary
/// (minutes + domain), the remaining Highlight time, the user's Anti-Vision +
/// 1-click "Close Tab & Resume Highlight" with a single Dawn Gold CTA (Doc 01
/// §8-7). Implements all five mandatory states (Doc 01 §8-3) with directional
/// RTL spacing (Doc 01 §8-11) and tokens only.
///
/// The panel is translucent (the native `NSVisualEffectView` frosted material
/// shows through when the banner runs in its own transparent window) and its
/// body scrolls inside a bounded, resizable native panel.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/application/laser_sync_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/drift_events_gateway.dart';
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

  /// Drift summary + Anti-Vision + Highlight + Close Tab & Resume CTA.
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

/// Translucent panel opacity so the native frosted material shows through.
const double _panelOpacity = 0.88;

/// Pure, state-driven banner body (used by the live screen and goldens).
class DriftBannerView extends StatelessWidget {
  /// Creates the banner view.
  const DriftBannerView({
    required this.phase,
    this.driftContext,
    this.onResume,
    this.onRetry,
    this.onPrimaryAction,
    this.onReturnToFocus,
    this.onDismiss,
    this.onOpenFutureSelf,
    this.inlineError,
    this.clock,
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

  /// Secondary callback: return to focus without closing the frontmost tab.
  final VoidCallback? onReturnToFocus;

  /// Dismisses the banner without acting.
  final VoidCallback? onDismiss;

  /// Opens Future Self to add the Anti-Vision (Empty face).
  final VoidCallback? onOpenFutureSelf;

  /// Calm inline error shown after a failed close-tab/resume attempt.
  final String? inlineError;

  /// Clock seam for the remaining-Highlight countdown (defaults to now).
  final DateTime Function()? clock;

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
    final glassBorder = dark
        ? Colors.white.withValues(alpha: LifeOSTokens.driftBannerBorderAlpha)
        : border;
    final primaryText = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;

    return Semantics(
      container: true,
      label: strings.driftBannerSemanticsLabel(strings.driftBannerTitle),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: LifeOSTokens.driftBannerWidth,
          maxHeight: LifeOSTokens.driftBannerHeight,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: elevated.withValues(alpha: _panelOpacity),
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
            border: Border.all(color: glassBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceXs,
                  LifeOSTokens.spaceXs,
                  LifeOSTokens.spaceXs,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      size: LifeOSTokens.spaceMd,
                      color: LifeOSTokens.statusWarning,
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          strings.driftBannerTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: primaryText,
                          ),
                        ),
                      ),
                    ),
                    if (onDismiss != null)
                      IconButton(
                        tooltip: strings.driftDismissSemantics,
                        icon: Icon(
                          Icons.close,
                          size: LifeOSTokens.spaceMd,
                          color: LifeOsTheme.secondaryText(theme.brightness),
                        ),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: onDismiss,
                      ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    LifeOSTokens.spaceSm,
                    0,
                    LifeOSTokens.spaceSm,
                    LifeOSTokens.spaceSm,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _body(context, theme, strings, dark),
                  ),
                ),
              ),
            ],
          ),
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
    final primaryText = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    final secondaryText = dark
        ? LifeOSTokens.textSecondaryDark
        : LifeOSTokens.textSecondaryLight;
    final errorColor = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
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
            style: theme.textTheme.titleSmall?.copyWith(color: primaryText),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.driftEmptyMessage,
            style: theme.textTheme.bodySmall?.copyWith(color: secondaryText),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            label: strings.resumeHighlight,
            onPressed: onResume ?? onPrimaryAction,
          ),
          if (onOpenFutureSelf != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.driftEmptyCta,
              onPressed: onOpenFutureSelf,
            ),
          ],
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
        final drift = driftContext;
        final quote = drift?.antiVisionExcerpt;
        final highlight = drift?.highlightTitle;
        final minutes = drift?.driftMinutes;
        final remaining = _remainingLabel(strings);
        return [
          if (phase == DriftBannerPhase.offline) ...[
            OfflineBanner(message: strings.driftOfflineBanner),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (minutes != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                strings.driftSummary(minutes, drift?.domain),
                style: theme.textTheme.titleSmall?.copyWith(color: primaryText),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          if (quote != null) ...[
            AntiVisionQuoteCard(quote: quote, strings: strings),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (highlight != null) ...[
            Text(
              strings.driftHighlightLine(highlight),
              style: theme.textTheme.bodyMedium?.copyWith(color: secondaryText),
            ),
            if (remaining != null) ...[
              const SizedBox(height: LifeOSTokens.spaceUnit),
              Text(
                strings.driftRemaining(remaining),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: dark
                      ? LifeOSTokens.textMutedDark
                      : LifeOSTokens.textMutedLight,
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (inlineError != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                inlineError!,
                style: theme.textTheme.bodySmall?.copyWith(color: errorColor),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          LifeOsButton(
            label: strings.closeTabAndResume,
            onPressed: onPrimaryAction ?? onResume,
          ),
          if (onReturnToFocus != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.returnToFocusOnly,
              onPressed: onReturnToFocus,
            ),
          ],
        ];
    }
  }

  String? _remainingLabel(FocusShieldStrings strings) {
    final end = driftContext?.highlightScheduledEnd;
    if (end == null) return null;
    final now = (clock ?? DateTime.now)();
    final diff = end.difference(now);
    if (diff.isNegative) return null;
    return strings.formatRemaining(diff);
  }
}

/// Live banner screen: fetches the drift context and performs the actions.
class DriftBannerScreen extends ConsumerStatefulWidget {
  /// Creates the live banner screen.
  const DriftBannerScreen({
    this.closeTab = _defaultCloseTab,
    this.preview = false,
    super.key,
  });

  /// Native close-tab seam (overridable in tests).
  final Future<bool> Function() closeTab;

  /// True when shown inside the app (Settings preview): renders its own
  /// Scaffold with a readable canvas behind the translucent panel.
  final bool preview;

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
  bool _dismissed = false;
  bool _busy = false;
  String? _inlineError;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _record(DriftEventType type) {
    // Best-effort: drift telemetry never blocks or breaks the banner UI.
    unawaited(() async {
      try {
        await ref
            .read(driftEventsGatewayProvider)
            .record(
              type: type,
              driftMinutes: _context?.driftMinutes,
              domain: _context?.domain,
            );
      } on Object {
        // Offline or backend not deployed yet: the banner still works.
      }
    }());
  }

  Future<void> _load() async {
    _ticker?.cancel();
    setState(() {
      _phase = DriftBannerPhase.loading;
      _dismissed = false;
      _inlineError = null;
      _busy = false;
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
      if (_hidden) return;
      _record(DriftEventType.ack);
      _startTickerIfNeeded();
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

  void _startTickerIfNeeded() {
    final end = _context?.highlightScheduledEnd;
    if (end == null) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!DateTime.now().isBefore(end)) {
        _ticker?.cancel();
        _ticker = null;
      }
      setState(() {});
    });
  }

  void _dismiss() {
    _ticker?.cancel();
    _ticker = null;
    if (!_hidden) _record(DriftEventType.dismiss);
    if (widget.preview) {
      // In the Settings preview a dismiss closes the preview page.
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _dismissed = true);
  }

  Future<bool> _resumeLaser() async {
    final mode = switch (ref.read(laserSyncControllerProvider)) {
      LaserSyncActive(:final mode) => mode,
      LaserSyncPausedForPrayer(:final mode) => mode,
      _ => _context?.mode ?? 'standard',
    };
    final started = await ref
        .read(laserSyncControllerProvider.notifier)
        .startRemote(mode: mode);
    if (!mounted) return started;
    if (started) {
      _record(DriftEventType.returned);
      setState(() {
        _busy = false;
        _inlineError = null;
      });
      final strings = FocusShieldStrings.of(context);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(strings.driftResumed)),
      );
    } else {
      setState(() {
        _busy = false;
        _inlineError = FocusShieldStrings.of(context).driftStartFailed;
      });
    }
    return started;
  }

  Future<void> _closeTabAndResume() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _inlineError = null;
    });
    bool closed;
    try {
      closed = await widget.closeTab();
    } on Object {
      closed = false;
    }
    if (!mounted) return;
    if (!closed) {
      // Never resume silently when the tab could not be closed; explain and
      // let the user retry or use "Return to focus only".
      setState(() {
        _busy = false;
        _inlineError = FocusShieldStrings.of(context).driftCloseTabFailed;
      });
      return;
    }
    _record(DriftEventType.closedTab);
    await _resumeLaser();
  }

  Future<void> _returnToFocusOnly() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _inlineError = null;
    });
    await _resumeLaser();
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden || _dismissed) {
      if (widget.preview) {
        return Scaffold(
          appBar: AppBar(
            title: Text(FocusShieldStrings.of(context).settingsDriftTitle),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
              child: Text(
                FocusShieldStrings.of(context).driftPreviewHidden,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }
    final view = DriftBannerView(
      phase: _phase,
      driftContext: _context,
      onResume: _returnToFocusOnly,
      onPrimaryAction: _busy ? null : _closeTabAndResume,
      onReturnToFocus: _busy ? null : _returnToFocusOnly,
      onDismiss: _dismiss,
      onRetry: () => unawaited(_load()),
      inlineError: _inlineError,
    );
    if (!widget.preview) {
      return ColoredBox(color: Colors.transparent, child: view);
    }
    final strings = FocusShieldStrings.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      appBar: AppBar(title: Text(strings.settingsDriftTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Center(child: view),
        ),
      ),
    );
  }
}
