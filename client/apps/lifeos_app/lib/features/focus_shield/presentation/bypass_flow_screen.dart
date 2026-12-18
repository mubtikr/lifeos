import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_app/features/focus_shield/presentation/widgets/bypass_channel_sheet.dart';
import 'package:lifeos_app/features/focus_shield/presentation/widgets/emergency_reason_sheet.dart';
import 'package:lifeos_app/features/focus_shield/presentation/widgets/friction_statement_view.dart';
import 'package:lifeos_app/features/focus_shield/presentation/widgets/thermal_delay_view.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Focus Shield bypass flow screen (Doc 01 §5-19, Doc 02 §2.3).
///
/// Implements all five mandatory states (Doc 01 §8-3): Loading (obsidian
/// shimmer), Empty (nothing shielded / not authorized), Populated (the three
/// bypass channels), Offline (pending-sync banner with a manual sync action)
/// and Error (calm copy + retry when the native unlock cannot be scheduled).
/// Non-iOS devices get an honest Unavailable face with no dead CTA.
class BypassFlowScreen extends ConsumerWidget {
  /// Creates the bypass flow screen.
  const BypassFlowScreen({this.clock = DateTime.now, super.key});

  /// The route opened when a shield action request is drained.
  static const routePath = '/focus-shield/bypass';

  /// Clock seam so goldens and tests are deterministic.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FocusShieldStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final shield = ref.watch(focusShieldControllerProvider);
    final flow = ref.watch(bypassControllerProvider);
    final pendingAsync = ref.watch(bypassOutboxPendingProvider);
    final pendingCount = pendingAsync.value ?? 0;

    final body = switch (shield) {
      FocusShieldInitializing() => _LoadingView(strings: strings),
      FocusShieldDisabled() => _messageState(
        context,
        strings.disabledTitle,
        strings.disabledMessage,
      ),
      FocusShieldUnavailable() => _unavailableState(context, strings),
      FocusShieldNotAuthorized() ||
      FocusShieldIdle() => _emptyState(context, ref, strings, shield),
      FocusShieldShielding() || FocusShieldEmergencyActive() => _FlowBody(
        shield: shield,
        flow: flow,
        clock: clock,
        strings: strings,
      ),
    };

    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceLg,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                const Icon(
                  Icons.shield_outlined,
                  size: LifeOSTokens.spaceMd,
                  color: LifeOSTokens.pillarHighlight,
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            if (pendingAsync.hasError) ...[
              ErrorStateView(
                title: strings.errorTitle,
                message: strings.errorMessage,
                retryLabel: strings.retry,
                onRetry: () => ref.invalidate(bypassOutboxPendingProvider),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
            ] else if (pendingCount > 0) ...[
              _PendingSyncBanner(strings: strings, count: pendingCount),
              const SizedBox(height: LifeOSTokens.spaceSm),
            ],
            body,
          ],
        ),
      ),
    );
  }

  Widget _messageState(
    BuildContext context,
    String title,
    String message, {
    bool showBack = false,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        if (showBack) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsTextButton(
            label: FocusShieldStrings.of(context).backLabel,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ],
    );
  }

  Widget _unavailableState(BuildContext context, FocusShieldStrings strings) =>
      _messageState(
        context,
        strings.unavailableTitle,
        strings.unavailableMessage,
        showBack: true,
      );

  Widget _emptyState(
    BuildContext context,
    WidgetRef ref,
    FocusShieldStrings strings,
    FocusShieldState shield,
  ) {
    final message = shield is FocusShieldNotAuthorized
        ? strings.notAuthorizedMessage
        : strings.emptyMessage;
    return EmptyStateView(
      title: strings.emptyTitle,
      message: message,
      actionLabel: strings.emptyCta,
      onAction: () =>
          ref.read(focusShieldControllerProvider.notifier).pickShieldedApps(),
      primary: false,
    );
  }
}

/// Pending-sync banner: truthful queued count plus a manual "Sync now" action
/// that drains the durable outbox to `POST /laser/bypass-events`.
class _PendingSyncBanner extends ConsumerStatefulWidget {
  const _PendingSyncBanner({required this.strings, required this.count});

  final FocusShieldStrings strings;
  final int count;

  @override
  ConsumerState<_PendingSyncBanner> createState() => _PendingSyncBannerState();
}

class _PendingSyncBannerState extends ConsumerState<_PendingSyncBanner> {
  bool _busy = false;
  String? _message;

  Future<void> _sync() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final remaining = await ref
        .read(bypassControllerProvider.notifier)
        .drainOutbox();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = remaining == 0
          ? widget.strings.syncDone
          : widget.strings.syncFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OfflineBanner(message: widget.strings.offlineBannerCount(widget.count)),
        LifeOsTextButton(
          label: widget.strings.syncNow,
          onPressed: _busy ? null : _sync,
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: LifeOSTokens.spaceXs,
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _message!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Card shimmer height derived from tokens (Doc 01 §8-1: no magic numbers).
const double _cardShimmerHeight = LifeOSTokens.spaceXl + LifeOSTokens.spaceMd;

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.strings});

  final FocusShieldStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
        const SizedBox(height: LifeOSTokens.spaceXs),
        const LoadingShimmer(height: _cardShimmerHeight),
        const SizedBox(height: LifeOSTokens.spaceXs),
        const LoadingShimmer(height: _cardShimmerHeight),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.loadingMessage,
          style: theme.textTheme.bodySmall?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
      ],
    );
  }
}

