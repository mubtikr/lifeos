/// Add / Edit lab result sheet (TASK-304B plan §4.9, Doc 03 §3.4-3;
/// T-W3-02 edit + delete support and honest validation).
///
/// Creates a `health_lab_results` row (`POST /api/v1/health/labs/results`) or
/// updates an existing one (`PATCH /api/v1/health/labs/results/{id}`) with
/// labelled fields, exact-decimal validation, date/reference-range checks and
/// inline errors.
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

/// Opens the Add/Edit lab result sheet, optionally editing [existing].
Future<void> showAddLabResultSheet(
  BuildContext context, {
  LabResultView? existing,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => AddLabResultSheet(existing: existing),
);

/// The Add/Edit lab result sheet body.
class AddLabResultSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const AddLabResultSheet({this.existing, super.key});

  /// Existing lab result when editing; null when creating.
  final LabResultView? existing;

  @override
  ConsumerState<AddLabResultSheet> createState() => _AddLabResultSheetState();
}

class _AddLabResultSheetState extends ConsumerState<AddLabResultSheet> {
  late final TextEditingController _biomarker = TextEditingController(
    text: widget.existing?.biomarkerKey ?? '',
  );
  late final TextEditingController _panel = TextEditingController(
    text: widget.existing?.panelName ?? '',
  );
  late final TextEditingController _value = TextEditingController(
    text: widget.existing?.value?.formatTrimmed() ?? '',
  );
  late final TextEditingController _unit = TextEditingController(
    text: widget.existing?.unit ?? '',
  );
  late final TextEditingController _refLow = TextEditingController(
    text: widget.existing?.refLow?.formatTrimmed() ?? '',
  );
  late final TextEditingController _refHigh = TextEditingController(
    text: widget.existing?.refHigh?.formatTrimmed() ?? '',
  );
  late final TextEditingController _testedAt = TextEditingController(
    text: widget.existing?.testedAt == null
        ? ''
        : formatIsoCivilDate(widget.existing!.testedAt!.toLocal()),
  );
  late final TextEditingController _nextDue = TextEditingController(
    text: widget.existing?.nextDueDate == null
        ? ''
        : formatIsoCivilDate(widget.existing!.nextDueDate!),
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.existing?.notes ?? '',
  );

  bool _biomarkerError = false;
  bool _valueError = false;
  bool _refLowError = false;
  bool _refHighError = false;
  bool _refError = false;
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
    _notes.dispose();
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
    final parsedValue = LabNumber.tryParse(valueText);
    final valueError = valueText.isEmpty || parsedValue == null;
    final parsedLow = LabNumber.tryParse(refLowText);
    final parsedHigh = LabNumber.tryParse(refHighText);
    final refLowError = refLowText.isNotEmpty && parsedLow == null;
    final refHighError = refHighText.isNotEmpty && parsedHigh == null;
    final refError =
        !refLowError &&
        !refHighError &&
        parsedLow != null &&
        parsedHigh != null &&
        parsedHigh.compareTo(parsedLow) <= 0;
    final testedAt = testedAtText.isEmpty ? null : parseCivilDate(testedAtText);
    final nextDue = nextDueText.isEmpty ? null : parseCivilDate(nextDueText);
    final testedAtError = testedAtText.isNotEmpty && testedAt == null;
    final nextDueError = nextDueText.isNotEmpty && nextDue == null;

    setState(() {
      _biomarkerError = biomarkerError;
      _valueError = valueError;
      _refLowError = refLowError;
      _refHighError = refHighError;
      _refError = refError;
      _testedAtError = testedAtError;
      _nextDueError = nextDueError;
      _failed = false;
    });
    if (biomarkerError ||
        valueError ||
        refLowError ||
        refHighError ||
        refError ||
        testedAtError ||
        nextDueError) {
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);

    final panel = _panel.text.trim();
    final unit = _unit.text.trim();
    final notes = _notes.text.trim();
    final testedAtIso = testedAt == null
        ? null
        : DateTime(
            testedAt.year,
            testedAt.month,
            testedAt.day,
            9,
          ).toUtc().toIso8601String();
    final nextDueIso = nextDue == null ? null : formatIsoCivilDate(nextDue);
    final controller = ref.read(regimenStackControllerProvider.notifier);
    final bool ok;
    if (widget.existing == null) {
      ok = await controller.addLabResult(
        biomarkerKey: biomarker,
        panelName: panel.isEmpty ? null : panel,
        value: valueText,
        unit: unit.isEmpty ? null : unit,
        refLow: refLowText.isEmpty ? null : refLowText,
        refHigh: refHighText.isEmpty ? null : refHighText,
        testedAt: testedAtIso,
        nextDueDate: nextDueIso,
        notes: notes.isEmpty ? null : notes,
      );
    } else {
      ok = await controller.updateLabResult(
        widget.existing!.id,
        biomarkerKey: biomarker,
        panelName: panel.isEmpty ? '' : panel,
        value: valueText,
        unit: unit.isEmpty ? '' : unit,
        refLow: refLowText,
        refHigh: refHighText,
        testedAt: testedAtIso ?? '',
        nextDueDate: nextDueIso ?? '',
        notes: notes,
      );
    }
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
    final title = widget.existing == null
        ? strings.addLabTitle
        : strings.labEditTitle;
    final refErrorText = _refError
        ? strings.labRefError
        : (_refHighError ? strings.labValueError : null);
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
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _biomarker,
                decoration: InputDecoration(
                  labelText: strings.biomarkerFieldLabel,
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
                  errorText: refErrorText,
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
                  errorText: _testedAtError ? strings.labDateError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _nextDue,
                decoration: InputDecoration(
                  labelText: strings.nextDueLabel,
                  errorText: _nextDueError ? strings.labDateError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _notes,
                decoration: InputDecoration(labelText: strings.labNotesLabel),
                maxLines: 3,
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
