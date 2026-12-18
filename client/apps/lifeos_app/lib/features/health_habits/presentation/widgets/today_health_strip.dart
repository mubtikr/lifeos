/// Today's health strip: one compact glanceable summary of today's energy
/// rating, dose progress, habit progress and any active safety alert
/// (T-W3-01).
library;

import 'package:lifeos_app/features/health_habits/domain/health_today.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Compact "Today's health" summary card shown above the readiness card.
class TodayHealthStrip extends StatelessWidget {
  /// Creates the today strip.
  const TodayHealthStrip({
    required this.readiness,
    required this.aggregate,
    required this.habitsDone,
    required this.habitsTotal,
    required this.hasSafetyAlert,
    required this.onRateEnergy,
    required this.onReviewSafety,
    super.key,
  });

  /// Current readiness state, or null before the first rating.
  final ReadinessState? readiness;

  /// Aggregate today snapshot, when the backend provides it.
  final HealthTodayAggregate? aggregate;

  /// Habits completed today (from local habit data when available).
  final int habitsDone;

  /// Active habits scheduled today.
  final int habitsTotal;

  /// Whether an active safety alert should surface.
  final bool hasSafetyAlert;

  /// Opens the readiness check-in (scrolls/focuses the readiness card).
  final VoidCallback onRateEnergy;

  /// Reviews the safety rules section.
  final VoidCallback onReviewSafety;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final regimen = aggregate?.regimen;
    final readinessLine = switch (readiness) {
      ManualReadiness(:final clampedSubjective) =>
        strings.readinessManualCaption(clampedSubjective),
      ComputedReadiness(:final clampedScore) => strings.readinessScore(
        clampedScore,
      ),
      CalibratingReadiness(:final clampedDay) => strings.calibratingBadge(
        clampedDay,
      ),
      null => null,
    };
    final taken = regimen?.dosesTaken ?? 0;
    final total = regimen?.dosesTotal ?? 0;
    final habitsDoneTotal = aggregate != null && habitsTotal == 0
        ? aggregate!.habitsDone
        : habitsDone;
    final habitsTotalCount = aggregate != null && habitsTotal == 0
        ? aggregate!.habitsTotal
        : habitsTotal;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.todayStripTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (readinessLine != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Text(
                readinessLine,
                style: theme.textTheme.bodyMedium,
              ),
            )
          else
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Semantics(
                button: true,
                child: LifeOsTextButton(
                  label: strings.rateEnergyCta,
                  onPressed: onRateEnergy,
                ),
              ),
            ),
          if (total > 0) ...[
            LifeOsTabularText(
              strings.stripDosesProgress(taken, total),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs / 2),
            LifeOsTabularText(
              (regimen?.allDone ?? false)
                  ? strings.stripAllDosesDone
                  : (regimen?.nextDoseName != null &&
                        regimen?.nextDoseAt != null)
                  ? strings.stripNextDose(
                      regimen!.nextDoseName!,
                      strings.clock(regimen.nextDoseAt!),
                    )
                  : strings.regimenTodayProgress(taken, total),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
          ],
          if (habitsTotalCount > 0 || habitsDoneTotal > 0)
            LifeOsTabularText(
              strings.stripHabitsProgress(habitsDoneTotal, habitsTotalCount),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            )
          else
            Text(
              strings.stripHabitsNone,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          if (hasSafetyAlert) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: LifeOSTokens.statusUrgent.withValues(
                  alpha: LifeOSTokens.pillarTintAlpha,
                ),
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
                border: Border.all(color: LifeOSTokens.statusUrgent),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceSm,
                  vertical: LifeOSTokens.spaceXs,
                ),
                child: Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: LifeOSTokens.spaceXs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      strings.safetyAlertTitle,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.brightness == Brightness.dark
                            ? LifeOSTokens.statusUrgent
                            : LifeOSTokens.textPrimaryLight,
                      ),
                    ),
                    LifeOsTextButton(
                      label: strings.safetyAlertCta,
                      onPressed: onReviewSafety,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
