/// Editable Goal Tree sheet: 1–3 Boss Fights plus up to two Daily Levers
/// (T-W5-02; PUT /identity/goals).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/editor_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Goal Tree editor seeded from [goals].
Future<void> showGoalTreeEditor(
  BuildContext context, {
  required List<GoalNode> goals,
}) => showFutureSelfEditor(context, GoalTreeEditorSheet(goals: goals));

class _FightDraft {
  _FightDraft({required this.id, required this.title, required this.pillar});

  final String id;
  final TextEditingController title;
  String pillar;
}

class _LeverDraft {
  _LeverDraft({required this.id, required this.title, required this.parentId});

  final String id;
  final TextEditingController title;
  String parentId;
}

/// Editable season goal tree.
class GoalTreeEditorSheet extends ConsumerStatefulWidget {
  /// Creates the sheet seeded from [goals].
  const GoalTreeEditorSheet({required this.goals, super.key});

  /// Current goals from the snapshot.
  final List<GoalNode> goals;

  @override
  ConsumerState<GoalTreeEditorSheet> createState() =>
      _GoalTreeEditorSheetState();
}

class _GoalTreeEditorSheetState extends ConsumerState<GoalTreeEditorSheet> {
  final List<_FightDraft> _fights = [];
  final List<_LeverDraft> _levers = [];
  String? _validationError;
  FutureSelfFailure? _failure;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final goal in widget.goals) {
      if (goal.hierarchyLevel == 2) {
        _fights.add(
          _FightDraft(
            id: goal.id,
            title: TextEditingController(text: goal.title),
            pillar: futureSelfPillars.contains(goal.pillarKey)
                ? goal.pillarKey
                : 'deen',
          ),
        );
      } else if (goal.hierarchyLevel == 3) {
        _levers.add(
          _LeverDraft(
            id: goal.id,
            title: TextEditingController(text: goal.title),
            parentId: goal.parentId ?? '',
          ),
        );
      }
    }
    for (final lever in _levers) {
      if (!_fights.any((fight) => fight.id == lever.parentId) &&
          _fights.isNotEmpty) {
        lever.parentId = _fights.first.id;
      }
    }
  }

  @override
  void dispose() {
    for (final fight in _fights) {
      fight.title.dispose();
    }
    for (final lever in _levers) {
      lever.title.dispose();
    }
    super.dispose();
  }

  void _addFight() {
    if (_fights.length >= 3) return;
    setState(() {
      _fights.add(
        _FightDraft(
          id: newFutureSelfId(),
          title: TextEditingController(),
          pillar: 'deen',
        ),
      );
      for (final lever in _levers) {
        if (lever.parentId.isEmpty) lever.parentId = _fights.first.id;
      }
    });
  }

  void _removeFight(_FightDraft fight) {
    setState(() {
      _fights.remove(fight);
      fight.title.dispose();
      final fallback = _fights.isEmpty ? '' : _fights.first.id;
      for (final lever in _levers) {
        if (lever.parentId == fight.id) lever.parentId = fallback;
      }
    });
  }

  void _addLever() {
    if (_levers.length >= 2 || _fights.isEmpty) return;
    setState(() {
      _levers.add(
        _LeverDraft(
          id: newFutureSelfId(),
          title: TextEditingController(),
          parentId: _fights.first.id,
        ),
      );
    });
  }

  void _removeLever(_LeverDraft lever) {
    setState(() {
      _levers.remove(lever);
      lever.title.dispose();
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final strings = FutureSelfStrings.of(context);
    final fights = [
      for (final fight in _fights)
        if (fight.title.text.trim().isNotEmpty)
          GoalDraft(
            id: fight.id,
            title: fight.title.text.trim(),
            pillarKey: fight.pillar,
          ),
    ];
    final levers = [
      for (final lever in _levers)
        if (lever.title.text.trim().isNotEmpty &&
            _fights.any((fight) => fight.id == lever.parentId))
          GoalDraft(
            id: lever.id,
            title: lever.title.text.trim(),
            parentId: lever.parentId,
          ),
    ];
    if (fights.isEmpty || fights.length > 3) {
      setState(() {
        _validationError = strings.validationBossFights;
        _failure = null;
      });
      return;
    }
    final hasBlankTitle =
        _fights.any((fight) => fight.title.text.trim().isEmpty) ||
        _levers.any((lever) => lever.title.text.trim().isEmpty);
    if (hasBlankTitle) {
      setState(() {
        _validationError = strings.validationGoalTitle;
        _failure = null;
      });
      return;
    }
    setState(() {
      _saving = true;
      _validationError = null;
      _failure = null;
    });
    final failure = await ref
        .read(futureSelfControllerProvider.notifier)
        .saveGoals(GoalsUpdate(bossFights: fights, dailyLevers: levers));
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final urgent = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final failure = _failure;
    return EditorSheetScaffold(
      key: const ValueKey<String>('goal-tree-editor'),
      title: strings.editGoalsTitle,
      closeLabel: strings.close,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          LifeOsTextButton(
            key: const ValueKey<String>('goal-tree-cancel'),
            label: strings.cancel,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          LifeOsButton(
            key: const ValueKey<String>('goal-tree-save'),
            label: _saving ? strings.saving : strings.save,
            onPressed: _saving ? null : () => unawaited(_save()),
          ),
        ],
      ),
      children: [
        Text(strings.bossFightLabel, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        for (var index = 0; index < _fights.length; index++)
          _FightRow(
            key: ValueKey<String>('goal-fight-${_fights[index].id}'),
            index: index,
            fight: _fights[index],
            strings: strings,
            onPillarChanged: (pillar) =>
                setState(() => _fights[index].pillar = pillar),
            onRemove: _fights[index].id.isEmpty
                ? null
                : () => _removeFight(_fights[index]),
          ),
        if (_fights.length < 3)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsTextButton(
              key: const ValueKey<String>('goal-add-fight'),
              label: strings.addBossFight,
              onPressed: _saving ? null : _addFight,
            ),
          ),
        const SizedBox(height: LifeOSTokens.spaceMd),
        Text(strings.dailyLeverLabel, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        for (var index = 0; index < _levers.length; index++)
          _LeverRow(
            key: ValueKey<String>('goal-lever-${_levers[index].id}'),
            lever: _levers[index],
            fights: _fights,
            strings: strings,
            onParentChanged: (parentId) =>
                setState(() => _levers[index].parentId = parentId),
            onRemove: () => _removeLever(_levers[index]),
          ),
        if (_levers.length < 2 && _fights.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LifeOsTextButton(
              key: const ValueKey<String>('goal-add-lever'),
              label: strings.addDailyLever,
              onPressed: _saving ? null : _addLever,
            ),
          ),
        if (_levers.length >= 2 || _fights.isEmpty)
          Text(
            strings.parentLabel,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
        if (_validationError != null) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            _validationError!,
            style: theme.textTheme.bodySmall?.copyWith(color: urgent),
          ),
        ],
        if (failure != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.saveFailed(failure.kind),
            style: theme.textTheme.bodySmall?.copyWith(color: urgent),
          ),
        ],
      ],
    );
  }
}

