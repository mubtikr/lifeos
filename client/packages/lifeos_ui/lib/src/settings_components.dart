import 'package:lifeos_ui/src/direction.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Grouped settings section: caption + rounded surface with divided rows.
class LifeOsSettingsSection extends StatelessWidget {
  /// Creates a settings section.
  const LifeOsSettingsSection({
    required this.title,
    required this.children,
    this.footer,
    super.key,
  });

  /// Section caption (localized).
  final String title;

  /// Rows inside the section.
  final List<Widget> children;

  /// Optional footer note under the group.
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: LifeOSTokens.spaceXs,
            bottom: LifeOSTokens.spaceXs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.labelMd?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ),
        ),
        Material(
          color: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
            side: BorderSide(color: border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  Divider(
                    height: 1,
                    indent: LifeOSTokens.spaceSm,
                    color: border,
                  ),
              ],
            ],
          ),
        ),
        if (footer != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: LifeOSTokens.spaceXs,
            ),
            child: Text(
              footer!,
              style: theme.textTheme.bodySm?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One grouped settings row with optional leading/trailing and destructive
/// styling; maintains a ≥48dp touch target.
class LifeOsSettingsRow extends StatelessWidget {
  /// Creates a settings row.
  const LifeOsSettingsRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.destructive = false,
    this.enabled = true,
    this.showChevron = true,
    this.semanticsLabel,
    super.key,
  });

  /// Row title.
  final String title;

  /// Optional supporting copy.
  final String? subtitle;

  /// Optional leading icon or widget.
  final Widget? leading;

  /// Optional trailing widget (overrides the default chevron).
  final Widget? trailing;

  /// Tap handler; `null` renders a non-interactive informational row.
  final VoidCallback? onTap;

  /// Long-press handler.
  final VoidCallback? onLongPress;

  /// Destructive colouring + semantics hint.
  final bool destructive;

  /// Whether interaction is enabled.
  final bool enabled;

  /// Shows the directional chevron when tappable and no trailing is given.
  final bool showChevron;

  /// Explicit semantic label.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = !enabled
        ? LifeOsTheme.mutedText(theme.brightness)
        : destructive
        ? LifeOsTheme.destructiveText(theme.brightness)
        : LifeOsTheme.primaryText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final interactive = enabled && onTap != null;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              IconTheme.merge(
                data: IconThemeData(
                  color: destructive && enabled ? foreground : secondary,
                  size: 22,
                ),
                child: leading!,
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLg?.copyWith(color: foreground),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodyMd?.copyWith(color: secondary),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: LifeOSTokens.spaceXs),
              trailing!,
            ] else if (interactive && showChevron) ...[
              const SizedBox(width: LifeOSTokens.spaceXs),
              DirectionalIcon(icon: Icons.chevron_right, color: secondary),
            ],
          ],
        ),
      ),
    );
    final content = Semantics(
      button: interactive,
      enabled: enabled,
      label: semanticsLabel,
      child: interactive
          ? InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: row,
            )
          : row,
    );
    return content;
  }
}

/// Label + switch row with calm token styling.
class LifeOsSwitchRow extends StatelessWidget {
  /// Creates a switch row.
  const LifeOsSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
    super.key,
  });

  /// Row title.
  final String title;

  /// Optional supporting copy.
  final String? subtitle;

  /// Current switch value.
  final bool value;

  /// Change handler; `null` disables the row.
  final ValueChanged<bool>? onChanged;

  /// Whether interaction is enabled.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile.adaptive(
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceSm,
      ),
      title: Text(title, style: theme.textTheme.bodyLg),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: theme.textTheme.bodyMd?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
      value: value,
      onChanged: enabled ? onChanged : null,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

/// One selectable option of [LifeOsSegmentedChoice].
class LifeOsChoiceOption<T> {
  /// Creates a choice option.
  const LifeOsChoiceOption({
    required this.value,
    required this.label,
    this.icon,
  });

  /// Value handed back on selection.
  final T value;

  /// Localized option label.
  final String label;

  /// Optional icon.
  final IconData? icon;
}

/// Shared segmented single-choice row for settings / appearance / language.
class LifeOsSegmentedChoice<T> extends StatelessWidget {
  /// Creates a segmented choice row.
  const LifeOsSegmentedChoice({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.showTitle = true,
    super.key,
  });

  /// Row label (localized).
  final String title;

  /// Whether to render [title] above the control.
  final bool showTitle;

  /// Offered options.
  final List<LifeOsChoiceOption<T>> options;

  /// Current value.
  final T selected;

  /// Applied immediately on tap.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(
            title,
            style: theme.textTheme.labelLg?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<T>(
            segments: [
              for (final option in options)
                ButtonSegment<T>(
                  value: option.value,
                  icon: option.icon == null ? null : Icon(option.icon),
                  label: Text(option.label, textAlign: TextAlign.center),
                ),
            ],
            selected: {selected},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(
                0,
                LifeOSTokens.geometryControlHeightTouch,
              ),
              textStyle: theme.textTheme.labelMd,
            ),
            onSelectionChanged: (selection) => onSelected(selection.first),
          ),
        ),
      ],
    );
  }
}
