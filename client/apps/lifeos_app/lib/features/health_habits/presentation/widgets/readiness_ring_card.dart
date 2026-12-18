/// Daily Energy Readiness Ring card (Doc 01 §5-34, Doc 03 §3.2, plan D3/D20;
/// T-W3-01 truthful dates, real component scores and optional sleep hours).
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
class ReadinessRingCard extends StatefulWidget {
  /// Creates the readiness ring card.
  const ReadinessRingCard({
    required this.face,
    required this.readiness,
    required this.onSubjectiveCommitted,
    required this.onRetry,
    this.dateLabel,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// Readiness state (null before the first rating).
  final ReadinessState? readiness;

  /// Persists a manual subjective rating (1–5) and optional sleep hours.
  /// Returns true when the save succeeded.
  final Future<bool> Function(int subjective, double? sleepHours)
  onSubjectiveCommitted;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  /// Localized date the reading belongs to (today).
  final String? dateLabel;

  @override
  State<ReadinessRingCard> createState() => _ReadinessRingCardState();
}

class _ReadinessRingCardState extends State<ReadinessRingCard> {
  late int _subjective = _initialSubjective();
  late final TextEditingController _sleepField = TextEditingController(
    text: _initialSleepText(),
  );
  bool _sleepError = false;
  bool _saving = false;

  int _initialSubjective() {
    final state = widget.readiness;
    return state is ManualReadiness ? state.clampedSubjective : 3;
  }

  String _initialSleepText() {
    final state = widget.readiness;
    if (state is ManualReadiness && state.manualSleepHours != null) {
      return _formatHours(state.manualSleepHours!);
    }
    return '';
  }

  static String _formatHours(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toStringAsFixed(1);
  }

  @override
  void didUpdateWidget(covariant ReadinessRingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.readiness != widget.readiness &&
        widget.readiness is ManualReadiness) {
      final manual = widget.readiness! as ManualReadiness;
      _subjective = manual.clampedSubjective;
      _sleepField.text = manual.manualSleepHours == null
          ? ''
          : _formatHours(manual.manualSleepHours!);
    }
  }

  @override
  void dispose() {
    _sleepField.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final raw = _sleepField.text.trim().replaceAll(',', '.');
    double? hours;
    if (raw.isNotEmpty) {
      hours = double.tryParse(raw);
      if (hours == null || hours < 0 || hours > 24) {
        setState(() => _sleepError = true);
        return;
      }
    }
    setState(() {
      _sleepError = false;
      _saving = true;
    });
    await widget.onSubjectiveCommitted(_subjective, hours);
    if (!mounted) return;
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs / 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                strings.readinessTitle,
                style: theme.textTheme.titleMedium,
              ),
              if (widget.dateLabel != null)
                LifeOsTabularText(
                  widget.dateLabel!,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (widget.face) {
            HealthCardFace.loading => const _ReadinessLoading(),
            HealthCardFace.error => ErrorStateView(
              title: strings.readinessErrorTitle,
              message: strings.screenErrorMessage,
              retryLabel: strings.retry,
              onRetry: widget.onRetry,
            ),
            HealthCardFace.empty => _manualEditor(context, empty: true),
            HealthCardFace.populated ||
            HealthCardFace.offline => _content(context),
          },
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final state = widget.readiness;
    if (state == null) return _manualEditor(context, empty: true);

    return switch (state) {
      ManualReadiness() => _manualEditor(context, empty: false),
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
              crossAxisAlignment: CrossAxisAlignment.start,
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
                          child:
                              component.score == null &&
                                  component.contribution == null
                              ? Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        strings.componentLabel(component.kind),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: muted),
                                      ),
                                    ),
                                    const SizedBox(
                                      width: LifeOSTokens.spaceXs,
                                    ),
                                    HealthNumerals(
                                      '${component.weightPct}%',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: muted),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      component.score == null
                                          ? strings.componentLabel(
                                              component.kind,
                                            )
                                          : strings.componentScoreLine(
                                              component.kind,
                                              component.score!,
                                            ),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    if (component.contribution != null) ...[
                                      const SizedBox(
                                        height: LifeOSTokens.spaceXs / 4,
                                      ),
                                      HealthNumerals(
                                        strings.componentContribution(
                                          component.contribution!,
                                        ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: muted),
                                      ),
                                    ],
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

  Widget _manualEditor(BuildContext context, {required bool empty}) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.secondaryText(theme.brightness);
    final manual = widget.readiness is ManualReadiness
        ? widget.readiness! as ManualReadiness
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (empty) ...[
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
        ] else ...[
          Center(
            child: ReadinessRing(
              value: manual?.ringValue,
              centerLabel: '${_subjective * 20}%',
              semanticLabel: strings.readinessSemantics(_subjective * 20),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.readinessManualCaption(_subjective),
            style: theme.textTheme.titleSmall,
          ),
          if (manual?.manualSleepHours != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTabularText(
              strings.manualSleepCaption(manual!.manualSleepHours!),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        SubjectiveEnergySlider(
          value: _subjective,
          onChanged: (value) {
            if (value == _subjective) return;
            setState(() => _subjective = value);
          },
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          controller: _sleepField,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            if (_sleepError) setState(() => _sleepError = false);
          },
          decoration: InputDecoration(
            labelText: strings.sleepHoursFieldLabel,
            hintText: strings.sleepHoursHint,
            errorText: _sleepError ? strings.sleepHoursError : null,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: strings.saveEnergyCta,
          onPressed: _saving ? null : _save,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.readinessManualHint,
          style: theme.textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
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
