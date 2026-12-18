import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:lifeos_ui/src/settings_components.dart';
import 'package:material_ui/material_ui.dart';

/// One tab of [LifeOsPillTabBar].
class LifeOsTabItem {
  /// Creates a tab item.
  const LifeOsTabItem({required this.label, this.icon});

  /// Localized label.
  final String label;

  /// Optional icon.
  final IconData? icon;
}

/// Horizontal pill tab bar with 48dp touch targets and selected semantics.
class LifeOsPillTabBar extends StatelessWidget {
  /// Creates a pill tab bar.
  const LifeOsPillTabBar({
    required this.tabs,
    required this.index,
    required this.onChanged,
    super.key,
  });

  /// Tab items.
  final List<LifeOsTabItem> tabs;

  /// Selected index.
  final int index;

  /// Selection handler.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final selectedBg = dark
        ? LifeOSTokens.surfacesSelectedDark
        : LifeOSTokens.surfacesSelectedLight;
    final selectedFg = LifeOsTheme.primaryText(theme.brightness);
    final unselectedFg = LifeOsTheme.secondaryText(theme.brightness);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            Semantics(
              button: true,
              selected: i == index,
              child: Material(
                color: i == index ? selectedBg : theme.colorScheme.surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: dark
                        ? LifeOSTokens.surfacesBorderSubtleDark
                        : LifeOSTokens.surfacesBorderSubtleLight,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(i),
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (tabs[i].icon != null) ...[
                            Icon(
                              tabs[i].icon,
                              size: 18,
                              color: i == index ? selectedFg : unselectedFg,
                            ),
                            const SizedBox(width: LifeOSTokens.space2xs),
                          ],
                          Text(
                            tabs[i].label,
                            style: theme.textTheme.labelLg?.copyWith(
                              color: i == index ? selectedFg : unselectedFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (i != tabs.length - 1)
              const SizedBox(width: LifeOSTokens.spaceXs),
          ],
        ],
      ),
    );
  }
}

/// Segmented tab control backed by [LifeOsSegmentedChoice].
class LifeOsSegmentedTabs extends StatelessWidget {
  /// Creates segmented tabs.
  const LifeOsSegmentedTabs({
    required this.tabs,
    required this.index,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  /// Tab items.
  final List<LifeOsTabItem> tabs;

  /// Selected index.
  final int index;

  /// Selection handler.
  final ValueChanged<int> onChanged;

  /// Semantic group label for assistive tech.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: LifeOsSegmentedChoice<int>(
        title: '',
        showTitle: false,
        options: [
          for (var i = 0; i < tabs.length; i++)
            LifeOsChoiceOption<int>(
              value: i,
              label: tabs[i].label,
              icon: tabs[i].icon,
            ),
        ],
        selected: index,
        onSelected: onChanged,
      ),
    );
  }
}
