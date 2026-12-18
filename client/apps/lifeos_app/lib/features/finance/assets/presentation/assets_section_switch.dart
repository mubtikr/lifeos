/// Sub-tab segmented switch for the Finance Deep View (TASK-503B):
/// Overview | Assets & Net Worth.
///
/// Mirrors the Health Deep View's quiet token-styled `SegmentedButton` with
/// the 48dp touch target and no selected icon.
library;

import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Finance deep view's two sections.
enum FinanceDeepViewSection {
  /// The TASK-204B finance overview dashboard.
  overview,

  /// The TASK-503B Assets & Net Worth sub-tab.
  assets,
}

/// Quiet segmented switch between Overview and Assets & Net Worth.
class FinanceSectionSwitch extends StatelessWidget {
  /// Creates the section switch.
  const FinanceSectionSwitch({
    required this.section,
    required this.onChanged,
    super.key,
  });

  /// Currently selected section.
  final FinanceDeepViewSection section;

  /// Called when the user picks a section.
  final ValueChanged<FinanceDeepViewSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AssetsStrings.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<FinanceDeepViewSection>(
        segments: [
          ButtonSegment<FinanceDeepViewSection>(
            value: FinanceDeepViewSection.overview,
            label: Text(
              strings.sectionOverview,
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          ),
          ButtonSegment<FinanceDeepViewSection>(
            value: FinanceDeepViewSection.assets,
            label: Text(
              strings.sectionAssets,
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          ),
        ],
        selected: {section},
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(0, LifeOSTokens.spaceTouchTarget),
          textStyle: theme.textTheme.labelMedium,
          foregroundColor: LifeOsTheme.secondaryText(theme.brightness),
          selectedForegroundColor: theme.brightness == Brightness.dark
              ? LifeOSTokens.textPrimaryDark
              : LifeOSTokens.textPrimaryLight,
          selectedBackgroundColor: LifeOSTokens.pillarFinance.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          ),
        ),
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}
