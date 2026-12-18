/// Medical condition editor sheet: create/edit/delete conditions with safety
/// constraint keys and the mandatory non-diagnostic disclaimer (plan D9/D14).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/conditions_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_disclaimer_footer.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the condition editor sheet, optionally editing [condition].
Future<void> showConditionEditorSheet(
  BuildContext context, {
  ConditionCard? condition,
  ConditionSchema? schema,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => ConditionEditorSheet(
    condition: condition,
    schema: schema ?? const ConditionSchema.fallback(),
  ),
);

/// The condition editor sheet body.
class ConditionEditorSheet extends ConsumerStatefulWidget {
  /// Creates the condition editor sheet.
  const ConditionEditorSheet({
    this.condition,
    this.schema = const ConditionSchema.fallback(),
    super.key,
  });

  /// Existing condition when editing; null when creating.
  final ConditionCard? condition;

  /// Structured options from `GET /health/conditions/schema`.
  final ConditionSchema schema;

  @override
  ConsumerState<ConditionEditorSheet> createState() =>
      _ConditionEditorSheetState();
}

class _ConditionEditorSheetState extends ConsumerState<ConditionEditorSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.condition?.conditionName ?? '',
  );
  late String? _severity = _initialSeverity();
  final TextEditingController _customRule = TextEditingController();
  // Preserve whatever category the backend stored, including non-preset
  // values such as `musculoskeletal` or `transient`; only an explicit user
  // clear sends an empty string.
  late String? _category = widget.condition?.category;

  String? _initialSeverity() {
    final value = widget.condition?.severity?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  late bool _active = widget.condition?.active ?? true;
  late final Set<String> _selectedRules = {
    ...?widget.condition?.safetyConstraints,
  };
  bool _nameError = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _customRule.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _nameError = false;
    });
    final customKey = _customRule.text.trim();
    final rules = {
      ..._selectedRules,
      if (customKey.isNotEmpty) customKey,
    }.toList();
    final severity = _severity?.trim();
    final ok = await ref
        .read(conditionsControllerProvider.notifier)
        .save(
          conditionId: widget.condition?.id,
          conditionName: name,
          category: _category,
          severity: severity == null || severity.isEmpty ? null : severity,
          safetyConstraints: rules,
          active: _active,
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
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final title = widget.condition == null
        ? strings.conditionEditorTitleNew
        : strings.conditionEditorTitleEdit;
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
                  labelText: strings.conditionNameLabel,
                  errorText: _nameError ? strings.conditionNameError : null,
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.categoryLabel,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final category in {
                    for (final option in widget.schema.categories) option.wire,
                    if (_category != null && _category!.isNotEmpty) _category!,
                  })
                    _SelectablePill(
                      label: strings.categoryOptionLabel(category),
                      selected: _category == category,
                      onTap: () => setState(
                        () =>
                            _category = _category == category ? null : category,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.severityLabel,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final severity in {
                    for (final option in widget.schema.severities) option.wire,
                    if (_severity != null && _severity!.isNotEmpty) _severity!,
                  })
                    _SelectablePill(
                      label: strings.severityOptionLabel(severity),
                      selected: _severity == severity,
                      onTap: () => setState(
                        () =>
                            _severity = _severity == severity ? null : severity,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                strings.constraintsLabel,
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final key in {
                    for (final option in widget.schema.constraints) option.wire,
                    ...knownSafetyConstraintKeys,
                    ..._selectedRules,
                  })
                    _SelectablePill(
                      label: strings.constraintLabel(key),
                      selected: _selectedRules.contains(key),
                      onTap: () => setState(
                        () => _selectedRules.contains(key)
                            ? _selectedRules.remove(key)
                            : _selectedRules.add(key),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _customRule,
                decoration: InputDecoration(
                  labelText: strings.customRuleLabel,
                ),
                autocorrect: false,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.conditionActiveLabel,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Switch(
                    value: _active,
                    onChanged: (value) => setState(() => _active = value),
                  ),
                ],
              ),
              if (_failed) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.conditionSaveError,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.brightness == Brightness.dark
                        ? LifeOSTokens.statusUrgent
                        : LifeOSTokens.textPrimaryLight,
                  ),
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsButton(
                label: strings.saveCondition,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: strings.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const HealthDisclaimerFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectablePill extends StatelessWidget {
  const _SelectablePill({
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
