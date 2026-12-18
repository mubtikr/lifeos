import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Restrained selectable chip (filter/choice) with a ≥44pt touch target.
class LifeOsChip extends StatelessWidget {
  /// Creates a chip.
  const LifeOsChip({
    required this.label,
    this.selected = false,
    this.onSelected,
    this.icon,
    this.enabled = true,
    this.semanticLabel,
    super.key,
  });

  /// Localized label.
  final String label;

  /// Selected state.
  final bool selected;

  /// Tap handler; `null` renders a static tag-like chip.
  final ValueChanged<bool>? onSelected;

  /// Optional leading icon.
  final IconData? icon;

  /// Whether the chip is enabled.
  final bool enabled;

  /// Optional semantic label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = !enabled
        ? (dark
              ? LifeOSTokens.surfacesSunkenDark
              : LifeOSTokens.surfacesSunkenLight)
        : selected
        ? (dark
              ? LifeOSTokens.surfacesSelectedDark
              : LifeOSTokens.surfacesSelectedLight)
        : (dark
              ? LifeOSTokens.surfacesSurfaceDark
              : LifeOSTokens.surfacesSurfaceLight);
    final foreground = !enabled
        ? LifeOsTheme.mutedText(theme.brightness)
        : selected
        ? LifeOsTheme.primaryText(theme.brightness)
        : LifeOsTheme.secondaryText(theme.brightness);
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final child = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.geometryIosMinTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space2xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: LifeOSTokens.space2xs),
            ],
            Text(
              label,
              style: theme.textTheme.labelMd?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: onSelected != null,
      selected: selected,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        color: background,
        shape: StadiumBorder(side: BorderSide(color: border)),
        clipBehavior: Clip.antiAlias,
        child: onSelected == null
            ? child
            : InkWell(
                onTap: enabled ? () => onSelected!(!selected) : null,
                canRequestFocus: enabled,
                child: child,
              ),
      ),
    );
  }
}

/// One option of a [LifeOsFilterChipGroup].
class LifeOsFilterOption<T> {
  /// Creates a filter option.
  const LifeOsFilterOption({
    required this.value,
    required this.label,
    this.icon,
  });

  /// Option value.
  final T value;

  /// Localized label.
  final String label;

  /// Optional icon.
  final IconData? icon;
}

/// Wrapping group of filter chips (single- or multi-select).
class LifeOsFilterChipGroup<T> extends StatelessWidget {
  /// Creates a filter chip group.
  const LifeOsFilterChipGroup({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.multiSelect = false,
    super.key,
  });

  /// Available options.
  final List<LifeOsFilterOption<T>> options;

  /// Currently selected values.
  final Set<T> selected;

  /// Called with the next selection set.
  final ValueChanged<Set<T>> onChanged;

  /// Whether multiple values can be selected.
  final bool multiSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final option in options)
          LifeOsChip(
            label: option.label,
            icon: option.icon,
            selected: selected.contains(option.value),
            onSelected: (value) {
              if (multiSelect) {
                final next = {...selected};
                if (value) {
                  next.add(option.value);
                } else {
                  next.remove(option.value);
                }
                onChanged(next);
              } else {
                onChanged(value ? {option.value} : <T>{});
              }
            },
          ),
      ],
    );
  }
}

/// Semantic tone for [LifeOsTag].
enum LifeOsTagTone {
  /// Neutral metadata.
  neutral,

  /// Informational.
  info,

  /// Positive / healthy.
  positive,

  /// Caution.
  warning,

  /// Urgent / destructive.
  urgent,
}

/// Small non-interactive metadata tag/pill (no fake affordance).
class LifeOsTag extends StatelessWidget {
  /// Creates a tag.
  const LifeOsTag({
    required this.label,
    this.tone = LifeOsTagTone.neutral,
    this.icon,
    super.key,
  });

  /// Localized label.
  final String label;

  /// Semantic tone.
  final LifeOsTagTone tone;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (background, foreground) = switch (tone) {
      LifeOsTagTone.neutral => (
        dark
            ? LifeOSTokens.surfacesSelectedDark
            : LifeOSTokens.surfacesSelectedLight,
        LifeOsTheme.secondaryText(theme.brightness),
      ),
      LifeOsTagTone.info => (
        dark
            ? LifeOSTokens.surfacesInfoSurfaceDark
            : LifeOSTokens.surfacesInfoSurfaceLight,
        LifeOsTheme.infoText(theme.brightness),
      ),
      LifeOsTagTone.positive => (
        dark
            ? LifeOSTokens.surfacesSelectedDark
            : LifeOSTokens.surfacesSelectedLight,
        LifeOsTheme.statusText(theme.brightness, 'positive'),
      ),
      LifeOsTagTone.warning => (
        dark
            ? LifeOSTokens.surfacesSelectedDark
            : LifeOSTokens.surfacesSelectedLight,
        LifeOsTheme.statusText(theme.brightness, 'warning'),
      ),
      LifeOsTagTone.urgent => (
        dark
            ? LifeOSTokens.destructiveContainerDark
            : LifeOSTokens.destructiveContainerLight,
        LifeOsTheme.destructiveText(theme.brightness),
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space3xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: foreground),
              const SizedBox(width: LifeOSTokens.space3xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSm?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Read-only status pill (e.g. "Synced", "Laser active").
class LifeOsPill extends StatelessWidget {
  /// Creates a pill.
  const LifeOsPill({
    required this.label,
    this.icon,
    this.tone = LifeOsTagTone.neutral,
    super.key,
  });

  /// Localized label.
  final String label;

  /// Optional leading icon.
  final IconData? icon;

  /// Semantic tone.
  final LifeOsTagTone tone;

  @override
  Widget build(BuildContext context) {
    return LifeOsTag(label: label, icon: icon, tone: tone);
  }
}
