/// Add / Edit regimen sheet (TASK-304B plan §4.9, Doc 03 §3.4-1).
///
/// Creates or partially updates a regimen through the live
/// `POST/PATCH /api/v1/health/regimens` routes (TASK-304A); supplies the
/// Regimen & Labs section's Empty-state primary CTA and the Stock card's Edit
/// action. Follows the `ConditionEditorSheet` form conventions: labelled
/// fields with inline errors, 48dp pill chips, save in the thumb zone, and
/// the mandatory educational disclaimer.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_disclaimer_footer.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/selectable_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the regimen editor sheet, optionally editing [regimen].
Future<void> showRegimenEditorSheet(
  BuildContext context, {
  RegimenView? regimen,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => RegimenEditorSheet(regimen: regimen),
);

/// The regimen editor sheet body.
class RegimenEditorSheet extends ConsumerStatefulWidget {
  /// Creates the regimen editor sheet.
  const RegimenEditorSheet({this.regimen, super.key});

  /// Existing regimen when editing; null when creating.
  final RegimenView? regimen;

  @override
  ConsumerState<RegimenEditorSheet> createState() => _RegimenEditorSheetState();
}

class _RegimenEditorSheetState extends ConsumerState<RegimenEditorSheet> {
  static const _types = [
    'prescription_critical',
    'daily_supplement',
    'temporary_course',
    'as_needed_prn',
  ];
  static const _anchors = [
    'upon_waking_fasted',
    'after_fajr',
    'with_breakfast',
    'with_main_meal',
    'after_maghrib',
    'before_sleep',
    'fixed_time',
  ];
  static const _foodRules = [
    'empty_stomach',
    'with_meal',
    'with_fatty_meal',
    'any',
  ];

  late final TextEditingController _name = TextEditingController(
    text: widget.regimen?.name ?? '',
  );
  late final TextEditingController _ingredients = TextEditingController(
    text: (widget.regimen?.activeIngredients ?? const []).join(', '),
  );
  late final TextEditingController _dosageAmount = TextEditingController(
    text: widget.regimen?.dosageAmount ?? '',
  );
  late final TextEditingController _dosageUnit = TextEditingController(
    text: widget.regimen?.dosageUnit ?? '',
  );
  late final TextEditingController _fastedBuffer = TextEditingController(
    text: widget.regimen?.fastedBufferMin?.toString() ?? '',
  );
  late final TextEditingController _pillsRemaining = TextEditingController(
    text: widget.regimen?.pillsRemaining?.toString() ?? '',
  );
  late final TextEditingController _packSize = TextEditingController(
    text: widget.regimen?.packSize?.toString() ?? '',
  );
  late final TextEditingController _refillThreshold = TextEditingController(
    text: widget.regimen?.refillThresholdDays?.toString() ?? '',
  );
  late final TextEditingController _packCost = TextEditingController(
    text: widget.regimen?.estimatedPackCostEgp ?? '',
  );

  late String _type = widget.regimen?.regimenType ?? 'daily_supplement';
  late String? _anchor = widget.regimen?.timingAnchor;
  late String? _foodRule = widget.regimen?.foodRule;

  bool _nameError = false;
  bool _fastedBufferError = false;
  bool _pillsError = false;
  bool _packSizeError = false;
  bool _refillError = false;
  bool _packCostError = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _ingredients.dispose();
    _dosageAmount.dispose();
    _dosageUnit.dispose();
    _fastedBuffer.dispose();
    _pillsRemaining.dispose();
    _packSize.dispose();
    _refillThreshold.dispose();
    _packCost.dispose();
    super.dispose();
  }

  int? _parseInt(TextEditingController controller, void Function() markError) {
    final text = controller.text.trim();
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    if (parsed == null) {
      markError();
      return null;
    }
    return parsed;
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    var hasError = name.isEmpty;
    setState(() {
      _nameError = name.isEmpty;
      _fastedBufferError = false;
      _pillsError = false;
      _packSizeError = false;
      _refillError = false;
      _packCostError = false;
      _failed = false;
    });
    final fastedBuffer = _parseInt(
      _fastedBuffer,
      () => _fastedBufferError = true,
    );
    final pills = _parseInt(_pillsRemaining, () => _pillsError = true);
    final packSize = _parseInt(_packSize, () => _packSizeError = true);
    final refill = _parseInt(_refillThreshold, () => _refillError = true);
    final costText = _packCost.text.trim();
    if (costText.isNotEmpty && LabNumber.tryParse(costText) == null) {
      _packCostError = true;
    }
    if (_fastedBufferError ||
        _pillsError ||
        _packSizeError ||
        _refillError ||
        _packCostError) {
      hasError = true;
    }
    if (hasError) {
      setState(() {});
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);

    final ingredients = [
      for (final tag in _ingredients.text.split(','))
        if (tag.trim().isNotEmpty) tag.trim(),
    ];
    final dosageAmount = _dosageAmount.text.trim();
    final dosageUnit = _dosageUnit.text.trim();
    final controller = ref.read(regimenStackControllerProvider.notifier);
    final bool ok;
    if (widget.regimen == null) {
      ok = await controller.createRegimen(
        name: name,
        regimenType: _type,
        activeIngredients: ingredients,
        dosageAmount: dosageAmount.isEmpty ? null : dosageAmount,
        dosageUnit: dosageUnit.isEmpty ? null : dosageUnit,
        timingAnchor: _anchor,
        foodRule: _foodRule,
        fastedBufferMin: fastedBuffer,
        pillsRemaining: pills,
        packSize: packSize,
        refillThresholdDays: refill,
        estimatedPackCostEgp: costText.isEmpty ? null : costText,
      );
    } else {
      ok = await controller.updateRegimen(
        widget.regimen!.id,
        name: name,
        regimenType: _type,
        activeIngredients: ingredients,
        dosageAmount: dosageAmount.isEmpty ? '' : dosageAmount,
        dosageUnit: dosageUnit.isEmpty ? '' : dosageUnit,
        timingAnchor: _anchor ?? '',
        foodRule: _foodRule ?? '',
        fastedBufferMin: fastedBuffer,
        pillsRemaining: pills,
        packSize: packSize,
        refillThresholdDays: refill,
        estimatedPackCostEgp: costText.isEmpty ? '' : costText,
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
    final title = widget.regimen == null
        ? strings.addRegimenTitle
        : strings.editRegimenTitle;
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
                controller: _name,
                decoration: InputDecoration(
                  labelText: strings.regimenNameLabel,
                  errorText: _nameError ? strings.regimenNameError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.regimenTypeFieldLabel,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final wire in _types)
                    SelectablePill(
                      label: strings.regimenTypeOptionLabel(wire),
                      selected: _type == wire,
                      onTap: () => setState(() => _type = wire),
                    ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _ingredients,
                decoration: InputDecoration(
                  labelText: strings.ingredientsLabel,
                  helperText: strings.ingredientsHint,
                ),
                autocorrect: false,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _dosageAmount,
                decoration: InputDecoration(
                  labelText: strings.dosageAmountLabel,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _dosageUnit,
                decoration: InputDecoration(labelText: strings.dosageUnitLabel),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.regimenScheduleLabel,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.timingAnchorFieldLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  SelectablePill(
                    label: strings.clearScheduleCta,
                    selected: _anchor == null,
                    onTap: () => setState(() => _anchor = null),
                  ),
                  for (final wire in _anchors)
                    SelectablePill(
                      label: strings.timingAnchorOptionLabel(wire),
                      selected: _anchor == wire,
                      onTap: () => setState(
                        () => _anchor = _anchor == wire ? null : wire,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.foodRuleFieldLabel,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final wire in _foodRules)
                    SelectablePill(
                      label: strings.foodRuleOptionLabel(wire),
                      selected: _foodRule == wire,
                      onTap: () => setState(
                        () => _foodRule = _foodRule == wire ? null : wire,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _fastedBuffer,
                decoration: InputDecoration(
                  labelText: strings.fastedBufferLabel,
                  errorText: _fastedBufferError ? strings.labValueError : null,
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _pillsRemaining,
                decoration: InputDecoration(
                  labelText: strings.pillsRemainingLabel,
                  errorText: _pillsError ? strings.labValueError : null,
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _packSize,
                decoration: InputDecoration(
                  labelText: strings.packSizeLabel,
                  errorText: _packSizeError ? strings.labValueError : null,
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _refillThreshold,
                decoration: InputDecoration(
                  labelText: strings.refillThresholdLabel,
                  errorText: _refillError ? strings.labValueError : null,
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _packCost,
                decoration: InputDecoration(
                  labelText: strings.packCostLabel,
                  errorText: _packCostError ? strings.labValueError : null,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
              ),
              if (_failed) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.regimenSaveError,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: dark
                        ? LifeOSTokens.statusUrgent
                        : LifeOSTokens.textPrimaryLight,
                  ),
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsButton(
                label: strings.saveRegimen,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              HealthDisclaimerFooter(text: strings.regimenDisclaimer),
            ],
          ),
        ),
      ),
    );
  }
}
