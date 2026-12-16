/// Provenance pill for one memory fact (Doc 07 §6.5-53): the five Doc pill
/// labels (Chat, Room Mic, Meeting, Chess MCP, Finance) plus the remaining
/// modalities, mapped onto existing pillar/surface tokens only (Doc 01 §8-1,
/// plan D17). Feature-local — `lifeos_ui` has no pill primitive.
library;

import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A muted rounded pill: modality icon + label, tokens only.
class ProvenancePill extends StatelessWidget {
  /// Creates the provenance pill.
  const ProvenancePill({
    required this.modality,
    required this.label,
    super.key,
  });

  /// Source modality.
  final SourceModality modality;

  /// Localized label.
  final String label;

  /// Icon for each modality.
  static IconData iconFor(SourceModality modality) => switch (modality) {
    SourceModality.chat => Icons.chat_bubble_outline,
    SourceModality.roomMic => Icons.mic_none,
    SourceModality.callAudio => Icons.call_outlined,
    SourceModality.smartGlasses => Icons.visibility_outlined,
    SourceModality.mcpTool => Icons.extension_outlined,
    SourceModality.telemetry => Icons.monitor_heart_outlined,
    SourceModality.finance => Icons.payments_outlined,
  };

  /// Accent token for the modalities that carry a pillar tint; `null` keeps
  /// the neutral surface treatment (Chat, Room Mic, Meeting, smart glasses,
  /// telemetry).
  static Color? accentFor(SourceModality modality) => switch (modality) {
    SourceModality.mcpTool => LifeOSTokens.pillarKnowledge,
    SourceModality.finance => LifeOSTokens.pillarFinance,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = accentFor(modality);
    final background = accent == null
        ? (dark
              ? LifeOSTokens.surfacesElevatedDark
              : LifeOSTokens.surfacesElevatedLight)
        : accent.withValues(alpha: LifeOSTokens.pillarTintAlpha);
    // WCAG AA on both themes (Doc 01 §8-9): the pillar accent text only
    // clears contrast on Obsidian; Warm Paper uses the primary ink token on
    // the tinted pill so the label never drops below 4.5:1.
    final foreground = accent == null
        ? LifeOsTheme.secondaryText(theme.brightness)
        : (dark ? accent : LifeOSTokens.textPrimaryLight);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                iconFor(modality),
                size: LifeOSTokens.spaceSm,
                color: foreground,
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
