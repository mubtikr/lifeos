/// Spacing conflict alerts card with 1-tap Auto-Space Safely (TASK-304B plan
/// §4.6, D5, D9; Doc 07 §6.7-61, Doc 07 §4.5 #34).
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Absorption conflict alerts + the safe-stack proposal action.
class ConflictAlertCard extends StatelessWidget {
  /// Creates the conflict card.
  const ConflictAlertCard({
    required this.face,
    required this.stack,
    required this.actionInFlight,
    required this.onAutoSpace,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// The day stack (conflicts, proposals, ripple shifts).
  final DayStackView stack;

  /// True while an Auto-Space PATCH sequence is in flight.
  final bool actionInFlight;

  /// One-tap Auto-Space Safely handler.
  final VoidCallback onAutoSpace;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.conflictCardTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
                SizedBox(height: LifeOSTokens.spaceXs),
                LoadingShimmer(height: LifeOSTokens.spaceXl),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.conflictErrorTitle,
              message: strings.regimenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => _quiet(context, strings),
            HealthCardFace.populated || HealthCardFace.offline =>
              stack.conflicts.isEmpty
                  ? _quiet(context, strings)
                  : _conflicts(context, strings),
          },
        ],
      ),
    );
  }

  Widget _quiet(BuildContext context, HealthStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.noConflictsTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.noConflictsMessage,
          style: theme.textTheme.bodySmall?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ],
    );
  }

  Widget _conflicts(BuildContext context, HealthStrings strings) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final conflict in stack.conflicts) ...[
          _ConflictBlock(
            conflict: conflict,
            critical: stack.isCriticalConflict(conflict),
            strings: strings,
            theme: theme,
            muted: muted,
            secondary: secondary,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (stack.proposals.isNotEmpty) ...[
          Text(
            strings.proposalsHeading,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final proposal in stack.proposals)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: LifeOsTabularText(
                strings.proposalLine(
                  proposal.name,
                  strings.timingAnchorOptionLabel(proposal.proposedAnchor),
                  proposal.proposedTime == null
                      ? null
                      : formatClock(proposal.proposedTime!),
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.autoSpaceCta,
            onPressed: actionInFlight ? null : onAutoSpace,
          ),
        ],
        if (stack.rippleShifts.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final shift in stack.rippleShifts)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs / 2,
              ),
              child: LifeOsTabularText(
                strings.rippleShiftLine(
                  shift.name,
                  shift.newScheduledFor == null
                      ? '—'
                      : formatClock(shift.newScheduledFor!),
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
        ],
      ],
    );
  }
}

class _ConflictBlock extends StatelessWidget {
  const _ConflictBlock({
    required this.conflict,
    required this.critical,
    required this.strings,
    required this.theme,
    required this.muted,
    required this.secondary,
  });

  final ConflictView conflict;
  final bool critical;
  final HealthStrings strings;
  final ThemeData theme;
  final Color muted;
  final Color secondary;

  @override
  Widget build(BuildContext context) {
    final color = critical
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.statusWarning;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  strings.conflictHeadline(
                    conflict.fastedRegimenName,
                    conflict.conflictingRegimenName,
                  ),
                  style: theme.textTheme.titleSmall,
                ),
                _SeverityPill(
                  label: strings.conflictSeverity(critical),
                  color: color,
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.requiredGapLabel(conflict.requiredGapMinutes),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            if (conflict.safeFrom != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.safeFromLabel(formatClock(conflict.safeFrom!)),
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
            if (conflict.conflictingIngredients.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Text(
                conflict.conflictingIngredients.join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SeverityPill extends StatelessWidget {
  const _SeverityPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.brightness == Brightness.dark
                ? color
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}
