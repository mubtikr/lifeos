/// Edit-item sheet (T-P3-02; K7): updates title, topics and author through
/// `PATCH /api/v1/knowledge/items/{id}`.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_sheet_frame.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the edit-item sheet for [item].
Future<void> showEditItemSheet(
  BuildContext context, {
  required KnowledgeItemView item,
  required Future<bool> Function({
    required String title,
    required List<String> topics,
    String? author,
  })
  onSave,
}) => showKnowledgeSheet<void>(
  context,
  builder: (sheetContext) => EditItemSheet(item: item, onSave: onSave),
);

/// The edit-item sheet body.
class EditItemSheet extends StatefulWidget {
  /// Creates the edit-item sheet.
  const EditItemSheet({required this.item, required this.onSave, super.key});

  /// Resource being edited.
  final KnowledgeItemView item;

  /// Persists the changes; `true` closes the sheet.
  final Future<bool> Function({
    required String title,
    required List<String> topics,
    String? author,
  })
  onSave;

  @override
  State<EditItemSheet> createState() => _EditItemSheetState();
}

class _EditItemSheetState extends State<EditItemSheet> {
  late final TextEditingController _title;
  late final TextEditingController _author;
  late final TextEditingController _topics;
  bool _busy = false;
  bool _failed = false;
  bool _titleMissing = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.item.title);
    _author = TextEditingController(text: widget.item.author ?? '');
    _topics = TextEditingController(text: widget.item.topics.join(', '));
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _topics.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final title = _title.text.trim();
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
    final author = _author.text.trim();
    final topics = [
      for (final raw in _topics.text.split(','))
        if (raw.trim().isNotEmpty) raw.trim(),
    ];
    final ok = await widget.onSave(
      title: title,
      topics: topics,
      author: author.isEmpty ? null : author,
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
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
    );
    final labelStyle = theme.textTheme.labelLarge?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.editItemTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.titleLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('edit-item-title'),
          controller: _title,
          style: theme.textTheme.bodyMedium,
          onChanged: (_) {
            if (_titleMissing) setState(() => _titleMissing = false);
          },
          decoration: InputDecoration(
            hintText: strings.titleHint,
            border: fieldBorder,
          ),
        ),
        if (_titleMissing) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.titleRequired,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusWarning
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.authorLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('edit-item-author'),
          controller: _author,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.authorHint,
            border: fieldBorder,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.topicsLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('edit-item-topics'),
          controller: _topics,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.topicsHint,
            border: fieldBorder,
          ),
        ),
        if (_failed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.updateFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          key: const ValueKey<String>('edit-item-save'),
          label: strings.saveChanges,
          onPressed: _busy ? null : _save,
        ),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
