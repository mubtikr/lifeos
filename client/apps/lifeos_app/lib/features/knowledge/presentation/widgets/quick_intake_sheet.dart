/// Quick-intake sheet (TASK-402B plan D7; Doc 03 §5.2-6): ISBN scan, URL
/// paste or manual registration of an owned resource.
///
/// The merged contract's `CreateItemRequest` accepts `title`, `item_type`,
/// `topics`, `primary_category_id` and `progress_pct` only, so a scanned ISBN
/// or pasted URL is preserved as a source topic tag (`isbn:…` / `url:…`)
/// rather than silently dropped; auto-enrichment is backend scope (TASK-402A).
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/isbn_scan_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_choice_chip.dart';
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
  })
  onCreate,
  required bool canScanIsbn,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) =>
      QuickIntakeSheet(onCreate: onCreate, canScanIsbn: canScanIsbn),
);

/// The sheet body rendered inside the modal bottom sheet.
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
  })
  onCreate;

  /// Whether the camera barcode scan action is available on this platform.
  final bool canScanIsbn;

  @override
  State<QuickIntakeSheet> createState() => _QuickIntakeSheetState();
}

class _QuickIntakeSheetState extends State<QuickIntakeSheet> {
  final _title = TextEditingController();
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
      if (_mode == _IntakeMode.isbn && _isbn.text.trim().isNotEmpty)
        'isbn:${_isbn.text.trim()}',
      if (_mode == _IntakeMode.url && _url.text.trim().isNotEmpty)
        'url:${_url.text.trim()}',
    ];
    final ok = await widget.onCreate(
      title: title,
      itemType: _type,
      topics: topics,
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
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
    );
    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.intakeSheetTitle,
                  style: theme.textTheme.titleMedium,
                ),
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
                        onTap: _busy
                            ? null
                            : () => setState(() => _mode = mode),
                      ),
                  ],
                ),
                if (_mode == _IntakeMode.isbn) ...[
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  TextField(
                    controller: _isbn,
                    style: theme.textTheme.bodyMedium,
                    decoration: InputDecoration(
                      hintText: strings.isbnHint,
                      border: fieldBorder,
                    ),
                  ),
                  if (widget.canScanIsbn)
                    LifeOsTextButton(
                      label: strings.scanIsbn,
                      onPressed: _busy ? null : _scanIsbn,
                    ),
                ],
                if (_mode == _IntakeMode.url) ...[
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  TextField(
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
                TextField(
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
                        onTap: _busy
                            ? null
                            : () => setState(() => _type = type),
                      ),
                  ],
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                TextField(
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
            ),
          ),
        ),
      ),
    );
  }
}
