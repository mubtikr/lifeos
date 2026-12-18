/// North Star card: Vision statements plus the Anti-Vision excerpt
/// (TASK-404; Doc 01 §8, Doc 07 §6.4).
library;

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the Vision and Anti-Vision halves of the Future Self tab.
class NorthStarCard extends StatelessWidget {
  /// Creates the card from [snapshot].
  const NorthStarCard({required this.snapshot, super.key});

  /// Snapshot carrying vision statements and the anti-vision narrative.
  final FutureSelfSnapshot snapshot;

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
              Container(
                width: LifeOSTokens.spaceXs,
                height: LifeOSTokens.spaceXs,
                decoration: const BoxDecoration(
                  color: LifeOSTokens.pillarHighlight,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  strings.northStarTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.visionLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (snapshot.visionStatements.isEmpty)
            Text(
              strings.noVision,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            )
          else
            for (final statement in snapshot.visionStatements)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(
                        color: LifeOSTokens.pillarHighlight,
                        width: LifeOSTokens.spaceXs / 2,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: LifeOSTokens.spaceXs,
                    ),
                    child: Text(
                      statement,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ),
              ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.antiVisionLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            snapshot.antiVision.trim().isEmpty
                ? strings.noAntiVision
                : snapshot.antiVision.trim(),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: secondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
