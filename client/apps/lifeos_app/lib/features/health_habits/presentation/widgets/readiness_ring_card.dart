/// Daily Energy Readiness Ring card (Doc 01 §5-34, Doc 03 §3.2, plan D3/D20).
library;

import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/calibrating_badge.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_numerals.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/readiness_ring.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/subjective_energy_slider.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The readiness card: ring plus manual slider, calibrating badge or computed
/// breakdown depending on [readiness] and [face].
class ReadinessRingCard extends StatelessWidget {
  /// Creates the readiness ring card.
  const ReadinessRingCard({
    required this.face,
    required this.readiness,
    required this.onSubjectiveCommitted,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Readiness state (null before the first rating).
  final ReadinessState? readiness;

  /// Persists a manual subjective rating (1–5).
  final Future<void> Function(int subjective) onSubjectiveCommitted;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.readinessTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const _ReadinessLoading(),
            HealthCardFace.error => ErrorStateView(
              title: strings.readinessErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => _readinessEmpty(context),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
        ],
      ),
    );
  }

  Widget _readinessEmpty(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    // Empty face: guidance plus the interactive 1–5 manual slider, seeded at
    // the neutral midpoint. Nothing is persisted until the user releases the
    // slider thumb (the card never fabricates a rating on the user's behalf).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.readinessEmptyTitle,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.readinessEmptyMessage,
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        SubjectiveEnergySlider(
          value: 3,
          onChanged: onSubjectiveCommitted,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.readinessManualHint,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final state = readiness;
    if (state == null) return _readinessEmpty(context);

    return switch (state) {
      ManualReadiness(:final clampedSubjective, :final manualSleepHours) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ReadinessRing(
                value: state.ringValue,
                centerLabel: '${clampedSubjective * 20}%',
                semanticLabel: strings.readinessSemantics(
                  clampedSubjective * 20,
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(
              strings.readinessManualCaption(clampedSubjective),
              style: theme.textTheme.titleSmall,
            ),
            if (manualSleepHours != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTabularText(
                strings.manualSleepCaption(manualSleepHours),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
            SubjectiveEnergySlider(
              value: clampedSubjective,
              onChanged: onSubjectiveCommitted,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.readinessManualHint,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ),
      CalibratingReadiness(:final clampedDay) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: ReadinessRing(
              value: null,
              centerLabel: '—',
              semanticLabel: strings.calibratingBadge(clampedDay),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CalibratingBadge(day: clampedDay),
              LifeOsTabularText(
                strings.calibratingCaption,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ],
      ),
      ComputedReadiness(
        :final clampedScore,
        :final isCalibrating,
        :final calibratingDay,
        :final components,
        :final anomalies,
      ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ReadinessRing(
                  value: state.ringValue,
                  centerLabel: '$clampedScore',
                  semanticLabel: strings.readinessSemantics(clampedScore),
                ),
                const SizedBox(width: LifeOSTokens.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LifeOsTabularText(
                        strings.readinessScore(clampedScore),
                        style: theme.textTheme.titleSmall,
                      ),
                      if (isCalibrating && calibratingDay != null) ...[
                        const SizedBox(height: LifeOSTokens.spaceXs),
                        CalibratingBadge(day: calibratingDay),
                      ],
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      for (final component in components)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            bottom: LifeOSTokens.spaceXs / 2,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  strings.componentLabel(component.kind),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: LifeOSTokens.spaceXs),
                              HealthNumerals(
                                '${component.weightPct}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (anomalies.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final anomaly in anomalies)
                    _AnomalyPill(label: strings.anomalyLabel(anomaly)),
                ],
              ),
            ],
          ],
        ),
    };
  }
}

class _ReadinessLoading extends StatelessWidget {
  const _ReadinessLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LoadingShimmer(),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: LifeOSTokens.spaceSm),
      ],
    );
  }
}

class _AnomalyPill extends StatelessWidget {
  const _AnomalyPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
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
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.brightness == Brightness.dark
                ? LifeOSTokens.statusUrgent
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}