class _FlowBody extends ConsumerWidget {
  const _FlowBody({
    required this.shield,
    required this.flow,
    required this.clock,
    required this.strings,
  });

  final FocusShieldState shield;
  final BypassFlowState flow;
  final DateTime Function() clock;
  final FocusShieldStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(bypassControllerProvider.notifier);
    final languageCode = Localizations.localeOf(context).languageCode;
    void returnToFocus() {
      Navigator.of(context).maybePop();
    }

    void finishGranted() {
      controller.reset();
      Navigator.of(context).maybePop();
    }

    void submitFriction() {
      unawaited(
        controller.submitStatement(now: clock(), languageCode: languageCode),
      );
    }

    final content = switch (flow) {
      BypassChoosingChannel() => BypassChannelSheet(
        strings: strings,
        onChoose: (channel) => controller.chooseChannel(channel, now: clock()),
        onReturn: returnToFocus,
      ),
      BypassThermalDelay(:final remainingSeconds) => ThermalDelayView(
        strings: strings,
        remainingSeconds: remainingSeconds,
        totalSeconds: thermalDelayDuration.inSeconds,
        onTick: () => controller.tickThermal(clock()),
        onCompleted: () => controller.completeThermal(now: clock()),
        onCancel: controller.cancelThermal,
        onReturn: returnToFocus,
      ),
      BypassThermalDone() => _ThermalDoneView(
        strings: strings,
        onReturnToFocus: () {
          controller.reset();
          returnToFocus();
        },
        onOtherWay: controller.reset,
      ),
      BypassFrictionAudit(
        :final highlight,
        :final app,
        :final reason,
        :final showError,
        :final grantFailed,
        :final missing,
        :final submitting,
      ) =>
        FrictionStatementView(
          strings: strings,
          highlight: highlight,
          app: app,
          reason: reason,
          showError: showError,
          grantFailed: grantFailed,
          missing: missing,
          submitting: submitting,
          onFieldChanged: controller.updateFrictionField,
          onSubmit: submitFriction,
          onReturn: returnToFocus,
        ),
      BypassReasonSelection(
        :final selectedReason,
        :final showError,
        :final submitting,
      ) =>
        EmergencyReasonSheet(
          strings: strings,
          selectedReason: selectedReason,
          showError: showError,
          submitting: submitting,
          onSelect: controller.selectReason,
          onConfirm: () => controller.confirmEmergencyPass(now: clock()),
          onReturn: returnToFocus,
        ),
      BypassGranted(:final reason, :final until, :final channel) =>
        _GrantedView(
          strings: strings,
          reason: reason,
          until: until,
          channel: channel,
          now: clock,
          onDone: finishGranted,
        ),
      BypassGrantFailed(:final channel) => ErrorStateView(
        title: strings.grantFailedTitle,
        message: strings.grantFailedMessage,
        retryLabel: strings.retry,
        onRetry: () {
          if (channel == frictionAuditChannelCode) {
            submitFriction();
          } else {
            unawaited(controller.confirmEmergencyPass(now: clock()));
          }
        },
      ),
    };

    final currentShield = shield;
    if (flow is BypassChoosingChannel &&
        currentShield is FocusShieldEmergencyActive &&
        clock().isBefore(currentShield.until)) {
      final remaining = strings.formatRemaining(
        currentShield.until.difference(clock()),
      );
      final reason = currentShield.reason;
      final body = reason == null
          ? strings.grantedFrictionBody(remaining: remaining)
          : strings.grantedBody(
              bypassReasonLabel(strings, reason),
              remaining: remaining,
            );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LifeOsSurface(
            child: Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(
                  Theme.of(context).brightness,
                ),
              ),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          content,
        ],
      );
    }
    return content;
  }
}

/// Channel A completion: the calm timer ended; the user explicitly chooses to
/// return to focus or pick another way (no silent loop, T-W4-03).
class _ThermalDoneView extends StatelessWidget {
  const _ThermalDoneView({
    required this.strings,
    required this.onReturnToFocus,
    required this.onOtherWay,
  });

  final FocusShieldStrings strings;
  final VoidCallback onReturnToFocus;
  final VoidCallback onOtherWay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.thermalDoneTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.thermalDoneBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(label: strings.returnToFocus, onPressed: onReturnToFocus),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.thermalOtherWay,
          onPressed: onOtherWay,
        ),
      ],
    );
  }
}

class _GrantedView extends StatefulWidget {
  const _GrantedView({
    required this.strings,
    required this.reason,
    required this.until,
    required this.channel,
    required this.now,
    required this.onDone,
  });

  final FocusShieldStrings strings;
  final BypassReason? reason;
  final DateTime until;
  final String channel;
  final DateTime Function() now;
  final VoidCallback onDone;

  @override
  State<_GrantedView> createState() => _GrantedViewState();
}

class _GrantedViewState extends State<_GrantedView> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!widget.now().isBefore(widget.until)) {
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = widget.now().isBefore(widget.until)
        ? widget.until.difference(widget.now())
        : Duration.zero;
    final clock = widget.strings.formatRemaining(remaining);
    final reason = widget.reason;
    final body = reason == null
        ? widget.strings.grantedFrictionBody(remaining: clock)
        : widget.strings.grantedBody(
            bypassReasonLabel(widget.strings, reason),
            remaining: clock,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.strings.grantedTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Semantics(
          liveRegion: true,
          child: Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(label: widget.strings.doneLabel, onPressed: widget.onDone),
      ],
    );
  }
}
