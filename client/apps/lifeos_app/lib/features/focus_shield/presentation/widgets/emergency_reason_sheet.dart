import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Localized label for a reason category.
String bypassReasonLabel(FocusShieldStrings strings, BypassReason reason) =>
    switch (reason) {
      BypassReason.family => strings.reasonFamily,
      BypassReason.urgentWork => strings.reasonUrgentWork,
      BypassReason.financial => strings.reasonFinancial,
      BypassReason.boredomBypass => strings.reasonBoredomBypass,
    };

/// Channel C: the Emergency 5-Minute Exception reason selector (Doc 02 §2.3).
///
/// Immediate unlock with a mandatory categorization:
/// [Family] [Urgent Work] [Financial] [Boredom or impulse].
class EmergencyReasonSheet extends StatelessWidget {
  /// Creates the emergency reason sheet.
  const EmergencyReasonSheet({
    required this.strings,
    required this.selectedReason,
    required this.showError,
    required this.submitting,
    required this.onSelect,
    required this.onConfirm,
    required this.onReturn,
    super.key,
  });

  /// Localized copy.
  final FocusShieldStrings strings;

  /// Currently selected reason, if any.
  final BypassReason? selectedReason;

  /// Whether the inline validation message is visible.
  final bool showError;

  /// True while the native unlock is in flight.
  final bool submitting;

  /// Called when a reason pill is tapped.
  final ValueChanged<BypassReason> onSelect;

  /// Called when the unlock is confirmed.
  final VoidCallback onConfirm;

  /// Returns to the Highlight screen.
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    final errorColor = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.reasonTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(strings.reasonSubtitle, style: secondary),
        const SizedBox(height: LifeOSTokens.spaceSm),
        for (final reason in BypassReason.values) ...[
          _ReasonPill(
            label: bypassReasonLabel(strings, reason),
            selected: selectedReason == reason,
            onTap: submitting ? null : () => onSelect(reason),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (showError) ...[
          Text(
            strings.reasonError,
            style: theme.textTheme.bodySmall?.copyWith(color: errorColor),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsButton(
          label: submitting ? strings.grantingLabel : strings.unlockForFive,
          onPressed: submitting ? null : onConfirm,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.returnToFocus,
          onPressed: submitting ? null : onReturn,
        ),
      ],
    );
  }
}

class _ReasonPill extends StatelessWidget {
  const _ReasonPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final radius = BorderRadius.circular(LifeOSTokens.radiusCardIos);
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceSm,
              vertical: LifeOSTokens.spaceXs,
            ),
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: selected
                  ? LifeOSTokens.pillarHighlight.withValues(
                      alpha: LifeOSTokens.pillarTintAlpha,
                    )
                  : surface,
              borderRadius: radius,
              border: Border.all(
                color: selected ? LifeOSTokens.pillarHighlight : border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: LifeOSTokens.spaceMd,
                  color: selected
                      ? LifeOSTokens.pillarHighlight
                      : LifeOsTheme.mutedText(theme.brightness),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
