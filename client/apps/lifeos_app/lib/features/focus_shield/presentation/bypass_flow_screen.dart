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
/// bypass channels), Offline (queued bypass log banner) and Error (calm copy
/// + retry when the native unlock cannot be scheduled).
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
    final pendingCount = ref.watch(bypassOutboxPendingProvider).value ?? 0;

    final body = switch (shield) {
      FocusShieldInitializing() => _LoadingView(strings: strings),
      FocusShieldDisabled() => _disabledState(context, strings),
      FocusShieldUnavailable() ||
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
            if (pendingCount > 0) ...[
              OfflineBanner(message: strings.offlineBanner),
              const SizedBox(height: LifeOSTokens.spaceSm),
            ],
            body,
          ],
        ),
      ),
    );
  }

  Widget _disabledState(BuildContext context, FocusShieldStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.disabledTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.disabledMessage,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ],
    );
  }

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
    void returnToFocus() {
      Navigator.of(context).maybePop();
    }

    var content = switch (flow) {
      BypassChoosingChannel() => BypassChannelSheet(
        strings: strings,
        onChoose: (channel) => controller.chooseChannel(channel, now: clock()),
        onReturn: returnToFocus,
      ),
      BypassThermalDelay(:final remainingSeconds) => ThermalDelayView(
        strings: strings,
        remainingSeconds: remainingSeconds,
        onCompleted: controller.completeThermal,
        onReturn: returnToFocus,
      ),
      BypassFrictionAudit(:final statement, :final showError) =>
        FrictionStatementView(
          strings: strings,
          statement: statement,
          showError: showError,
          onChanged: controller.updateStatement,
          onSubmit: controller.submitStatement,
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
      BypassGranted(:final reason) => _GrantedView(
        strings: strings,
        reason: reason,
        onDone: () {
          controller.reset();
          Navigator.of(context).maybePop();
        },
      ),
      BypassGrantFailed() => ErrorStateView(
        title: strings.grantFailedTitle,
        message: strings.grantFailedMessage,
        retryLabel: strings.retry,
        onRetry: () => controller.confirmEmergencyPass(now: clock()),
      ),
    };

    final currentShield = shield;
    if (flow is BypassChoosingChannel &&
        currentShield is FocusShieldEmergencyActive &&
        clock().isBefore(currentShield.until)) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LifeOsSurface(
            child: Text(
              strings.grantedBody(
                bypassReasonLabel(strings, currentShield.reason),
              ),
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

class _GrantedView extends StatelessWidget {
  const _GrantedView({
    required this.strings,
    required this.reason,
    required this.onDone,
  });

  final FocusShieldStrings strings;
  final BypassReason reason;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.grantedTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.grantedBody(bypassReasonLabel(strings, reason)),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(label: strings.doneLabel, onPressed: onDone),
      ],
    );
  }
}
