/// One-tap dose pill shared by Today Home Card 4's regimen section and the
/// Regimen & Labs stack card (TASK-304B plan D20, Doc 07 §6.7-59).
///
/// Token-only: Vitality Emerald tint for a pending fasted dose, elevated
/// surface for any other pending dose, muted text for taken/skipped/missed
/// with the exact timestamp shown in tabular numerals (never color alone).
/// Minimum 48dp height (`spaceTouchTarget`) and a `Semantics` label.
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A compact dose pill for one regimen slot.
class DosePill extends StatelessWidget {
  /// Creates a dose pill.
  const DosePill({
    required this.slot,
    this.onTap,
    this.accentFasted = false,
    super.key,
  });

  /// The slot this pill represents.
  final RegimenSlotView slot;

  /// Tap handler; null renders an inert (taken/skipped) pill.
  final VoidCallback? onTap;

  /// Whether to tint with Vitality Emerald (fasted morning dose).
  final bool accentFasted;

  /// The visible label (name plus status/time when not pending).
  String _label(HealthStrings strings) {
    if (slot.canTake) return slot.name;
    if (slot.status.isTaken) {
      final takenAt = slot.takenAt;
      final time = takenAt == null ? null : formatClock(takenAt);
      if (slot.status == DoseStatus.late) {
        final late = strings.doseStatusLabel(DoseStatus.late);
        return time == null
            ? '${slot.name} · $late'
            : '${slot.name} · $late · $time';
      }
      final taken = strings.doseStatusLabel(DoseStatus.taken);
      return time == null
          ? '${slot.name} · $taken'
          : '${slot.name} · $taken · $time';
    }
    return '${slot.name} · ${strings.doseStatusLabel(slot.status)}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final status = slot.status;
    final active = status == DoseStatus.pending;
    final surface = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final fill = accentFasted
        ? Color.alphaBlend(
            LifeOSTokens.pillarHealth.withValues(
              alpha: LifeOSTokens.pillarTintAlpha,
            ),
            surface,
          )
        : surface;
    final textColor = active
        ? (dark ? LifeOSTokens.textPrimaryDark : LifeOSTokens.textPrimaryLight)
        : LifeOsTheme.mutedText(theme.brightness);
    final borderColor = accentFasted && active
        ? LifeOSTokens.pillarHealth
        : (dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight);
    final semanticsLabel = strings.doseSemantics(
      slot.name,
      strings.doseStatusLabel(status),
    );

    final content = Container(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceSm,
      ),
      alignment: AlignmentDirectional.center,
      child: LifeOsTabularText(
        _label(strings),
        style: theme.textTheme.labelMedium?.copyWith(color: textColor),
      ),
    );

    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: semanticsLabel,
      child: onTap == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              onTap: onTap,
              child: content,
            ),
    );
  }
}
