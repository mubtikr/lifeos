import 'package:lifeos_app/features/macos_menubar/l10n/menubar_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One quick-capture row (Expense, Task, Idea, Book Quote).
class QuickCaptureRow {
  /// Creates a row.
  const QuickCaptureRow({
    required this.id,
    required this.label,
    required this.icon,
  });

  /// Stable identifier used for keys and semantics.
  final String id;

  /// Localized label.
  final String label;

  /// Leading icon.
  final IconData icon;
}

/// 1-click Quick Capture opened by the global Cmd+Shift+Space hotkey
/// (Doc 01 §6A.23-3).
///
/// The four capture destinations ship in later Phase 1 tasks; matching the
/// repo's `QuickCaptureFab` precedent they render disabled with an honest
/// reason — no dead navigation and no fake handlers (Doc 07 §5.6). Each row
/// still exposes an enabled=false button semantics node with the reason as
/// its hint so VoiceOver never announces a dead control.
class QuickCaptureSection extends StatelessWidget {
  /// Creates the section.
  const QuickCaptureSection({required this.strings, super.key});

  /// Active localization.
  final MenubarStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final rows = <QuickCaptureRow>[
      QuickCaptureRow(
        id: 'expense',
        label: strings.captureExpense,
        icon: Icons.receipt_long_outlined,
      ),
      QuickCaptureRow(
        id: 'task',
        label: strings.captureTask,
        icon: Icons.task_alt,
      ),
      QuickCaptureRow(
        id: 'idea',
        label: strings.captureIdea,
        icon: Icons.lightbulb_outline,
      ),
      QuickCaptureRow(
        id: 'book-quote',
        label: strings.captureBookQuote,
        icon: Icons.menu_book_outlined,
      ),
    ];
    return LifeOsSurface(
      key: const ValueKey<String>('menubar-quick-capture'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.quickCaptureTitle,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  textAlign: TextAlign.start,
                ),
              ),
              Text(
                strings.hotkeyHint,
                semanticsLabel: strings.hotkeyHintSemantics,
                style: theme.textTheme.labelMedium?.copyWith(color: muted),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Row(
            children: [
              for (final row in rows) ...[
                Expanded(
                  child: Semantics(
                    key: ValueKey<String>(
                      'menubar-quick-capture-${row.id}',
                    ),
                    button: true,
                    enabled: false,
                    label: row.label,
                    hint: strings.comingSoon,
                    child: ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: LifeOSTokens.spaceXs / 2,
                          vertical: LifeOSTokens.spaceXs / 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.brightness == Brightness.dark
                                ? LifeOSTokens.surfacesBorderSubtleDark
                                : LifeOSTokens.surfacesBorderSubtleLight,
                          ),
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.radiusCardMacos,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              row.icon,
                              size: LifeOSTokens.spaceSm,
                              color: muted,
                            ),
                            const SizedBox(height: LifeOSTokens.spaceXs / 2),
                            Text(
                              row.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: muted,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (row != rows.last)
                  const SizedBox(width: LifeOSTokens.spaceXs / 2),
              ],
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Text(
            strings.comingSoon,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }
}
