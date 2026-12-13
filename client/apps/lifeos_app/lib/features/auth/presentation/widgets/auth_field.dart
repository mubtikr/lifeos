import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Token-styled form field shared by the first-run auth screens: visible
/// label, error under the field, 48dp target and directional padding only
/// (Doc 01 §8-1, §8-4, §8-12; ui-ux-pro-max forms rules).
class AuthField extends StatefulWidget {
  /// Creates the field.
  const AuthField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscure = false,
    this.validator,
    this.textInputAction,
    this.autofillHints,
    super.key,
  });

  /// Visible field label.
  final String label;

  /// Bound controller.
  final TextEditingController controller;

  /// Keyboard type (email shows the @ keypad).
  final TextInputType? keyboardType;

  /// Whether to hide the value with a reveal toggle (passwords).
  final bool obscure;

  /// Validation callback; null skips validation for this field.
  final String? Function(String?)? validator;

  /// Next-focus affordance.
  final TextInputAction? textInputAction;

  /// Platform autofill hints.
  final Iterable<String>? autofillHints;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        bottom: LifeOSTokens.spaceSm,
      ),
      child: TextFormField(
        controller: widget.controller,
        keyboardType: widget.keyboardType,
        obscureText: _hidden,
        validator: widget.validator,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        style: theme.textTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: widget.label,
          filled: true,
          fillColor: theme.brightness == Brightness.dark
              ? LifeOSTokens.surfacesElevatedDark
              : LifeOSTokens.surfacesElevatedLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            borderSide: BorderSide(
              color: theme.brightness == Brightness.dark
                  ? LifeOSTokens.surfacesBorderSubtleDark
                  : LifeOSTokens.surfacesBorderSubtleLight,
            ),
          ),
          suffixIcon: widget.obscure
              ? IconButton(
                  tooltip: _hidden
                      ? AppLocalizations.of(context).showPassword
                      : AppLocalizations.of(context).hidePassword,
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: Icon(
                    _hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: LifeOsTheme.mutedText(theme.brightness),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
