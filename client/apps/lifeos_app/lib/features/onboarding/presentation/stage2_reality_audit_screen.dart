import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/deficit_banner.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_field.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/pillar_copy.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Stage 2 — Reality Audit (Doc 01 §5-15.3): fixed job hours, health
/// baseline, chronotype preset, non-negotiables and the weekly pillar floors.
///
/// Submitting runs the server's Over-Constraint rule; a 422 renders the exact
/// deficit calmly in a [DeficitBanner] (AC1) and leaves the draft intact so a
/// floor can be lowered.
class Stage2RealityAuditScreen extends ConsumerStatefulWidget {
  /// Creates Stage 2.
  const Stage2RealityAuditScreen({required this.draft, super.key});

  /// The current draft answers.
  final OnboardingDraft draft;

  @override
  ConsumerState<Stage2RealityAuditScreen> createState() =>
      _Stage2RealityAuditScreenState();
}

class _Stage2RealityAuditScreenState
    extends ConsumerState<Stage2RealityAuditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _sleep;
  late final TextEditingController _job;
  late final TextEditingController _commute;
  late final TextEditingController _baseline;
  late final TextEditingController _nonNegotiableHours;
  late final TextEditingController _health;
  late final TextEditingController _schedule;
  late final TextEditingController _anchors;
  late final Map<String, TextEditingController> _floors;
  late String _chronotype;
  bool _submitting = false;
  OnboardingFailure? _failure;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _sleep = TextEditingController(text: draft.sleepHours);
    _job = TextEditingController(text: draft.jobHours);
    _commute = TextEditingController(text: draft.commuteHours);
    _baseline = TextEditingController(text: draft.baselineHours);
    _nonNegotiableHours = TextEditingController(
      text: draft.nonNegotiablesHours,
    );
    _health = TextEditingController(text: draft.healthBaseline);
    _schedule = TextEditingController(text: draft.fixedJobSchedule);
    _anchors = TextEditingController(text: draft.nonNegotiables.join('\n'));
    _floors = {
      for (final pillar in onboardingPillars)
        pillar: TextEditingController(text: draft.floors[pillar] ?? ''),
    };
    _chronotype = draft.chronotypePreset;
  }

  @override
  void dispose() {
    _sleep.dispose();
    _job.dispose();
    _commute.dispose();
    _baseline.dispose();
    _nonNegotiableHours.dispose();
    _health.dispose();
    _schedule.dispose();
    _anchors.dispose();
    for (final controller in _floors.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _sync() {
    ref
        .read(onboardingControllerProvider.notifier)
        .patch(
          (draft) => draft.copyWith(
            sleepHours: _sleep.text,
            jobHours: _job.text,
            commuteHours: _commute.text,
            baselineHours: _baseline.text,
            nonNegotiablesHours: _nonNegotiableHours.text,
            healthBaseline: _health.text,
            fixedJobSchedule: _schedule.text,
            nonNegotiables: _anchors.text.split('\n'),
            chronotypePreset: _chronotype,
            floors: {
              for (final pillar in onboardingPillars)
                pillar: _floors[pillar]!.text,
            },
          ),
        );
  }

  String? _hoursValidator(String? value) {
    final l10n = AppLocalizations.of(context);
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return l10n.onboardingFieldRequired;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0) return l10n.onboardingHoursInvalid;
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    final failure = await ref
        .read(onboardingControllerProvider.notifier)
        .submitStage2();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.onboardingStage2Title,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.onboardingStage2Subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            OnboardingField(
              label: l10n.onboardingSleepHours,
              controller: _sleep,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _sync(),
              validator: _hoursValidator,
            ),
            OnboardingField(
              label: l10n.onboardingJobHours,
              controller: _job,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _sync(),
              validator: _hoursValidator,
            ),
            OnboardingField(
              label: l10n.onboardingCommuteHours,
              controller: _commute,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _sync(),
              validator: _hoursValidator,
            ),
            OnboardingField(
              label: l10n.onboardingBaselineHours,
              controller: _baseline,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _sync(),
              validator: _hoursValidator,
            ),
            OnboardingField(
              label: l10n.onboardingNonNegotiableHours,
              controller: _nonNegotiableHours,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _sync(),
              validator: _hoursValidator,
            ),
            OnboardingField(
              label: l10n.onboardingHealthBaseline,
              hint: l10n.onboardingHealthBaselineHint,
              controller: _health,
              maxLines: 2,
              onChanged: (_) => _sync(),
            ),
            OnboardingField(
              label: l10n.onboardingFixedJobSchedule,
              hint: l10n.onboardingFixedJobScheduleHint,
              controller: _schedule,
              onChanged: (_) => _sync(),
            ),
            OnboardingField(
              label: l10n.onboardingNonNegotiablesTitle,
              hint: l10n.onboardingNonNegotiablesHint,
              controller: _anchors,
              maxLines: 3,
              onChanged: (_) => _sync(),
            ),
            Text(
              l10n.onboardingChronotypeTitle,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                for (final preset in const [
                  'post_fajr',
                  'mid_morning',
                  'evening',
                ])
                  _ChronotypeChip(
                    label: switch (preset) {
                      'post_fajr' => l10n.onboardingChronotypePostFajr,
                      'mid_morning' => l10n.onboardingChronotypeMidMorning,
                      _ => l10n.onboardingChronotypeEvening,
                    },
                    selected: _chronotype == preset,
                    onTap: () {
                      setState(() => _chronotype = preset);
                      _sync();
                    },
                  ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            Text(l10n.onboardingFloorsTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.onboardingFloorsHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            for (final pillar in onboardingPillars)
              OnboardingField(
                label: pillarLabel(l10n, pillar),
                suffix: l10n.onboardingHoursSuffix,
                controller: _floors[pillar]!,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => _sync(),
                validator: _hoursValidator,
              ),
            if (_failure != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              _failureView(l10n, _failure!),
              const SizedBox(height: LifeOSTokens.spaceSm),
            ],
            if (_submitting)
              const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget)
            else
              LifeOsButton(
                label: l10n.onboardingSaveReality,
                onPressed: _submit,
              ),
          ],
        ),
      ),
    );
  }

  Widget _failureView(AppLocalizations l10n, OnboardingFailure failure) {
    return switch (failure) {
      OverConstraintFailure() => DeficitBanner(failure: failure),
      NetworkFailure() => OfflineBanner(message: l10n.onboardingNetwork),
      // The server's reason is developer-facing prose (English, untranslated);
      // the screen shows calm localized copy instead (Doc 01 §8-3).
      ServerRejectedFailure() => CalmErrorView(
        title: l10n.onboardingErrorTitle,
        message: l10n.onboardingServerRejected,
      ),
      UnknownOnboardingFailure() => CalmErrorView(
        title: l10n.onboardingErrorTitle,
        message: l10n.onboardingSubmitError,
      ),
      // Stage 2 never stamps completion; a wrapper here is still a calm
      // submit failure (TASK-013 keeps the sealed hierarchy exhaustive).
      CompletionFailedFailure() => CalmErrorView(
        title: l10n.onboardingErrorTitle,
        message: l10n.onboardingSubmitError,
      ),
    };
  }
}

class _ChronotypeChip extends StatelessWidget {
  const _ChronotypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceSm,
            vertical: LifeOSTokens.spaceXs,
          ),
          decoration: BoxDecoration(
            color: selected
                ? LifeOSTokens.pillarHighlight.withValues(
                    alpha: LifeOSTokens.pillarTintAlpha,
                  )
                : dark
                ? LifeOSTokens.surfacesElevatedDark
                : LifeOSTokens.surfacesElevatedLight,
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            border: Border.all(
              color: selected
                  ? LifeOSTokens.pillarHighlight
                  : dark
                  ? LifeOSTokens.surfacesBorderSubtleDark
                  : LifeOSTokens.surfacesBorderSubtleLight,
            ),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(label, style: theme.textTheme.labelLarge),
          ),
        ),
      ),
    );
  }
}
