import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/src/momentum_ring.dart';
import 'package:lifeos_ui/src/numerals.dart';
import 'package:material_ui/material_ui.dart';

/// Labeled text field with helper/error text and token decoration.
class LifeOsTextField extends StatelessWidget {
  /// Creates a text field.
  const LifeOsTextField({
    this.label,
    this.hint,
    this.helper,
    this.error,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.focusNode,
    super.key,
  });

  /// Field label.
  final String? label;

  /// Placeholder hint.
  final String? hint;

  /// Helper sentence below the field.
  final String? helper;

  /// Error sentence replacing the helper.
  final String? error;

  /// Text controller.
  final TextEditingController? controller;

  /// Change handler.
  final ValueChanged<String>? onChanged;

  /// Submit handler.
  final ValueChanged<String>? onSubmitted;

  /// Keyboard type.
  final TextInputType? keyboardType;

  /// Keyboard action.
  final TextInputAction? textInputAction;

  /// Leading icon.
  final IconData? prefixIcon;

  /// Trailing icon.
  final IconData? suffixIcon;

  /// Whether the value is obscured.
  final bool obscureText;

  /// Whether editing is enabled.
  final bool enabled;

  /// Whether the field autofocuses.
  final bool autofocus;

  /// Line count.
  final int? maxLines;

  /// Optional focus node.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      enabled: enabled,
      autofocus: autofocus,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        errorText: error,
        helperMaxLines: 2,
        errorMaxLines: 2,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
        suffixIcon: suffixIcon == null ? null : Icon(suffixIcon),
      ),
    );
  }
}

/// One option of a [LifeOsDropdown].
class LifeOsDropdownItem<T> {
  /// Creates a dropdown item.
  const LifeOsDropdownItem({required this.value, required this.label});

  /// Item value.
  final T value;

  /// Localized label.
  final String label;
}

/// Token-styled dropdown / picker with a labeled field.
class LifeOsDropdown<T> extends StatelessWidget {
  /// Creates a dropdown.
  const LifeOsDropdown({
    required this.items,
    required this.value,
    required this.onChanged,
    this.label,
    this.hint,
    this.enabled = true,
    super.key,
  });

  /// Available items.
  final List<LifeOsDropdownItem<T>> items;

  /// Selected value (or null).
  final T? value;

  /// Selection handler; `null` disables the dropdown.
  final ValueChanged<T?>? onChanged;

  /// Field label.
  final String? label;

  /// Placeholder hint.
  final String? hint;

  /// Whether selection is enabled.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, hintText: hint),
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
      items: [
        for (final item in items)
          DropdownMenuItem<T>(value: item.value, child: Text(item.label)),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}

/// Ring metric with label, tabular value and optional caption.
class LifeOsRingMetric extends StatelessWidget {
  /// Creates a ring metric.
  const LifeOsRingMetric({
    required this.value,
    required this.label,
    this.max = 100,
    this.caption,
    this.size = 96,
    this.pillarColor,
    super.key,
  });

  /// Current value.
  final double value;

  /// Maximum value (default 100).
  final double max;

  /// Localized metric label.
  final String label;

  /// Optional supporting caption.
  final String? caption;

  /// Ring diameter.
  final double size;

  /// Optional ring colour.
  final Color? pillarColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = max <= 0 ? 0.0 : (value / max) * 100;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MomentumRing(
          value: percent,
          size: size,
          pillarColor: pillarColor,
          semanticLabel: '$label $percent%',
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(label, style: theme.textTheme.labelMd),
        if (caption != null)
          Text(
            caption!,
            style: theme.textTheme.bodySm?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
      ],
    );
  }
}

/// Linear meter with label, tabular value and semantic progress.
class LifeOsMeter extends StatelessWidget {
  /// Creates a meter.
  const LifeOsMeter({
    required this.value,
    this.max = 100,
    this.label,
    this.caption,
    this.pillarColor,
    super.key,
  });

  /// Current value.
  final double value;

  /// Maximum value (default 100).
  final double max;

  /// Optional label above the bar.
  final String? label;

  /// Optional caption below the bar.
  final String? caption;

  /// Optional bar color.
  final Color? pillarColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final progress = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    final color =
        pillarColor ??
        (dark
            ? LifeOSTokens.pillarHighlight
            : LifeOSTokens.pillarInkHighlightLight);
    final track = dark
        ? LifeOSTokens.surfacesSelectedDark
        : LifeOSTokens.surfacesSelectedLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Row(
            children: [
              Expanded(child: Text(label!, style: theme.textTheme.labelMd)),
              LifeOsTabularText(
                '${(progress * 100).round()}%',
                style: theme.textTheme.labelMd,
              ),
            ],
          ),
        if (label != null) const SizedBox(height: LifeOSTokens.spaceXs),
        Semantics(
          label: label,
          value: '${(progress * 100).round()}%',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: LifeOSTokens.spaceXs,
              color: color,
              backgroundColor: track,
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: LifeOSTokens.space2xs),
          Text(
            caption!,
            style: theme.textTheme.bodySm?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ],
      ],
    );
  }
}
