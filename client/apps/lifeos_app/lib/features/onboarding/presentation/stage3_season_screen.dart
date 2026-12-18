import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';
import 'package:lifeos_app/features/onboarding/data/onboarding_gateway.dart';
import 'package:lifeos_app/features/onboarding/l10n/onboarding_strings.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_field.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_step_header.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/onboarding_step_nav.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/pillar_copy.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Stage 3 — Active Season (Doc 01 §5-15.4; T-W1-04 micro-steps): the season
/// name, 1–3 Boss Fights, and the starter micro-habit Capacity Cap
/// confirmation (max 2), one calm question per screen.
class Stage3SeasonScreen extends ConsumerStatefulWidget {
  /// Creates Stage 3.
  const Stage3SeasonScreen({required this.draft, super.key});

  /// The current draft answers.
  final OnboardingDraft draft;

  @override
  ConsumerState<Stage3SeasonScreen> createState() => _Stage3SeasonScreenState();
}

class _Stage3SeasonScreenState extends ConsumerState<Stage3SeasonScreen> {
  static const int _stepCount = 3;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _season;
  late List<OnboardingBossFight> _fights;
  late List<OnboardingDailyLever> _levers;
  final _fightTitles = <String, TextEditingController>{};
  final _leverTitles = <String, TextEditingController>{};
  int _step = 0;
  bool _submitting = false;
  OnboardingFailure? _failure;

  @override
  void initState() {
    super.initState();
    _season = TextEditingController(text: widget.draft.seasonName);
    _fights = [...widget.draft.bossFights];
    _levers = [...widget.draft.dailyLevers];
    for (final fight in _fights) {
      _fightTitles[fight.id] = TextEditingController(text: fight.title);
    }
    for (final lever in _levers) {
      _leverTitles[lever.id] = TextEditingController(text: lever.title);
    }
    if (_fights.isEmpty) {
      _fights = [_newFight()];
      _fightTitles[_fights.first.id] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _season.dispose();
    for (final controller in _fightTitles.values) {
      controller.dispose();
    }
    for (final controller in _leverTitles.values) {
      controller.dispose();
    }
    super.dispose();
  }

  OnboardingBossFight _newFight() => OnboardingBossFight(
    id: newUuid(),
    pillar: onboardingPillars.first,
    title: '',
  );

  void _sync() {
    _fights = [
      for (final fight in _fights)
        fight.copyWith(title: _fightTitles[fight.id]?.text ?? fight.title),
    ];
    _levers = [
      for (final lever in _levers)
        lever.copyWith(title: _leverTitles[lever.id]?.text ?? lever.title),
    ];
    ref
        .read(onboardingControllerProvider.notifier)
        .patch(
          (draft) => draft.copyWith(
            seasonName: _season.text,
            bossFights: _fights,
            dailyLevers: _levers,
          ),
        );
  }

  void _addFight() {
    if (_fights.length >= 3) return;
    final fight = _newFight();
    setState(() {
      _fights = [..._fights, fight];
      _fightTitles[fight.id] = TextEditingController();
    });
    _sync();
  }

  void _removeFight(String fightId) {
    final removedLevers = _levers
        .where((lever) => lever.parentId == fightId)
        .toList();
    setState(() {
      _fights = _fights.where((fight) => fight.id != fightId).toList();
      _fightTitles.remove(fightId)?.dispose();
      _levers = _levers.where((lever) => lever.parentId != fightId).toList();
      for (final lever in removedLevers) {
        _leverTitles.remove(lever.id)?.dispose();
      }
    });
    _sync();
  }

  void _addLever() {
    if (_levers.length >= 2 || _fights.isEmpty) return;
    final lever = OnboardingDailyLever(
      id: newUuid(),
      parentId: _fights.first.id,
      title: '',
    );
    setState(() {
      _levers = [..._levers, lever];
      _leverTitles[lever.id] = TextEditingController();
    });
    _sync();
  }

  void _removeLever(String leverId) {
    setState(() {
      _levers = _levers.where((lever) => lever.id != leverId).toList();
      _leverTitles.remove(leverId)?.dispose();
    });
    _sync();
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _step = (_step + 1).clamp(0, _stepCount - 1));
  }

  void _back() {
    setState(() => _step = (_step - 1).clamp(0, _stepCount - 1));
  }

