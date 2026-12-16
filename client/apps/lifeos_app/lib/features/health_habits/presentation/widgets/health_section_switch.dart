/// Sub-tab segmented switch for the Health & Habits Deep View (TASK-304B
/// plan D3): Overview | Regimen & Labs.
///
/// Mirrors the app's only tab-like precedent (`ChoiceRow`'s token-styled
/// `SegmentedButton`, `features/auth/.../choice_row.dart`) — the app has no
/// `TabBar` chrome and the calm sanctuary laws favor a quiet segmented
/// control (Doc 01 §8-12, §8-17). Segments keep the 48dp touch target.
library;

import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The deep view's two sections.
enum HealthDeepViewSection {
  /// The TASK-303B overview cards (existing content).
  overview,

  /// The TASK-304B Regimen & Labs sub-tab.
  regimenLabs,
}

/// Quiet segmented switch between the overview and Regimen & Labs.
class HealthSectionSwitch extends StatelessWidget {
  /// Creates the section switch.
  const HealthSectionSwitch({
    required this.section,
    required this.onChanged,
    super.key,
  });

  /// Currently selected section.
  final HealthDeepViewSection section;

  /// Called when the user picks a section.
  final ValueChanged<HealthDeepViewSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<HealthDeepViewSection>(
        segments: [
          ButtonSegment<HealthDeepViewSection>(
            value: HealthDeepViewSection.overview,
            label: Text(
              strings.sectionOverview,
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          ),
          ButtonSegment<HealthDeepViewSection>(
            value: HealthDeepViewSection.regimenLabs,
            label: Text(
              strings.sectionRegimenLabs,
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
          selectedBackgroundColor: LifeOSTokens.pillarHealth.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          ),
        ),
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}
