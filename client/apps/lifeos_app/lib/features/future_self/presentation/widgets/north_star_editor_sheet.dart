/// Editable North Star sheet: Anti-Vision, per-pillar 3-year vision, identity
/// statements and active season (T-W5-02; PUT /identity/profile).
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

/// Opens the North Star editor for [snapshot].
Future<void> showNorthStarEditor(
  BuildContext context, {
  required FutureSelfSnapshot snapshot,
}) => showFutureSelfEditor(
  context,
  NorthStarEditorSheet(snapshot: snapshot),
);

/// Editable North Star form.
class NorthStarEditorSheet extends ConsumerStatefulWidget {
  /// Creates the sheet seeded from [snapshot].
  const NorthStarEditorSheet({required this.snapshot, super.key});

  /// Current snapshot; preserved fields (chronotype/audit) ride along on save.
  final FutureSelfSnapshot snapshot;

  @override
  ConsumerState<NorthStarEditorSheet> createState() =>
      _NorthStarEditorSheetState();
}

class _NorthStarEditorSheetState extends ConsumerState<NorthStarEditorSheet> {
  late final TextEditingController _antiVision;
  late final TextEditingController _identity;
  late final TextEditingController _season;
  late final Map<String, TextEditingController> _vision;
  String? _validationError;
  FutureSelfFailure? _failure;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _antiVision = TextEditingController(text: widget.snapshot.antiVision);
    _identity = TextEditingController(
      text: widget.snapshot.identityStatements.join('\n'),
    );
    _season = TextEditingController(text: widget.snapshot.activeSeasonName);
    _vision = {
      for (final pillar in futureSelfPillars)
        pillar: TextEditingController(
          text: widget.snapshot.visionByPillar[pillar] ?? '',
        ),
    };
  }

  @override
  void dispose() {
    _antiVision.dispose();
    _identity.dispose();
    _season.dispose();
    for (final controller in _vision.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final strings = FutureSelfStrings.of(context);
    final update = ProfileUpdate(
      antiVision: _antiVision.text,
      visionByPillar: {
        for (final entry in _vision.entries) entry.key: entry.value.text,
      },
      identityStatements: [
        for (final line in _identity.text.split('\n'))
          if (line.trim().isNotEmpty) line.trim(),
      ],
      activeSeasonName: _season.text,
      chronotypePreset: widget.snapshot.chronotypePreset,
      realityAudit: widget.snapshot.realityAudit,
    );
    final hasVision = update.visionByPillar.values.any(
      (value) => value.trim().isNotEmpty,
    );
    if (!hasVision &&
        update.antiVision.trim().isEmpty &&
        update.identityStatements.isEmpty) {
      setState(() {
        _validationError = strings.validationNorthStar;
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
        .saveProfile(update);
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
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final urgent = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final failure = _failure;
    return EditorSheetScaffold(
      key: const ValueKey<String>('north-star-editor'),
      title: strings.editNorthStarTitle,
      closeLabel: strings.close,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          LifeOsTextButton(
            key: const ValueKey<String>('north-star-cancel'),
            label: strings.cancel,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          LifeOsButton(
            key: const ValueKey<String>('north-star-save'),
            label: _saving ? strings.saving : strings.save,
            onPressed: _saving ? null : () => unawaited(_save()),
          ),
        ],
      ),
      children: [
        Text(
          strings.antiVisionLabel,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('north-star-anti-vision'),
          controller: _antiVision,
          minLines: 2,
          maxLines: 4,
          decoration: editorFieldDecoration(
            context,
            hint: strings.antiVisionHint,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceMd),
        Text(
          strings.identityLabel,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('north-star-identity'),
          controller: _identity,
          minLines: 2,
          maxLines: 4,
          decoration: editorFieldDecoration(
            context,
            hint: strings.identityHint,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceMd),
        Text(
          strings.seasonLabel,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('north-star-season'),
          controller: _season,
          decoration: editorFieldDecoration(
            context,
            hint: strings.activeSeasonHint,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceMd),
        Text(
          strings.visionLabel,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        for (final pillar in futureSelfPillars) ...[
          Text(
            strings.visionForPillar(strings.pillar(pillar)),
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          TextField(
            key: ValueKey<String>('north-star-vision-$pillar'),
            controller: _vision[pillar],
            minLines: 1,
            maxLines: 3,
            decoration: editorFieldDecoration(context),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (_validationError != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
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