  Future<void> _finish() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_fights.isEmpty) {
      setState(() => _failure = const ServerRejectedFailure(null));
      return;
    }
    setState(() {
      _submitting = true;
      _failure = null;
    });
    _sync();
    final failure = await ref
        .read(onboardingControllerProvider.notifier)
        .complete();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final strings = OnboardingStrings.of(context);
    final theme = Theme.of(context);
    final isLast = _step == _stepCount - 1;
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.onboardingStage3Title,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.onboardingStage3Subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            OnboardingStepHeader(
              step: _step + 1,
              total: _stepCount,
              title: switch (_step) {
                0 => strings.stage3Step1Title,
                1 => strings.stage3Step2Title,
                _ => strings.stage3Step3Title,
              },
              hint: switch (_step) {
                0 => strings.stage3Step1Hint,
                1 => strings.stage3Step2Hint,
                _ => strings.stage3Step3Hint,
              },
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            ..._stepBody(l10n, theme),
            if (isLast) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsSurface(
                child: Text(
                  l10n.onboardingCapacityCap,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
              if (_failure != null) ...[
                const SizedBox(height: LifeOSTokens.spaceSm),
                CalmErrorView(
                  title: l10n.onboardingErrorTitle,
                  message: switch (_failure) {
                    NetworkFailure() => l10n.onboardingNetwork,
                    ServerRejectedFailure() => l10n.onboardingServerRejected,
                    CompletionFailedFailure() => l10n.onboardingCompleteFailed,
                    OnboardingFailure() => l10n.onboardingSubmitError,
                    null => l10n.onboardingSubmitError,
                  },
                ),
              ],
            ],
            const SizedBox(height: LifeOSTokens.spaceMd),
            if (_submitting)
              const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget)
            else
              OnboardingStepNav(
                // A calmer retry label when only the completion stamp is left
                // (TASK-013): the primary CTA re-runs the idempotent call.
                primaryLabel: isLast
                    ? _failure is CompletionFailedFailure
                          ? l10n.onboardingCompleteRetry
                          : l10n.onboardingFinish
                    : l10n.onboardingContinue,
                onPrimary: isLast ? _finish : _next,
                onBack: _step > 0 ? _back : null,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _stepBody(AppLocalizations l10n, ThemeData theme) {
    return switch (_step) {
      0 => [
        OnboardingField(
          label: l10n.onboardingSeasonLabel,
          hint: l10n.onboardingSeasonHint,
          controller: _season,
          onChanged: (_) => _sync(),
          validator: (value) => (value ?? '').trim().isEmpty
              ? l10n.onboardingSeasonRequired
              : null,
        ),
      ],
      1 => [
        for (var index = 0; index < _fights.length; index++)
          LifeOsSurface(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${index + 1}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: LifeOsTheme.mutedText(theme.brightness),
                        ),
                      ),
                    ),
                    if (_fights.length > 1)
                      IconButton(
                        tooltip: l10n.onboardingRemove,
                        onPressed: () => _removeFight(_fights[index].id),
                        icon: Icon(
                          Icons.remove_circle_outline,
                          color: LifeOsTheme.mutedText(theme.brightness),
                        ),
                      ),
                  ],
                ),
                OnboardingField(
                  label: l10n.onboardingBossFightTitle,
                  controller: _fightTitles[_fights[index].id]!,
                  onChanged: (_) => _sync(),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? l10n.onboardingFightTitleRequired
                      : null,
                ),
                _PillarPicker(
                  label: l10n.onboardingBossFightPillar,
                  value: _fights[index].pillar,
                  onChanged: (pillar) {
                    setState(() {
                      _fights = [
                        for (final fight in _fights)
                          if (fight.id == _fights[index].id)
                            fight.copyWith(pillar: pillar)
                          else
                            fight,
                      ];
                    });
                    _sync();
                  },
                ),
              ],
            ),
          ),
        if (_fights.length < 3)
          LifeOsTextButton(
            label: l10n.onboardingAddBossFight,
            onPressed: _addFight,
          )
        else
          Text(
            l10n.onboardingFightCapReached,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
      ],
      _ => [
        for (final lever in _levers)
          LifeOsSurface(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(l10n.onboardingStarterHabitTitle)),
                    IconButton(
                      tooltip: l10n.onboardingRemove,
                      onPressed: () => _removeLever(lever.id),
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: LifeOsTheme.mutedText(theme.brightness),
                      ),
                    ),
                  ],
                ),
                OnboardingField(
                  label: l10n.onboardingStarterHabitTitle,
                  controller: _leverTitles[lever.id]!,
                  onChanged: (_) => _sync(),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? l10n.onboardingFieldRequired
                      : null,
                ),
                _FightPicker(
                  label: l10n.onboardingBossFightsTitle,
                  fights: _fights,
                  value: lever.parentId,
                  onChanged: (parentId) {
                    setState(() {
                      _levers = [
                        for (final current in _levers)
                          if (current.id == lever.id)
                            current.copyWith(parentId: parentId)
                          else
                            current,
                      ];
                    });
                    _sync();
                  },
                ),
              ],
            ),
          ),
        if (_levers.length < 2)
          LifeOsTextButton(
            label: l10n.onboardingAddStarterHabit,
            onPressed: _addLever,
          )
        else
          Text(
            l10n.onboardingHabitCapReached,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
      ],
    };
  }
}

class _PillarPicker extends StatelessWidget {
  const _PillarPicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final pillar in onboardingPillars)
          DropdownMenuItem(
            value: pillar,
            child: Text(pillarLabel(l10n, pillar)),
          ),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }
}

class _FightPicker extends StatelessWidget {
  const _FightPicker({
    required this.label,
    required this.fights,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<OnboardingBossFight> fights;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: fights.any((fight) => fight.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (var index = 0; index < fights.length; index++)
          DropdownMenuItem(
            value: fights[index].id,
            child: Text(
              fights[index].title.trim().isEmpty
                  ? '${index + 1}'
                  : fights[index].title,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }
}
