/// Bound MCP goal progress projected into the Future Self surface (TASK-504B).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/live_goal_progress_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders live progress cards for every bound goal, or nothing when empty.
class McpBoundGoalProgress extends ConsumerWidget {
  /// Creates the bound goal progress section.
  const McpBoundGoalProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(mcpBoundProgressProvider);
    final progress = progressAsync.value;
    if (progress == null || progress.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final strings = McpHubStrings.of(context);
    return Padding(
      key: const ValueKey<String>('mcp-bound-goals'),
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.boundGoalsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (var index = 0; index < progress.length; index += 1) ...[
            if (index > 0) const SizedBox(height: LifeOSTokens.spaceSm),
            McpGoalProgressCard(progress: progress[index]),
          ],
        ],
      ),
    );
  }
}
