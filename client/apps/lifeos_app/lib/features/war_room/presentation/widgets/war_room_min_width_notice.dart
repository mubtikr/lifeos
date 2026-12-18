/// Calm sub-1024px guidance for the Strategy War Room (TASK-405 D2).
///
/// The OS-level minimum window size lives in the macOS runner (outside the
/// task's Allowed PR Scope), so the screen enforces the 1024px contract in
/// layout and shows this informational notice below it.
library;

import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Informational notice shown when the window is narrower than 1024px.
class WarRoomMinWidthNotice extends StatelessWidget {
  /// Creates the notice.
  const WarRoomMinWidthNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = WarRoomStrings.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: WarRoomLayout.noticeMaxWidth,
          ),
          child: LifeOsSurface(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.open_in_full,
                  color: LifeOSTokens.pillarHighlight,
                  size: LifeOSTokens.spaceMd,
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  strings.minWidthTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