class _FightRow extends StatelessWidget {
  const _FightRow({
    required this.index,
    required this.fight,
    required this.strings,
    required this.onPillarChanged,
    required this.onRemove,
    super.key,
  });

  final int index;
  final _FightDraft fight;
  final FutureSelfStrings strings;
  final ValueChanged<String> onPillarChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: ValueKey<String>('goal-fight-title-$index'),
            controller: fight.title,
            decoration: editorFieldDecoration(
              context,
              hint: strings.goalTitleHint,
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey<String>('goal-fight-pillar-$index'),
                  initialValue: fight.pillar,
                  isExpanded: true,
                  decoration: editorFieldDecoration(context),
                  items: [
                    for (final pillar in futureSelfPillars)
                      DropdownMenuItem(
                        value: pillar,
                        child: Text(strings.pillar(pillar)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) onPillarChanged(value);
                  },
                ),
              ),
              if (onRemove != null)
                SizedBox(
                  width: LifeOSTokens.spaceTouchTarget,
                  height: LifeOSTokens.spaceTouchTarget,
                  child: IconButton(
                    tooltip: strings.remove,
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LeverRow extends StatelessWidget {
  const _LeverRow({
    required this.lever,
    required this.fights,
    required this.strings,
    required this.onParentChanged,
    required this.onRemove,
    super.key,
  });

  final _LeverDraft lever;
  final List<_FightDraft> fights;
  final FutureSelfStrings strings;
  final ValueChanged<String> onParentChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: lever.title,
                  decoration: editorFieldDecoration(
                    context,
                    hint: strings.goalTitleHint,
                  ),
                ),
              ),
              SizedBox(
                width: LifeOSTokens.spaceTouchTarget,
                height: LifeOSTokens.spaceTouchTarget,
                child: IconButton(
                  tooltip: strings.remove,
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          DropdownButtonFormField<String>(
            initialValue: fights.any((fight) => fight.id == lever.parentId)
                ? lever.parentId
                : null,
            isExpanded: true,
            decoration: editorFieldDecoration(
              context,
              hint: strings.parentLabel,
            ),
            items: [
              for (final fight in fights)
                DropdownMenuItem(
                  value: fight.id,
                  child: Text(
                    fight.title.text.trim().isEmpty
                        ? strings.bossFightLabel
                        : fight.title.text.trim(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) onParentChanged(value);
            },
          ),
        ],
      ),
    );
  }
}
