/// The Regimen & Labs sub-tab section (TASK-304B plan §4.4–§4.9, AC2–AC7;
/// T-W3-02 truthful dose actions, refill, labs and structured summary).
///
/// Composes the stack card with Take / Skip / Undo and Log all, the 24-hour
/// spacing timeline, absorption conflict alerts with 1-tap Auto-Space Safely,
/// stock/refill rows, lab trend cards with edit/delete, the Doctor Summary
/// entry and the mandatory non-diagnostic disclaimer footer. All five
/// mandatory states are explicit (Doc 01 §8-9); the disclaimer renders in
/// every state (AC7). Two columns on wide screens, single column on phones.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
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

  void _snack(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<bool> _runAction(Future<bool> Function() action) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      return await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _take(RegimenSlotView slot, bool skip) async {
    _haptic();
    final strings = HealthStrings.of(context);
    final controller = ref.read(regimenStackControllerProvider.notifier);
    final ok = skip
        ? await controller.skip(slot)
        : await controller.take(slot);
    if (!mounted) return;
    if (!ok) {
      _snack(strings.doseErrorSnack);
      return;
    }
    if (controller.lastDoseQueuedOffline) {
      _snack(strings.doseOfflineQueuedSnack);
      return;
    }
    _snack(skip ? strings.doseSkippedSnack : strings.doseTakenSnack);
  }

  Future<void> _undoDose(RegimenSlotView slot) async {
    _haptic();
    final strings = HealthStrings.of(context);
    final ok = await ref
        .read(regimenStackControllerProvider.notifier)
        .undoDose(slot);
    if (!mounted) return;
    _snack(ok ? strings.doseUndoneSnack : strings.doseErrorSnack);
  }

  Future<void> _takeAll(SlotGroupView group) async {
    _haptic();
    final strings = HealthStrings.of(context);
    final ok = await ref
        .read(regimenStackControllerProvider.notifier)
        .takeAll(group);
    if (!mounted) return;
    _snack(ok ? strings.doseTakenSnack : strings.doseErrorSnack);
  }

  Future<void> _autoSpace() async {
    _haptic();
    final strings = HealthStrings.of(context);
    final ok = await _runAction(
      () => ref.read(regimenStackControllerProvider.notifier).autoSpaceSafely(),
    );
    if (!mounted) return;
    _snack(ok ? strings.scheduleResavedSnack : strings.doseErrorSnack);
  }

  Future<void> _restock(StockItemView item, int pillsAdded) async {
    _haptic();
    final strings = HealthStrings.of(context);
    final ok = await _runAction(
      () => ref
          .read(regimenStackControllerProvider.notifier)
          .restock(regimenId: item.regimenId, pillsAdded: pillsAdded),
    );
    if (!mounted) return;
    _snack(ok ? strings.regimenSavedSnack : strings.doseErrorSnack);
  }

  Future<void> _pause(RegimenView regimen) async {
    _haptic();
    final strings = HealthStrings.of(context);
    final ok = await _runAction(
      () => ref
          .read(regimenStackControllerProvider.notifier)
          .pauseRegimen(regimen.id),
    );
    if (!mounted) return;
    _snack(ok ? strings.regimenPausedSnack : strings.regimenSaveError);
  }

  Future<void> _resume(RegimenView regimen) async {
    _haptic();
    final strings = HealthStrings.of(context);
    final ok = await _runAction(
      () => ref
          .read(regimenStackControllerProvider.notifier)
          .resumeRegimen(regimen.id),
    );
    if (!mounted) return;
    _snack(ok ? strings.regimenResumedSnack : strings.regimenSaveError);
  }

  Future<void> _deleteRegimen(RegimenView regimen) async {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        title: Text(strings.deleteRegimenConfirmTitle),
        content: Text(
          '${regimen.name}\n${strings.deleteRegimenConfirmBody}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.deleteCta),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    _haptic();
    final ok = await _runAction(
      () => ref
          .read(regimenStackControllerProvider.notifier)
          .deleteRegimen(regimen.id),
    );
    if (!mounted) return;
    _snack(ok ? strings.regimenDeletedSnack : strings.regimenSaveError);
  }

  Future<void> _deleteLab(LabResultView lab) async {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        title: Text(strings.labDeleteConfirmTitle),
        content: Text(
          '${biomarkerLabel(lab.biomarkerKey)}\n'
          '${strings.labDeleteConfirmBody}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.deleteCta),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    _haptic();
    final ok = await ref
        .read(regimenStackControllerProvider.notifier)
        .deleteLabResult(lab.id);
    if (!mounted) return;
    _snack(ok ? strings.labDeletedSnack : strings.labSaveError);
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
    return LifeOsCard(
      child: ErrorStateView(
        title: strings.regimenErrorTitle,
        message: strings.regimenErrorMessage,
        retryLabel: strings.retry,
        onRetry: () => ref.invalidate(regimenStackControllerProvider),
      ),
    );
  }

  Widget _empty(HealthStrings strings) {
    return LifeOsCard(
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

    final stackColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegimenStackCard(
          face: face,
          stack: data.stack,
          pendingGroupKeys: data.pendingGroupKeys,
          pendingRegimenIds: data.pendingRegimenIds,
          onTake: (slot) => _take(slot, false),
          onSkip: (slot) => _take(slot, true),
          onUndo: _undoDose,
          onTakeAll: _takeAll,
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
          onAutoSpace: _autoSpace,
          onRetry: retry,
        ),
      ],
    );
    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StockRefillCard(
          face: face,
          items: data.stockItems,
          regimens: data.regimens,
          actionInFlight: _busy,
          onRestock: _restock,
          onEdit: (regimen) =>
              showRegimenEditorSheet(context, regimen: regimen),
          onPause: _pause,
          onResume: _resume,
          onDelete: _deleteRegimen,
          onAdd: () => showRegimenEditorSheet(context),
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LabTrendsCard(
          face: labFace,
          series: data.labSeries,
          labs: data.labs,
          onAdd: () => showAddLabResultSheet(context),
          onEditLab: (lab) => showAddLabResultSheet(context, existing: lab),
          onDeleteLab: _deleteLab,
          onSummary: () => showDoctorSummarySheet(context),
          onRetry: retry,
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 760) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  stackColumn,
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  rightColumn,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stackColumn),
                const SizedBox(width: LifeOSTokens.spaceMd),
                Expanded(child: rightColumn),
              ],
            );
          },
        ),
      ],
    );
  }
}
