/// Add lab result sheet (TASK-304B plan §4.9, Doc 03 §3.4-3).
///
/// Creates a `health_lab_results` row through the live
/// `POST /api/v1/health/labs/results` route (TASK-304A) with labelled fields,
/// exact-decimal validation and inline errors.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Add lab result sheet.
Future<void> showAddLabResultSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddLabResultSheet(),
    );

/// The Add lab result sheet body.
class AddLabResultSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const AddLabResultSheet({super.key});

  @override
  ConsumerState<AddLabResultSheet> createState() => _AddLabResultSheetState();
}

class _AddLabResultSheetState extends ConsumerState<AddLabResultSheet> {
  final TextEditingController _biomarker = TextEditingController();
  final TextEditingController _panel = TextEditingController();
  final TextEditingController _value = TextEditingController();
  final TextEditingController _unit = TextEditingController();
  final TextEditingController _refLow = TextEditingController();
  final TextEditingController _refHigh = TextEditingController();
  final TextEditingController _testedAt = TextEditingController();
  final TextEditingController _nextDue = TextEditingController();

  bool _biomarkerError = false;
  bool _valueError = false;
  bool _refLowError = false;
  bool _refHighError = false;
  bool _testedAtError = false;
  bool _nextDueError = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _biomarker.dispose();
    _panel.dispose();
    _value.dispose();
    _unit.dispose();
    _refLow.dispose();
    _refHigh.dispose();
    _testedAt.dispose();
    _nextDue.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final biomarker = _biomarker.text.trim();
    final valueText = _value.text.trim();
    final refLowText = _refLow.text.trim();
    final refHighText = _refHigh.text.trim();
    final testedAtText = _testedAt.text.trim();
    final nextDueText = _nextDue.text.trim();

    final biomarkerError = biomarker.isEmpty;
    final valueError =
        valueText.isEmpty || LabNumber.tryParse(valueText) == null;
    final refLowError =
        refLowText.isNotEmpty && LabNumber.tryParse(refLowText) == null;
    final refHighError =
        refHighText.isNotEmpty && LabNumber.tryParse(refHighText) == null;
    final testedAt = testedAtText.isEmpty ? null : parseCivilDate(testedAtText);
    final nextDue = nextDueText.isEmpty ? null : parseCivilDate(nextDueText);
    final testedAtError = testedAtText.isNotEmpty && testedAt == null;
    final nextDueError = nextDueText.isNotEmpty && nextDue == null;

    setState(() {
      _biomarkerError = biomarkerError;
      _valueError = valueError;
      _refLowError = refLowError;
      _refHighError = refHighError;
      _testedAtError = testedAtError;
      _nextDueError = nextDueError;
      _failed = false;
    });
    if (biomarkerError ||
        valueError ||
        refLowError ||
        refHighError ||
        testedAtError ||
        nextDueError) {
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);

    final panel = _panel.text.trim();
    final unit = _unit.text.trim();
    final ok = await ref
        .read(regimenStackControllerProvider.notifier)
        .addLabResult(
          biomarkerKey: biomarker,
          panelName: panel.isEmpty ? null : panel,
          value: valueText,
          unit: unit.isEmpty ? null : unit,
          refLow: refLowText.isEmpty ? null : refLowText,
          refHigh: refHighText.isEmpty ? null : refHighText,
          testedAt: testedAt == null
              ? null
              : DateTime(
                  testedAt.year,
                  testedAt.month,
                  testedAt.day,
                  9,
                ).toUtc().toIso8601String(),
          nextDueDate: nextDue == null ? null : formatIsoCivilDate(nextDue),
        );
    if (!mounted) return;
    if (ok) {
      if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
        unawaited(HapticFeedback.lightImpact());
      }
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
              Text(strings.addLabTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _biomarker,
                decoration: InputDecoration(
                  labelText: strings.biomarkerLabel,
                  helperText: strings.biomarkerHint,
                  errorText: _biomarkerError ? strings.biomarkerError : null,
                ),
                autocorrect: false,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _panel,
                decoration: InputDecoration(labelText: strings.panelNameLabel),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _value,
                decoration: InputDecoration(
                  labelText: strings.labValueLabel,
                  errorText: _valueError ? strings.labValueError : null,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _unit,
                decoration: InputDecoration(labelText: strings.labUnitLabel),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _refLow,
                decoration: InputDecoration(
                  labelText: strings.refLowLabel,
                  errorText: _refLowError ? strings.labValueError : null,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _refHigh,
                decoration: InputDecoration(
                  labelText: strings.refHighLabel,
                  errorText: _refHighError ? strings.labValueError : null,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _testedAt,
                decoration: InputDecoration(
                  labelText: strings.testedAtLabel,
                  errorText: _testedAtError ? strings.labValueError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _nextDue,
                decoration: InputDecoration(
                  labelText: strings.nextDueLabel,
                  errorText: _nextDueError ? strings.labValueError : null,
                ),
                textInputAction: TextInputAction.done,
              ),
              if (_failed) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.labSaveError,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: dark
                        ? LifeOSTokens.statusUrgent
                        : LifeOSTokens.textPrimaryLight,
                  ),
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsButton(
                label: strings.saveLab,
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
