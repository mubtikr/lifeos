import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/src/numerals.dart';
import 'package:material_ui/material_ui.dart';

/// One legend entry for a chart.
class LifeOsLegendItem {
  /// Creates a legend entry.
  const LifeOsLegendItem({required this.label, required this.color});

  /// Localized series label.
  final String label;

  /// Series colour token.
  final Color color;
}

/// Compact chart legend.
class LifeOsLegend extends StatelessWidget {
  /// Creates a legend.
  const LifeOsLegend({required this.items, super.key});

  /// Legend entries.
  final List<LifeOsLegendItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: LifeOSTokens.spaceSm,
      runSpacing: LifeOSTokens.space2xs,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: LifeOSTokens.spaceXs,
                height: LifeOSTokens.spaceXs,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: LifeOSTokens.space2xs),
              Text(
                item.label,
                style: theme.textTheme.labelSm?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Chart frame: title/subtitle, legend and bounded plotting area.
class LifeOsChartFrame extends StatelessWidget {
  /// Creates a chart frame.
  const LifeOsChartFrame({
    required this.child,
    this.title,
    this.subtitle,
    this.legend,
    this.height = 180,
    this.trailing,
    super.key,
  });

  /// Plotting widget.
  final Widget child;

  /// Optional chart title.
  final String? title;

  /// Optional chart subtitle.
  final String? subtitle;

  /// Optional legend entries.
  final List<LifeOsLegendItem>? legend;

  /// Plot height.
  final double height;

  /// Optional trailing widget in the header.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null || trailing != null) ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title!, style: theme.textTheme.titleMd),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySm?.copyWith(
                          color: LifeOsTheme.secondaryText(theme.brightness),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (legend != null && legend!.isNotEmpty) ...[
          LifeOsLegend(items: legend!),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        SizedBox(height: height, child: child),
      ],
    );
  }
}

/// Axis tick label (tabular numerals).
class LifeOsChartAxisLabel extends StatelessWidget {
  /// Creates an axis label.
  const LifeOsChartAxisLabel({
    required this.label,
    this.selected = false,
    super.key,
  });

  /// Axis text.
  final String label;

  /// Whether the tick is highlighted.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LifeOsTabularText(
      label,
      style: theme.textTheme.labelSm?.copyWith(
        color: selected
            ? LifeOsTheme.primaryText(theme.brightness)
            : LifeOsTheme.secondaryText(theme.brightness),
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}

/// Floating chart tooltip surface.
class LifeOsChartTooltip extends StatelessWidget {
  /// Creates a chart tooltip.
  const LifeOsChartTooltip({
    required this.label,
    required this.value,
    super.key,
  });

  /// Series/label text.
  final String label;

  /// Tabular value text.
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesOverlayDark
            : LifeOSTokens.surfacesOverlayLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusControlSmall),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space2xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: theme.textTheme.labelSm),
            const SizedBox(width: LifeOSTokens.spaceXs),
            LifeOsTabularText(value, style: theme.textTheme.labelSm),
          ],
        ),
      ),
    );
  }
}

/// Compact stat/metric block used in dashboards and detail pages.
class LifeOsStatBlock extends StatelessWidget {
  /// Creates a stat block.
  const LifeOsStatBlock({
    required this.label,
    required this.value,
    this.caption,
    this.pillarColor,
    super.key,
  });

  /// Localized metric label.
  final String label;

  /// Formatted value (tabular).
  final String value;

  /// Optional caption/delta.
  final String? caption;

  /// Optional accent colour for the value.
  final Color? pillarColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMd?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.space2xs),
        LifeOsTabularText(
          value,
          style: theme.textTheme.displaySm?.copyWith(
            color: pillarColor ?? LifeOsTheme.primaryText(theme.brightness),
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
