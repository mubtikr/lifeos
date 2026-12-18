/// Goal Tree card: indentation by `hierarchy_level`, pillar pill and exact
/// decimal metric labels (TASK-404; Doc 01 §8; T-W5-02 adds editing).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/pillar_color.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the Goal Tree as an indented list.
class GoalTreeView extends StatelessWidget {
  /// Creates the tree from [goals].
  const GoalTreeView({required this.goals, this.onEdit, super.key});

  /// Goals in backend order.
  final List<GoalNode> goals;

  /// Opens the Goal Tree editor when provided.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.goalTreeTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (onEdit != null)
                TextButton(
                  key: const ValueKey<String>('future-self-edit-goals'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      LifeOSTokens.spaceTouchTarget,
                      LifeOSTokens.spaceTouchTarget,
                    ),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: LifeOSTokens.spaceSm,
                    ),
                    foregroundColor: theme.colorScheme.onSurface,
                  ),
                  onPressed: onEdit,
                  child: Text(strings.edit),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (goals.isEmpty) ...[
            Text(
              strings.noGoals,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
            if (onEdit != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const ValueKey<String>('future-self-add-first-goal'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      LifeOSTokens.spaceTouchTarget,
                      LifeOSTokens.spaceTouchTarget,
                    ),
                    foregroundColor: theme.colorScheme.onSurface,
                  ),
                  onPressed: onEdit,
                  child: Text(strings.addFirstGoal),
                ),
              ),
            ],
          ] else
            for (final goal in goals)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: LifeOSTokens.spaceSm * goal.hierarchyLevel.clamp(0, 3),
                  bottom: LifeOSTokens.spaceSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            goal.title,
                            style: theme.textTheme.bodyLarge,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: LifeOSTokens.spaceXs),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: pillarColor(
                              goal.pillarKey,
                            ).withValues(alpha: LifeOSTokens.pillarTintAlpha),
                            borderRadius: BorderRadius.circular(
                              LifeOSTokens.radiusCardMacos,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: LifeOSTokens.spaceXs,
                              vertical: LifeOSTokens.spaceXs / 2,
                            ),
                            child: Text(
                              strings.pillar(goal.pillarKey),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? LifeOSTokens.textPrimaryDark
                                    : LifeOSTokens.textPrimaryLight,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (goal.hasMetric)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: LifeOSTokens.spaceXs / 2,
                        ),
                        child: LifeOsTabularText(
                          goal.metricLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
