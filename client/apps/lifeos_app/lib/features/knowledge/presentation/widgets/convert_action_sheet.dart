/// Convert-to-action sheet (TASK-402B plan D8; T-P3-02): turns an owned
/// resource into a 7-day experiment, a micro-habit or a private ClickUp task
/// (Doc 03 §5.2-16 to 18) with an editable action title and one-line target
/// descriptions.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_sheet_frame.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the convert-action sheet for [itemTitle].
Future<void> showConvertActionSheet(
  BuildContext context, {
  required String itemTitle,
  required Future<bool> Function({
    required ConvertTarget target,
    required String title,
    String? notes,
  })
  onConvert,
}) => showKnowledgeSheet<void>(
  context,
  builder: (sheetContext) =>
      ConvertActionSheet(itemTitle: itemTitle, onConvert: onConvert),
);

/// The sheet body rendered inside the adaptive Knowledge modal.
class ConvertActionSheet extends StatefulWidget {
  /// Creates the convert-action sheet.
  const ConvertActionSheet({
    required this.itemTitle,
    required this.onConvert,
    super.key,
  });

  /// Source owned resource title (prefills the action title).
  final String itemTitle;

  /// Persists the conversion; `true` closes the sheet.
  final Future<bool> Function({
    required ConvertTarget target,
    required String title,
    String? notes,
  })
  onConvert;

  @override
  State<ConvertActionSheet> createState() => _ConvertActionSheetState();
}

class _ConvertActionSheetState extends State<ConvertActionSheet> {
  late final TextEditingController _actionTitle;
  final _notes = TextEditingController();
  ConvertTarget _target = ConvertTarget.sevenDayExperiment;
  bool _busy = false;
  bool _failed = false;
  bool _titleMissing = false;

  @override
  void initState() {
    super.initState();
    _actionTitle = TextEditingController(text: widget.itemTitle);
  }

  @override
  void dispose() {
    _actionTitle.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final title = _actionTitle.text.trim();
    if (title.isEmpty) {
      setState(() {
        _titleMissing = true;
        _failed = false;
      });
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
      _titleMissing = false;
    });
    final notes = _notes.text.trim();
    final ok = await widget.onConvert(
      target: _target,
      title: title,
      notes: notes.isEmpty ? null : notes,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = KnowledgeStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
    );
    final labelStyle = theme.textTheme.labelLarge?.copyWith(color: secondary);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.convertSheetTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.convertSheetCaption(widget.itemTitle),
          style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final target in ConvertTarget.values)
              KnowledgeChoiceChip(
                key: ValueKey<String>('convert-target-${target.name}'),
                label: strings.convertTargetLabel(target),
                selected: _target == target,
                onTap: _busy ? null : () => setState(() => _target = target),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          strings.convertTargetDescription(_target),
          key: const ValueKey<String>('convert-target-description'),
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.actionTitleLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('convert-action-title'),
          controller: _actionTitle,
          style: theme.textTheme.bodyMedium,
          onChanged: (_) {
            if (_titleMissing) setState(() => _titleMissing = false);
          },
          decoration: InputDecoration(
            hintText: strings.actionTitleHint,
            border: fieldBorder,
          ),
        ),
        if (_titleMissing) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.actionTitleRequired,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusWarning
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('convert-notes'),
          controller: _notes,
          minLines: 2,
          maxLines: 4,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.convertNotesHint,
            border: fieldBorder,
          ),
        ),
        if (_failed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.convertFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: strings.convertConfirm,
          onPressed: _busy ? null : _submit,
        ),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
