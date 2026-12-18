import 'package:lifeos_app/features/macos_menubar/l10n/menubar_strings.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/widgets/menubar_dot.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Current Highlight status plus the 1-click Start/Pause Laser CTA
/// (Doc 01 §6A.23-1). The CTA is the viewport's single Dawn Gold button.
class LaserToggleCard extends StatelessWidget {
  /// Creates the card.
  const LaserToggleCard({
    required this.strings,
    required this.highlightTitle,
    required this.laserActive,
    required this.elapsedMinutes,
    required this.onToggle,
    this.busy = false,
    super.key,
  });

  /// Active localization.
  final MenubarStrings strings;

  /// Today's Highlight title.
  final String highlightTitle;

  /// Whether a Laser session is currently running.
  final bool laserActive;

  /// Minutes elapsed on the running session.
  final int elapsedMinutes;

  /// Toggle handler.
  final VoidCallback onToggle;

  /// Disables the CTA while a toggle request is in flight.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MenubarDot(
                color: laserActive
                    ? LifeOSTokens.pillarHighlight
                    : LifeOSTokens.pillarSpiritual,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.highlightLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: secondary,
                      ),
                      textAlign: TextAlign.start,
                    ),
                    Text(
                      highlightTitle,
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.start,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Row(
            children: [
              // The live counter is isolated so the ticking label never
              // repaints the rest of the popover (Doc 01 §8-2) and announced
              // as a live region when the Laser state changes.
              Expanded(
                child: RepaintBoundary(
                  child: Semantics(
                    liveRegion: true,
                    child: LifeOsTabularText(
                      laserActive
                          ? strings.laserActive(elapsedMinutes)
                          : strings.laserIdle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              SizedBox(
                width: LifeOSTokens.spaceTouchTarget * 3,
                child: LifeOsButton(
                  key: const ValueKey<String>('menubar-laser-toggle'),
                  label: laserActive ? strings.pauseLaser : strings.startLaser,
                  onPressed: busy ? null : onToggle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
