/// The Knowledge Library's 3 clean sub-tabs (Doc 07 §6.3-43, TASK-402B
/// plan D1): Owned · Active Subscriptions · Value Search.
///
/// A Wrap of token chips keeps every tab reachable and overflow-free at 1.3x
/// Dynamic Type and in RTL (Doc 01 §8-11/15).
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Selectable 3-tab switch for the Knowledge Library.
class KnowledgeTabSwitch extends StatelessWidget {
  /// Creates the tab switch.
  const KnowledgeTabSwitch({
    required this.selected,
    required this.onSelect,
    required this.strings,
    super.key,
  });

  /// Currently selected sub-tab.
  final KnowledgeTab selected;

  /// Tab selection handler.
  final ValueChanged<KnowledgeTab> onSelect;

  /// Localized copy.
  final KnowledgeStrings strings;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: LifeOSTokens.spaceXs,
      runSpacing: LifeOSTokens.spaceXs,
      children: [
        for (final tab in KnowledgeTab.values)
          KnowledgeChoiceChip(
            key: ValueKey<String>('knowledge-tab-${tab.name}'),
            label: strings.tabLabel(tab),
            selected: selected == tab,
            onTap: () => onSelect(tab),
          ),
      ],
    );
  }
}
