/// Health & Habits Deep View (Doc 01 §5-34, Doc 03 Module 3, TASK-303B;
/// T-W3-01 overview redesign).
///
/// Today's health strip, Daily Energy Readiness Ring, Sleep/HRV trend
/// sparklines, Active Building Habits (2/2 capacity + ladder + Momentum Rings),
/// Habit Incubator Queue, Medical Conditions & Safety Constraints editor (with
/// the mandatory non-diagnostic wellness disclaimer) and the Connected
/// Wearable / DIY Webhook status card — token-only, all five mandatory states
/// (Doc 01 §8-9). Responsive: single column on phones, two columns on wide
/// screens.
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
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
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
import 'package:lifeos_app/features/health_habits/presentation/widgets/today_health_strip.dart';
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
    return LifeOsCard(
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
    return LifeOsCard(
      child: EmptyStateView(
        title: strings.screenEmptyTitle,
        message: strings.screenEmptyMessage,
        actionLabel: strings.screenEmptyCta,
        onAction: () => showAddHabitSheet(context),
      ),
    );
  }
}

class _HealthDataView extends ConsumerStatefulWidget {
  const _HealthDataView({required this.data, required this.offline});

  final HealthHabitsData data;
  final bool offline;

  @override
  ConsumerState<_HealthDataView> createState() => _HealthDataViewState();
}

class _HealthDataViewState extends ConsumerState<_HealthDataView> {
  final GlobalKey _readinessKey = GlobalKey();
  final GlobalKey _safetyKey = GlobalKey();

  HealthHabitsData get data => widget.data;

  String get _todayIso => todayLocalDate(DateTime.now());

  void _hapticLight() {
    final capabilities = ref.read(platformCapabilitiesProvider);
    if (capabilities.canUseTouchHaptics) {
      HapticFeedback.lightImpact();
    }
  }

