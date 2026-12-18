/// Quick-intake sheet (TASK-402B plan D7; T-P3-02; Doc 03 §5.2-6): ISBN scan,
/// URL paste or manual registration of an owned resource.
///
/// ISBN/URL/author are sent as their own P3-01 fields when present (never
/// stuffed into topics); the backend ignores unknown fields on older builds,
/// and the local repository keeps topics clean.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/isbn_scan_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_sheet_frame.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

enum _IntakeMode { isbn, url, manual }

/// Opens the quick-intake sheet.
///
/// [canScanIsbn] gates the camera barcode scan to phone form factors only
/// (Doc 09 v3.8: macOS has no camera entitlement and Windows has no
/// `mobile_scanner` implementation — TASK-402B review round 1).
Future<void> showQuickIntakeSheet(
  BuildContext context, {
  required Future<bool> Function({
    required String title,
    required KnowledgeItemType itemType,
    required List<String> topics,
    String? isbn,
    String? url,
    String? author,
  })
  onCreate,
  required bool canScanIsbn,
}) => showKnowledgeSheet<void>(
  context,
  builder: (sheetContext) =>
      QuickIntakeSheet(onCreate: onCreate, canScanIsbn: canScanIsbn),
);

/// The sheet body rendered inside the adaptive Knowledge modal.
class QuickIntakeSheet extends StatefulWidget {
  /// Creates the quick-intake sheet.
  const QuickIntakeSheet({
    required this.onCreate,
    required this.canScanIsbn,
    super.key,
  });

  /// Persists the owned resource; `true` closes the sheet.
  final Future<bool> Function({
    required String title,
    required KnowledgeItemType itemType,
    required List<String> topics,
    String? isbn,
    String? url,
    String? author,
  })
  onCreate;

  /// Whether the camera barcode scan action is available on this platform.
  final bool canScanIsbn;

  @override
  State<QuickIntakeSheet> createState() => _QuickIntakeSheetState();
}

class _QuickIntakeSheetState extends State<QuickIntakeSheet> {
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _isbn = TextEditingController();
  final _url = TextEditingController();
  final _topics = TextEditingController();
  _IntakeMode _mode = _IntakeMode.manual;
  KnowledgeItemType _type = KnowledgeItemType.book;
  bool _busy = false;
  bool _failed = false;
  bool _titleMissing = false;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _isbn.dispose();
    _url.dispose();
    _topics.dispose();
    super.dispose();
  }

  Future<void> _scanIsbn() async {
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const IsbnScanScreen()),
    );
    if (!mounted || scanned == null || scanned.isEmpty) return;
    setState(() => _isbn.text = scanned);
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    if (_busy) return;
    if (title.isEmpty) {
      // Never let the primary CTA look broken: tell the user what is missing
      // (TASK-402B local review finding 7).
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
    final topics = [
      for (final raw in _topics.text.split(','))
        if (raw.trim().isNotEmpty) raw.trim(),
    ];
    final author = _author.text.trim();
    final isbn = _isbn.text.trim();
    final url = _url.text.trim();
    final ok = await widget.onCreate(
      title: title,
      itemType: _type,
      topics: topics,
      isbn: _mode == _IntakeMode.isbn && isbn.isNotEmpty ? isbn : null,
      url: _mode == _IntakeMode.url && url.isNotEmpty ? url : null,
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
        Text(strings.intakeSheetTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final mode in _IntakeMode.values)
              KnowledgeChoiceChip(
                key: ValueKey<String>('intake-mode-${mode.name}'),
                label: switch (mode) {
                  _IntakeMode.isbn => strings.intakeIsbn,
                  _IntakeMode.url => strings.intakeUrl,
                  _IntakeMode.manual => strings.intakeManual,
                },
                selected: _mode == mode,
                onTap: _busy ? null : () => setState(() => _mode = mode),
              ),
          ],
        ),
        if (_mode == _IntakeMode.isbn) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(strings.isbnLabel, style: labelStyle),
          const SizedBox(height: LifeOSTokens.spaceXs),
          TextField(
            key: const ValueKey<String>('intake-isbn-field'),
            controller: _isbn,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.isbnHint,
              border: fieldBorder,
            ),
          ),
          if (widget.canScanIsbn)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: LifeOsTextButton(
                label: strings.scanIsbn,
                onPressed: _busy ? null : _scanIsbn,
              ),
            ),
        ],
        if (_mode == _IntakeMode.url) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(strings.urlLabel, style: labelStyle),
          const SizedBox(height: LifeOSTokens.spaceXs),
          TextField(
            key: const ValueKey<String>('intake-url-field'),
            controller: _url,
            keyboardType: TextInputType.url,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.urlHint,
              border: fieldBorder,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.titleLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('intake-title-field'),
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
          key: const ValueKey<String>('intake-author-field'),
          controller: _author,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.authorHint,
            border: fieldBorder,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.typeSectionLabel,
          style: theme.textTheme.labelLarge?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final type in KnowledgeItemType.values)
              KnowledgeChoiceChip(
                key: ValueKey<String>('intake-type-${type.name}'),
                label: strings.itemTypeLabel(type),
                selected: _type == type,
                onTap: _busy ? null : () => setState(() => _type = type),
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.topicsLabel, style: labelStyle),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('intake-topics-field'),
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
            strings.saveItemFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          label: strings.saveItem,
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
