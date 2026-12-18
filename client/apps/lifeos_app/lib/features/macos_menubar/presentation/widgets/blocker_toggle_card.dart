import 'package:lifeos_app/features/macos_menubar/l10n/menubar_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Active Distraction Blocker control (Doc 01 §6A.23-4).
///
/// System-level macOS shielding (Network Extension + hosts daemon + browser
/// extensions) ships in a later Phase 1 task; until then the control
/// reflects the Laser state and stays disabled with an honest reason
/// (Doc 07 §5.6).
class BlockerToggleCard extends StatelessWidget {
  /// Creates the card.
  const BlockerToggleCard({
    required this.strings,
    required this.laserActive,
    super.key,
  });

  /// Active localization.
  final MenubarStrings strings;

  /// Whether Laser mode is currently active.
  final bool laserActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return LifeOsSurface(
      key: const ValueKey<String>('menubar-blocker-card'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
      child: Semantics(
        container: true,
        enabled: false,
        label: '${strings.blockerTitle}. ${strings.blockerReason}',
        child: ExcludeSemantics(
          child: Row(
            children: [
              Icon(
                laserActive ? Icons.shield_outlined : Icons.shield,
                color: muted,
                size: LifeOSTokens.spaceSm,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  '${strings.blockerTitle} · ${strings.blockerReason}',
                  style: theme.textTheme.labelMedium?.copyWith(color: muted),
                  textAlign: TextAlign.start,
                  maxLines: 2,
                ),
              ),
              // Visibly disabled: macOS shielding ships in a later task
              // (Doc 07 §5.6).
              const Switch(value: false, onChanged: null),
            ],
          ),
        ),
      ),
    );
  }
}
