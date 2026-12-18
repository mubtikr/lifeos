import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Channel B: the Intentionality Friction Audit (Doc 02 §2.3).
///
/// The user must type out the mandated sentence — "I am actively breaking
/// focus on … in order to open … because …." — before continuing.
class FrictionStatementView extends StatefulWidget {
  /// Creates the friction statement view.
  const FrictionStatementView({
    required this.strings,
    required this.statement,
    required this.showError,
    required this.onChanged,
    required this.onSubmit,
    required this.onReturn,
    super.key,
  });

  /// Localized copy.
  final FocusShieldStrings strings;

  /// Current statement text.
  final String statement;

  /// Whether the inline validation message is visible.
  final bool showError;

  /// Called whenever the statement text changes.
  final ValueChanged<String> onChanged;

  /// Called when the user continues.
  final VoidCallback onSubmit;

  /// Returns to the Highlight screen.
  final VoidCallback onReturn;

  @override
  State<FrictionStatementView> createState() => _FrictionStatementViewState();
}

class _FrictionStatementViewState extends State<FrictionStatementView> {
  late final TextEditingController _textController = TextEditingController(
    text: widget.statement,
  );

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    final errorColor = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.strings.frictionTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(widget.strings.frictionInstruction, style: secondary),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsSurface(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
          child: Text(
            widget.strings.frictionTemplate,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.textSecondaryDark
                  : LifeOSTokens.textSecondaryLight,
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsSurface(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceSm,
            vertical: LifeOSTokens.spaceXs,
          ),
          child: TextField(
            controller: _textController,
            onChanged: widget.onChanged,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: dark
                  ? LifeOSTokens.textPrimaryDark
                  : LifeOSTokens.textPrimaryLight,
            ),
            cursorColor: LifeOSTokens.pillarHighlight,
            decoration: InputDecoration(
              labelText: widget.strings.frictionFieldLabel,
              labelStyle: TextStyle(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
              errorText: widget.showError ? widget.strings.frictionError : null,
              errorStyle: TextStyle(color: errorColor),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: widget.strings.continueLabel,
          onPressed: widget.onSubmit,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: widget.strings.returnToFocus,
          onPressed: widget.onReturn,
        ),
      ],
    );
  }
}
