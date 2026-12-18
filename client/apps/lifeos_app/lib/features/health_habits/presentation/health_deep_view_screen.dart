/// Health & Habits Deep View (Doc 01 §5-34, Doc 03 Module 3, TASK-303B).
///
/// Daily Energy Readiness Ring, Sleep/HRV trend sparklines, Active Building
/// Habits (2/2 capacity + ladder + Momentum Rings), Habit Incubator Queue,
/// Medical Conditions & Safety Constraints editor (with the mandatory
/// non-diagnostic wellness disclaimer) and the Connected Wearable / DIY
/// Webhook status card — token-only, all five mandatory states (Doc 01 §8-9).
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/conditions_controller.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/application/readiness_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_habits_routes.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_habit_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/building_habits_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/condition_editor_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/conditions_editor_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/contraindications_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_section_switch.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/incubator_queue_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/readiness_ring_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_labs_section.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/trend_sparkline_card.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/wearable_status_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Health & Habits Deep View screen.
class HealthDeepViewScreen extends ConsumerStatefulWidget {
  /// Creates the Health & Habits Deep View.
  const HealthDeepViewScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = HealthHabitsRoutes.deepViewPath;

  @override
  ConsumerState<HealthDeepViewScreen> createState() =>
      _HealthDeepViewScreenState();
}

class _HealthDeepViewScreenState extends ConsumerState<HealthDeepViewScreen> {
  HealthDeepViewSection _section = HealthDeepViewSection.overview;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(healthHabitsControllerProvider);

    // The Regimen & Labs sub-tab owns its own provider and must stay
    // reachable even while the habits side is loading, empty (fresh user),
    // or errored — otherwise a user with only regimens could never log one.
    final body = _section == HealthDeepViewSection.regimenLabs
        ? const RegimenLabsSection()
        : switch (async) {
            AsyncLoading<HealthHabitsState>() => _HealthLoading(
              strings: strings,
            ),
            AsyncError<HealthHabitsState>() => _HealthError(
              strings: strings,
              onRetry: () => ref.invalidate(healthHabitsControllerProvider),
            ),
            AsyncData<HealthHabitsState>(:final value) => switch (value) {
              HealthHabitsLoading() => _HealthLoading(strings: strings),
              HealthHabitsEmpty() => _HealthEmpty(strings: strings),
              HealthHabitsError() => _HealthError(
                strings: strings,
                onRetry: () => ref.invalidate(healthHabitsControllerProvider),
              ),
              final HealthHabitsData data => _HealthDataView(
                data: data,
                offline: value is HealthHabitsOffline,
                ref: ref,
              ),
            },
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
            LifeOSTokens.spaceXl,
          ),
          children: [
            Text(strings.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: LifeOSTokens.spaceSm),
            HealthSectionSwitch(
              section: _section,
              onChanged: (section) => setState(() => _section = section),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            body,
          ],
        ),
      ),
    );
  }
}

class _HealthLoading extends StatelessWidget {
  const _HealthLoading({required this.strings});

  final HealthStrings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.loading,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(Theme.of(context).brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceLg * 5),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceLg * 4),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceLg * 5),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceLg * 4),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
      ],
    );
  }
}

class _HealthError extends StatelessWidget {
  const _HealthError({required this.strings, required this.onRetry});

  final HealthStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.screenErrorTitle,
        message: strings.screenErrorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
    );
  }
}

class _HealthEmpty extends StatelessWidget {
  const _HealthEmpty({required this.strings});

  final HealthStrings strings;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      child: EmptyStateView(
        title: strings.screenEmptyTitle,
        message: strings.screenEmptyMessage,
        actionLabel: strings.screenEmptyCta,
        onAction: () => showAddHabitSheet(context),
      ),
    );
  }
}

class _HealthDataView extends StatelessWidget {
  const _HealthDataView({
    required this.data,
    required this.offline,
    required this.ref,
  });

  final HealthHabitsData data;
  final bool offline;
  final WidgetRef ref;

  void _hapticLight() {
    final capabilities = ref.read(platformCapabilitiesProvider);
    if (capabilities.canUseTouchHaptics) {
      HapticFeedback.lightImpact();
    }
  }

  String _todayIso() {
    final now = DateTime.now().toUtc();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year.toString().padLeft(4, '0')}-$month-$day';
  }

  Future<void> _checkIn(HabitCard habit, HabitCheckInStatus status) async {
    _hapticLight();
    await ref
        .read(healthHabitsControllerProvider.notifier)
        .logHabit(habitId: habit.id, status: status, dateIso: _todayIso());
  }

  Future<void> _submitSubjective(int subjective) async {
    _hapticLight();
    await ref
        .read(readinessControllerProvider.notifier)
        .submit(subjective: subjective);
  }

  Future<void> _activate(String habitId) async {
    _hapticLight();
    await ref
        .read(healthHabitsControllerProvider.notifier)
        .activateHabit(habitId);
  }

  Future<void> _connectWearable() async {
    _hapticLight();
    await ref.read(healthHabitsControllerProvider.notifier).connectWearable();
  }

  Future<void> _deleteCondition(ConditionCard condition) async {
    _hapticLight();
    await ref.read(conditionsControllerProvider.notifier).remove(condition.id);
  }

  Future<void> _toggleCondition(ConditionCard condition, bool active) async {
    await ref
        .read(conditionsControllerProvider.notifier)
        .setActive(condition.id, active);
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final face = offline ? HealthCardFace.offline : HealthCardFace.populated;
    void retry() => ref.invalidate(healthHabitsControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
            ),
            child: OfflineBanner(message: strings.offlineBanner),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        ReadinessRingCard(
          face: face,
          readiness: data.readiness,
          onSubjectiveCommitted: _submitSubjective,
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TrendSparklineCard(
          face: face,
          trends: data.trends,
          usesHealthKit: data.usesHealthKit,
          onConnect: _connectWearable,
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        BuildingHabitsCard(
          face: face,
          building: data.buildingHabits,
          maintenance: data.maintenanceHabits,
          capacity: data.capacity,
          onCheckIn: _checkIn,
          onAddHabit: () => showAddHabitSheet(context),
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        IncubatorQueueCard(
          face: face,
          incubator: data.incubatorHabits,
          activationRefused: data.activationRefused,
          onActivate: _activate,
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        ConditionsEditorCard(
          face: face,
          conditions: data.conditions,
          onAdd: () => showConditionEditorSheet(context),
          onEdit: (condition) =>
              showConditionEditorSheet(context, condition: condition),
          onDelete: _deleteCondition,
          onToggleActive: _toggleCondition,
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        ContraindicationsCard(
          face: face,
          contraindications: data.contraindications,
          onRetry: retry,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        WearableStatusCard(
          face: face,
          usesHealthKit: data.usesHealthKit,
          permissionGranted: data.wearablePermissionGranted,
          trends: data.trends,
          onConnect: _connectWearable,
          onRetry: retry,
        ),
      ],
    );
  }
}
