/// The Regimen & Labs sub-tab section (TASK-304B plan §4.4–§4.9, AC2–AC7).
///
/// Composes the stack card, 24-hour safe spacing timeline, conflict alerts
/// with 1-tap Auto-Space Safely, stock/refill counter, lab trend cards +
/// Doctor Summary entry, and the mandatory non-diagnostic disclaimer footer.
/// All five mandatory states are explicit (Doc 01 §8-9): loading skeleton,
/// empty with a single primary CTA, populated, offline (cached banner) and
/// calm retryable error; the disclaimer renders in every state (AC7).
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_edit_regimen_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_lab_result_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/conflict_alert_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/doctor_summary_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_disclaimer_footer.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/lab_trends_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_stack_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/safe_spacing_timeline.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/stock_refill_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Regimen & Labs sub-tab content.
class RegimenLabsSection extends ConsumerStatefulWidget {
  /// Creates the section.
  const RegimenLabsSection({super.key});

  @override
  ConsumerState<RegimenLabsSection> createState() => _RegimenLabsSectionState();
}

class _RegimenLabsSectionState extends ConsumerState<RegimenLabsSection> {
  bool _busy = false;

  void _haptic() {
    if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _runAction(Future<bool> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(regimenStackControllerProvider);

    final body = switch (async) {
      AsyncLoading<RegimenStackState>() => _loading(theme),
      AsyncError<RegimenStackState>() => _error(strings),
      AsyncData<RegimenStackState>(:final value) => switch (value) {
        RegimenStackLoading() => _loading(theme),
        RegimenStackEmpty() => _empty(strings),
        RegimenStackError() => _error(strings),
        final RegimenStackData data => _data(strings, data),
      },
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        HealthDisclaimerFooter(text: strings.regimenDisclaimer),
      ],
    );
  }

  Widget _loading(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          HealthStrings.of(context).regimenLoading,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceXl * 3),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
      ],
    );
  }

  Widget _error(HealthStrings strings) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.regimenErrorTitle,
        message: strings.regimenErrorMessage,
        retryLabel: strings.retry,
        onRetry: () => ref.invalidate(regimenStackControllerProvider),
      ),
    );
  }

  Widget _empty(HealthStrings strings) {
    return LifeOsSurface(
      child: EmptyStateView(
        title: strings.regimenEmptyTitle,
        message: strings.regimenEmptyMessage,
        actionLabel: strings.regimenEmptyCta,
        onAction: () => showRegimenEditorSheet(context),
      ),
    );
  }

  Widget _data(HealthStrings strings, RegimenStackData data) {
    final offline = data is RegimenStackOffline;
    final face = offline ? HealthCardFace.offline : HealthCardFace.populated;
    final labFace = data.labsFailed && data.labs.isEmpty
        ? HealthCardFace.error
        : face;
    void retry() => ref.invalidate(regimenStackControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        RegimenStackCard(
          face: face,
          stack: data.stack,
          pendingGroupKeys: data.pendingGroupKeys,
          pendingRegimenIds: data.pendingRegimenIds,
          onTake: (slot) {
            _haptic();
            ref.read(regimenStackControllerProvider.notifier).take(slot);
          },
          onTakeAll: (group) {
            _haptic();
            ref.read(regimenStackControllerProvider.notifier).takeAll(group);
          },
          onAdd: () => showRegimenEditorSheet(context),
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        SafeSpacingTimelineCard(
          face: face,
          stack: data.stack,
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        ConflictAlertCard(
          face: face,
          stack: data.stack,
          actionInFlight: _busy,
          onAutoSpace: () {
            _haptic();
            _runAction(
              () => ref
                  .read(regimenStackControllerProvider.notifier)
                  .autoSpaceSafely(),
            );
          },
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        StockRefillCard(
          face: face,
          items: data.stockItems,
          regimens: data.regimens,
          actionInFlight: _busy,
          onRestock: (item, pillsAdded) {
            _haptic();
            _runAction(
              () => ref
                  .read(regimenStackControllerProvider.notifier)
                  .restock(
                    regimenId: item.regimenId,
                    pillsAdded: pillsAdded,
                  ),
            );
          },
          onEdit: (regimen) =>
              showRegimenEditorSheet(context, regimen: regimen),
          onAdd: () => showRegimenEditorSheet(context),
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LabTrendsCard(
          face: labFace,
          series: data.labSeries,
          onAdd: () => showAddLabResultSheet(context),
          onSummary: () => showDoctorSummarySheet(context),
          onRetry: retry,
        ),
      ],
    );
  }
}
