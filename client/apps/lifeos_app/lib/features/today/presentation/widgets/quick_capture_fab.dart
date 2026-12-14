/// The global Quick-Capture FAB and its one-tap menu (TASK-103B, D10;
/// Doc 01 §5-13).
///
/// The sheet lists all four capture actions. "Add memory moment" and (since
/// TASK-104) "Start Laser Session" have live handlers; the other two render
/// visibly disabled until their modules ship — no dead navigation and no
/// fake handlers.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/presentation/evening_ritual_sheet.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';
import 'package:lifeos_app/features/today/presentation/widgets/token_surfaces.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the quick-capture menu.
Future<void> showQuickCaptureSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const QuickCaptureSheet(),
  );
}

/// One capture action.
class QuickCaptureAction {
  /// Creates an action.
  const QuickCaptureAction({
    required this.label,
    required this.icon,
    this.onTap,
  });

  /// Localized label.
  final String label;

  /// Leading icon.
  final IconData icon;

  /// Tap handler; null renders the row disabled.
  final VoidCallback? onTap;
}

/// The quick-capture sheet.
class QuickCaptureSheet extends ConsumerWidget {
  /// Creates the sheet.
  const QuickCaptureSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void openMemory() {
      Navigator.of(context).pop();
      showEveningRitual(context, step: EveningStep.memory);
    }

    void startLaser() {
      Navigator.of(context).pop();
      HapticFeedback.mediumImpact();
      unawaited(ref.read(laserLiveActivityProvider.notifier).start());
    }

    final actions = <QuickCaptureAction>[
      QuickCaptureAction(
        label: l10n.quickCaptureMemory,
        icon: Icons.camera_alt_outlined,
        onTap: openMemory,
      ),
      QuickCaptureAction(
        label: l10n.quickCaptureExpense,
        icon: Icons.receipt_long_outlined,
      ),
      QuickCaptureAction(
        label: l10n.quickCaptureLaser,
        icon: Icons.center_focus_strong_outlined,
        onTap: startLaser,
      ),
      QuickCaptureAction(
        label: l10n.quickCaptureVoice,
        icon: Icons.mic_none_outlined,
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor(context),
        borderRadius: const BorderRadiusDirectional.vertical(
          top: Radius.circular(LifeOSTokens.radiusSheet),
        ),
      ),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.quickCaptureTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: LifeOSTokens.spaceSm),
            for (final action in actions) _actionRow(context, l10n, action),
          ],
        ),
      ),
    );
  }

  Widget _actionRow(
    BuildContext context,
    AppLocalizations l10n,
    QuickCaptureAction action,
  ) {
    final theme = Theme.of(context);
    final enabled = action.onTap != null;
    final foreground = enabled
        ? primaryTextColor(context)
        : LifeOsTheme.mutedText(theme.brightness);
    final child = Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceSm,
      ),
      child: Row(
        children: [
          Icon(action.icon, color: foreground),
          const SizedBox(width: LifeOSTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action.label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: foreground,
                  ),
                ),
                if (!enabled)
                  Text(
                    l10n.quickCaptureComingSoon,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: LifeOsTheme.mutedText(theme.brightness),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        onTap: action.onTap,
        child: child,
      ),
    );
  }
}

/// The floating capture button (neutral tokens — never a second gold CTA).
class QuickCaptureFab extends StatelessWidget {
  /// Creates the FAB.
  const QuickCaptureFab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FloatingActionButton(
      tooltip: l10n.quickCaptureTitle,
      backgroundColor: elevatedColor(context),
      foregroundColor: primaryTextColor(context),
      onPressed: () => showQuickCaptureSheet(context),
      child: const Icon(Icons.add),
    );
  }
}
