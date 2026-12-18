/// New building habit sheet (BJ Fogg tiny-habit fields, Doc 03 §3.3, plan D6).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Add Habit sheet, or the edit sheet when [habit] is provided.
Future<void> showAddHabitSheet(BuildContext context, {HabitCard? habit}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddHabitSheet(habit: habit),
    );

/// The Add Habit sheet body.
class AddHabitSheet extends ConsumerStatefulWidget {
  /// Creates the Add Habit sheet.
  const AddHabitSheet({this.habit, super.key});

  /// Existing habit when editing; null when creating.
  final HabitCard? habit;

  @override
  ConsumerState<AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends ConsumerState<AddHabitSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.habit?.title ?? '',
  );
  late final TextEditingController _anchor = TextEditingController(
    text: widget.habit?.anchorEvent ?? '',
  );
  late final TextEditingController _seed = TextEditingController(
    text: widget.habit?.seedAction ?? '',
  );
  late final TextEditingController _target = TextEditingController(
    text: widget.habit?.targetAction ?? '',
  );
  bool get _editing => widget.habit != null;
  List<PillarOption> _pillars = const [];
  String? _pillarId;
  bool _pillarsLoading = true;
  bool _pillarsFailed = false;
  bool _titleError = false;
  bool _anchorError = false;
  bool _seedError = false;
  bool _targetError = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (_editing) {
      _pillarsLoading = false;
    } else {
      _loadPillars();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _anchor.dispose();
    _seed.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _loadPillars() async {
    try {
      final repository = await ref.read(healthHabitsRepositoryProvider.future);
      final pillars = await repository.listPillars();
      if (!mounted) return;
      final preferred = pillars.where((p) => p.pillarKey == 'health');
      setState(() {
        _pillars = pillars;
        _pillarId = preferred.isNotEmpty
            ? preferred.first.id
            : (pillars.isEmpty ? null : pillars.first.id);
        _pillarsLoading = false;
        _pillarsFailed = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _pillarsLoading = false;
        _pillarsFailed = true;
      });
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final anchor = _anchor.text.trim();
    final seed = _seed.text.trim();
    final target = _target.text.trim();
    final pillarId = _pillarId;
    if (title.isEmpty ||
        anchor.isEmpty ||
        seed.isEmpty ||
        target.isEmpty ||
        (!_editing && pillarId == null)) {
      setState(() {
        _titleError = title.isEmpty;
        _anchorError = anchor.isEmpty;
        _seedError = seed.isEmpty;
        _targetError = target.isEmpty;
      });
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final controller = ref.read(healthHabitsControllerProvider.notifier);
    final ok = _editing
        ? await controller.updateHabit(
            widget.habit!.id,
            title: title,
            anchorEvent: anchor,
            seedAction: seed,
            targetAction: target,
          )
        : await controller.addHabit(
            title: title,
            pillarId: pillarId!,
            anchorEvent: anchor,
            seedAction: seed,
            targetAction: target,
          );
    if (!mounted) return;
    if (ok) {
      if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
        unawaited(HapticFeedback.lightImpact());
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadiusDirectional.vertical(
          top: Radius.circular(LifeOSTokens.radiusSheet),
        ),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm + inset,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _editing ? strings.editHabitTitle : strings.addHabitTitle,
                style: theme.textTheme.titleLarge,
              ),
              if (!_editing) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.incubatorNotice,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _title,
                decoration: InputDecoration(
                  labelText: strings.habitNameLabel,
                  errorText: _titleError ? strings.habitNameError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _anchor,
                decoration: InputDecoration(
                  labelText: strings.anchorLabel,
                  hintText: strings.anchorHint,
                  errorText: _anchorError ? strings.anchorError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _seed,
                decoration: InputDecoration(
                  labelText: strings.seedActionLabel,
                  errorText: _seedError ? strings.seedError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _target,
                decoration: InputDecoration(
                  labelText: strings.targetActionLabel,
                  errorText: _targetError ? strings.targetError : null,
                ),
                textInputAction: TextInputAction.done,
              ),
              if (!_editing) ...[
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(strings.pillarLabel, style: theme.textTheme.labelMedium),
                const SizedBox(height: LifeOSTokens.spaceXs),
                if (_pillarsLoading)
                  const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget)
                else if (_pillarsFailed)
                  Text(
                    strings.pillarUnavailable,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LifeOSTokens.statusUrgent,
                    ),
                  )
                else
                  Wrap(
                    spacing: LifeOSTokens.spaceXs,
                    runSpacing: LifeOSTokens.spaceXs,
                    children: [
                      for (final pillar in _pillars)
                        _PillarPill(
                          label: strings.pillarOptionLabel(pillar.pillarKey),
                          selected: _pillarId == pillar.id,
                          onTap: () => setState(() => _pillarId = pillar.id),
                        ),
                    ],
                  ),
              ],
              if (_failed) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.habitSaveError,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: dark
                        ? LifeOSTokens.statusUrgent
                        : LifeOSTokens.textPrimaryLight,
                  ),
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsButton(
                label: strings.saveHabit,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillarPill extends StatelessWidget {
  const _PillarPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = selected
        ? LifeOSTokens.pillarHealth
        : LifeOsTheme.secondaryText(theme.brightness);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected
            ? LifeOSTokens.pillarHealth.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              )
            : (dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
              minWidth: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Center(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
