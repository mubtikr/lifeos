import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Channel B: the locale-aware, structured Intentionality Friction Audit
/// (Doc 02 §2.3; T-W4-03 P0).
///
/// The user fills three guided fields — the Highlight they are stepping away
/// from, the app they are about to open and their honest reason. The composed
/// sentence follows the active locale template (English or Arabic) and is
/// validated per field; a valid sentence unlocks the shield for five minutes,
/// so no locale can get stuck in a silent validation loop.
class FrictionStatementView extends StatefulWidget {
  /// Creates the friction audit view.
  const FrictionStatementView({
    required this.strings,
    required this.highlight,
    required this.app,
    required this.reason,
    required this.showError,
    required this.grantFailed,
    required this.missing,
    required this.submitting,
    required this.onFieldChanged,
    required this.onSubmit,
    required this.onReturn,
    super.key,
  });

  /// Localized copy.
  final FocusShieldStrings strings;

  /// Current guided Highlight value.
  final String highlight;

  /// Current guided app value.
  final String app;

  /// Current guided reason value.
  final String reason;

  /// Whether inline validation messages are visible.
  final bool showError;

  /// True when the native unlock refused after a valid sentence.
  final bool grantFailed;

  /// Fields still missing or invalid.
  final Set<FrictionField> missing;

  /// True while the unlock is in flight.
  final bool submitting;

  /// Called when one guided field changes.
  final void Function(FrictionField field, String value) onFieldChanged;

  /// Called when the user continues (validates, then unlocks).
  final VoidCallback onSubmit;

  /// Returns to the Highlight screen.
  final VoidCallback onReturn;

  @override
  State<FrictionStatementView> createState() => _FrictionStatementViewState();
}

class _FrictionStatementViewState extends State<FrictionStatementView> {
  late final TextEditingController _highlightController = TextEditingController(
    text: widget.highlight,
  );
  late final TextEditingController _appController = TextEditingController(
    text: widget.app,
  );
  late final TextEditingController _reasonController = TextEditingController(
    text: widget.reason,
  );
  final FocusNode _highlightFocus = FocusNode();
  final FocusNode _appFocus = FocusNode();
  final FocusNode _reasonFocus = FocusNode();

  @override
  void didUpdateWidget(covariant FrictionStatementView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(_highlightController, widget.highlight);
    _sync(_appController, widget.app);
    _sync(_reasonController, widget.reason);
  }

  void _sync(TextEditingController controller, String value) {
    if (value != controller.text) {
      controller.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
  }

  @override
  void dispose() {
    _highlightController.dispose();
    _appController.dispose();
    _reasonController.dispose();
    _highlightFocus.dispose();
    _appFocus.dispose();
    _reasonFocus.dispose();
    super.dispose();
  }

  bool _hasErrorFor(FrictionField field) =>
      widget.showError && widget.missing.contains(field);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: dark
          ? LifeOSTokens.textSecondaryDark
          : LifeOSTokens.textSecondaryLight,
    );
    final strings = widget.strings;
    final parts = FrictionStatementParts(
      highlight: _highlightController.text,
      app: _appController.text,
      reason: _reasonController.text,
    );
    final hasAnyInput =
        parts.highlight.trim().isNotEmpty ||
        parts.app.trim().isNotEmpty ||
        parts.reason.trim().isNotEmpty;
    final legacyFailed = widget.showError && widget.missing.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.frictionTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(strings.frictionInstruction, style: secondary),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsSurface(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
          child: Text(strings.frictionTemplate, style: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _Field(
          key: const ValueKey<String>('friction-highlight'),
          controller: _highlightController,
          focusNode: _highlightFocus,
          label: strings.frictionHighlightLabel,
          errorText: _hasErrorFor(FrictionField.highlight)
              ? strings.frictionFieldError(FrictionField.highlight)
              : null,
          enabled: !widget.submitting,
          textInputAction: TextInputAction.next,
          autofocus: true,
          onChanged: (value) =>
              widget.onFieldChanged(FrictionField.highlight, value),
          onSubmitted: (_) => _appFocus.requestFocus(),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _Field(
          key: const ValueKey<String>('friction-app'),
          controller: _appController,
          focusNode: _appFocus,
          label: strings.frictionAppLabel,
          errorText: _hasErrorFor(FrictionField.app)
              ? strings.frictionFieldError(FrictionField.app)
              : null,
          enabled: !widget.submitting,
          textInputAction: TextInputAction.next,
          onChanged: (value) => widget.onFieldChanged(FrictionField.app, value),
          onSubmitted: (_) => _reasonFocus.requestFocus(),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _Field(
          key: const ValueKey<String>('friction-reason'),
          controller: _reasonController,
          focusNode: _reasonFocus,
          label: strings.frictionReasonLabel,
          errorText: _hasErrorFor(FrictionField.reason)
              ? strings.frictionFieldError(FrictionField.reason)
              : null,
          enabled: !widget.submitting,
          textInputAction: TextInputAction.done,
          onChanged: (value) =>
              widget.onFieldChanged(FrictionField.reason, value),
          onSubmitted: (_) => _submit(),
        ),
        if (legacyFailed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.frictionError,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        if (hasAnyInput && widget.missing.isEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsSurface(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Text(
              strings.frictionPreview(parts),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dark
                    ? LifeOSTokens.textPrimaryDark
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ),
        ],
        if (widget.grantFailed) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          ErrorStateView(
            title: strings.grantFailedTitle,
            message: strings.grantFailedMessage,
            retryLabel: strings.retry,
            onRetry: widget.submitting ? null : widget.onSubmit,
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: widget.submitting
              ? strings.frictionSubmittingLabel
              : strings.continueLabel,
          onPressed: widget.submitting ? null : _submit,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.returnToFocus,
          onPressed: widget.submitting ? null : widget.onReturn,
        ),
      ],
    );
  }

  void _submit() {
    if (widget.submitting) return;
    widget.onSubmit();
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.errorText,
    required this.enabled,
    required this.textInputAction,
    required this.onChanged,
    required this.onSubmitted,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String? errorText;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final radius = BorderRadius.circular(LifeOSTokens.radiusCardIos);
    final errorColor = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      textInputAction: textInputAction,
      textCapitalization: TextCapitalization.sentences,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: dark
            ? LifeOSTokens.textPrimaryDark
            : LifeOSTokens.textPrimaryLight,
      ),
      cursorColor: LifeOSTokens.pillarHighlight,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
        floatingLabelStyle: const TextStyle(
          color: LifeOSTokens.pillarHighlight,
        ),
        errorText: errorText,
        errorMaxLines: 2,
        errorStyle: TextStyle(color: errorColor),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceSm,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: border),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(
            color: LifeOSTokens.pillarHighlight,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: errorColor, width: 1.5),
        ),
      ),
    );
  }
}