  void _snack(String message, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 250),
    );
  }

  Future<void> _checkIn(HabitCard habit, HabitCheckInStatus status) async {
    _hapticLight();
    final controller = ref.read(healthHabitsControllerProvider.notifier);
    final ok = await controller.logHabit(
      habitId: habit.id,
      status: status,
      dateIso: _todayIso,
    );
    if (!mounted) return;
    if (!ok) {
      _snack(HealthStrings.of(context).habitCheckInError);
      return;
    }
    final strings = HealthStrings.of(context);
    _snack(
      strings.habitLoggedSnack(status, strings.clock(DateTime.now())),
      action: SnackBarAction(
        label: strings.undoLabel,
        onPressed: () async {
          _hapticLight();
          final undone = await controller.undoHabitLog(
            habitId: habit.id,
            dateIso: _todayIso,
          );
          if (!mounted) return;
          _snack(
            undone
                ? HealthStrings.of(context).habitUndoneSnack
                : HealthStrings.of(context).habitCheckInError,
          );
        },
      ),
    );
  }

  Future<void> _undo(HabitCard habit) async {
    _hapticLight();
    final ok = await ref
        .read(healthHabitsControllerProvider.notifier)
        .undoHabitLog(habitId: habit.id, dateIso: _todayIso);
    if (!mounted) return;
    _snack(
      ok
          ? HealthStrings.of(context).habitUndoneSnack
          : HealthStrings.of(context).habitCheckInError,
    );
  }

  Future<bool> _submitSubjective(int subjective, double? sleepHours) async {
    _hapticLight();
    final ok = await ref
        .read(readinessControllerProvider.notifier)
        .submit(subjective: subjective, sleepHours: sleepHours);
    if (!mounted) return ok;
    final strings = HealthStrings.of(context);
    _snack(ok ? strings.energySavedSnack : strings.energySaveError);
    return ok;
  }

  Future<void> _activate(String habitId) async {
    _hapticLight();
    final moved = await ref
        .read(healthHabitsControllerProvider.notifier)
        .activateHabit(habitId);
    if (!mounted) return;
    final strings = HealthStrings.of(context);
    _snack(moved ? strings.habitStarted : strings.activateRefused);
  }

  Future<void> _pause(HabitCard habit) async {
    _hapticLight();
    final ok = await ref
        .read(healthHabitsControllerProvider.notifier)
        .pauseHabit(habit.id);
    if (!mounted) return;
    final strings = HealthStrings.of(context);
    _snack(ok ? strings.habitPausedSnack : strings.habitSaveError);
  }

  Future<void> _resume(HabitCard habit) async {
    _hapticLight();
    final ok = await ref
        .read(healthHabitsControllerProvider.notifier)
        .resumeHabit(habit.id);
    if (!mounted) return;
    final strings = HealthStrings.of(context);
    _snack(ok ? strings.habitResumedSnack : strings.habitSaveError);
  }

  Future<void> _deleteHabit(HabitCard habit) async {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        title: Text(strings.deleteConfirmTitle),
        content: Text('${habit.title}\n${strings.deleteConfirmBody}'),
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
    _hapticLight();
    final ok = await ref
        .read(healthHabitsControllerProvider.notifier)
        .deleteHabit(habit.id);
    if (!mounted) return;
    _snack(
      ok
          ? HealthStrings.of(context).habitDeletedSnack
          : HealthStrings.of(context).habitSaveError,
    );
  }

  Future<void> _connectWearable() async {
    _hapticLight();
    final ok = await ref
        .read(healthHabitsControllerProvider.notifier)
        .connectWearable();
    if (!mounted) return;
    final strings = HealthStrings.of(context);
    if (!ok) _snack(strings.connectionErrorSnack);
  }

  Future<void> _createToken() async {
    _hapticLight();
    final token = await ref
        .read(healthHabitsControllerProvider.notifier)
        .createIngestToken();
    if (!mounted) return;
    final strings = HealthStrings.of(context);
    if (token == null) {
      _snack(strings.wearableTokenError);
      return;
    }
    await Clipboard.setData(ClipboardData(text: token.token));
    if (!mounted) return;
    _snack(strings.wearableTokenCreated);
  }

  Future<void> _revokeToken() async {
    _hapticLight();
    final ok = await ref
        .read(healthHabitsControllerProvider.notifier)
        .revokeIngestToken();
    if (!mounted) return;
    final strings = HealthStrings.of(context);
    if (!ok) _snack(strings.wearableTokenError);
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

  void _openConditionEditor({ConditionCard? condition}) {
    showConditionEditorSheet(
      context,
      condition: condition,
      schema: data.conditionSchema ?? const ConditionSchema.fallback(),
    );
  }

  int _habitsDoneToday() => data.todayHabits
      .where((habit) => habit.statusForDate(_todayIso) != null)
      .length;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final face = widget.offline
        ? HealthCardFace.offline
        : HealthCardFace.populated;
    void retry() => ref.invalidate(healthHabitsControllerProvider);
    final buildingNames = [
      for (final habit in data.buildingHabits) habit.title,
    ];
    final habitCount = data.todayHabits.length;
    final habitsDone = data.todayAggregate != null && habitCount == 0
        ? data.todayAggregate!.habitsDone
        : _habitsDoneToday();
    final habitTotal = data.todayAggregate != null && habitCount == 0
        ? data.todayAggregate!.habitsTotal
        : habitCount;
    final hasSafetyAlert =
        (data.todayAggregate?.alertCount ?? 0) > 0 ||
        data.contraindications.isNotEmpty;
    final todayLabel = strings.fullDate(DateTime.now());

    final strip = TodayHealthStrip(
      readiness: data.readiness,
      aggregate: data.todayAggregate,
      habitsDone: habitsDone,
      habitsTotal: habitTotal,
      hasSafetyAlert: hasSafetyAlert,
      onRateEnergy: () => _scrollTo(_readinessKey),
      onReviewSafety: () => _scrollTo(_safetyKey),
    );
    final readiness = KeyedSubtree(
      key: _readinessKey,
      child: ReadinessRingCard(
        face: face,
        readiness: data.readiness,
        dateLabel: todayLabel,
        onSubjectiveCommitted: _submitSubjective,
        onRetry: retry,
      ),
    );
    final trends = TrendSparklineCard(
      face: face,
      trends: data.trends,
      usesHealthKit: data.usesHealthKit,
      onConnect: _connectWearable,
      onRetry: retry,
    );
    final wearable = WearableStatusCard(
      face: face,
      usesHealthKit: data.usesHealthKit,
      permissionGranted: data.wearablePermissionGranted,
      trends: data.trends,
      status: data.wearableStatus,
      ingestToken: data.ingestToken,
      tokenBusy: false,
      onConnect: _connectWearable,
      onCreateToken: _createToken,
      onRevokeToken: _revokeToken,
      onClearToken: () => ref
          .read(healthHabitsControllerProvider.notifier)
          .clearIngestToken(),
      onRetry: retry,
    );
    final habits = BuildingHabitsCard(
      face: face,
      building: data.buildingHabits,
      maintenance: data.maintenanceHabits,
      capacity: data.capacity,
      todayIso: _todayIso,
      onCheckIn: _checkIn,
      onUndo: _undo,
      onEdit: (habit) => showAddHabitSheet(context, habit: habit),
      onPause: _pause,
      onResume: _resume,
      onDelete: _deleteHabit,
      onAddHabit: () => showAddHabitSheet(context),
      onRetry: retry,
    );
    final incubator = IncubatorQueueCard(
      face: face,
      incubator: data.incubatorHabits,
      buildingNames: buildingNames,
      activationRefused: data.activationRefused,
      onActivate: _activate,
      onEdit: (habit) => showAddHabitSheet(context, habit: habit),
      onDelete: _deleteHabit,
      onRetry: retry,
    );
    final conditions = KeyedSubtree(
      key: _safetyKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConditionsEditorCard(
            face: face,
            conditions: data.conditions,
            onAdd: () => _openConditionEditor(),
            onEdit: (condition) =>
                _openConditionEditor(condition: condition),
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
        ],
      ),
    );

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              strip,
              const SizedBox(height: LifeOSTokens.spaceSm),
              readiness,
              const SizedBox(height: LifeOSTokens.spaceSm),
              trends,
              const SizedBox(height: LifeOSTokens.spaceSm),
              habits,
              const SizedBox(height: LifeOSTokens.spaceSm),
              incubator,
              const SizedBox(height: LifeOSTokens.spaceSm),
              conditions,
              const SizedBox(height: LifeOSTokens.spaceSm),
              wearable,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  strip,
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  readiness,
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  trends,
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  wearable,
                ],
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  habits,
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  incubator,
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  conditions,
                ],
              ),
            ),
          ],
        );
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.offline) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
            ),
            child: OfflineBanner(message: strings.offlineBanner),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        content,
      ],
    );
  }
}
