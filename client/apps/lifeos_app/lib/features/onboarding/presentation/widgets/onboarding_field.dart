import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-styled wizard field: visible label, helper/hint, error under the
/// field, 48dp target, directional spacing only (Doc 01 §8-1, §8-4, §8-12;
/// ui-ux-pro-max forms rules: label every input, validate on submit).
class OnboardingField extends StatelessWidget {
  /// Creates the field.
  const OnboardingField({
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.keyboardType,
    this.textInputAction,
    this.suffix,
    super.key,
  });

  /// Visible field label.
  final String label;

  /// Bound controller (disposed by the owning screen).
  final TextEditingController controller;

  /// Optional helper/hint copy.
  final String? hint;

  /// 1 for a single line, more for a narrative block.
  final int maxLines;

  /// Validation callback.
  final String? Function(String?)? validator;

  /// Change callback used for draft autosave.
  final ValueChanged<String>? onChanged;

  /// Keyboard type (decimal for hours).
  final TextInputType? keyboardType;

  /// Next-focus affordance.
  final TextInputAction? textInputAction;

  /// Unit suffix (e.g. the localized hour suffix).
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceSm),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        onChanged: onChanged,
        textInputAction: textInputAction,
        style: theme.textTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixText: suffix,
          alignLabelWithHint: maxLines > 1,
          filled: true,
          fillColor: dark
              ? LifeOSTokens.surfacesElevatedDark
              : LifeOSTokens.surfacesElevatedLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            borderSide: BorderSide(
              color: dark
                  ? LifeOSTokens.surfacesBorderSubtleDark
                  : LifeOSTokens.surfacesBorderSubtleLight,
            ),
          ),
        ),
      ),
    );
  }
}
