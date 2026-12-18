/// Item detail view (T-P3-02; Chapter 5 §4.1): the desktop right-pane and the
/// mobile bottom-sheet body showing metadata, progress stepper, experiments,
/// notes/chunks with add-note and Edit/Convert/Delete actions.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_app/features/knowledge/presentation/widgets/knowledge_skeleton.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Detail panel for one owned resource.
class ItemDetailView extends StatefulWidget {
  /// Creates the item detail view.
  const ItemDetailView({
    required this.item,
    required this.experiments,
    required this.strings,
    required this.onLoadChunks,
    required this.onAddChunk,
    required this.onEdit,
    required this.onConvert,
    required this.onDelete,
    required this.onProgressChanged,
    this.onClose,
    super.key,
  });

  /// Owned resource shown in the panel.
  final KnowledgeItemView item;

  /// Experiments already linked to [item].
  final List<KnowledgeExperimentView> experiments;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Loads indexed notes/chunks; null when the call fails.
  final Future<List<KnowledgeChunkView>?> Function(String itemId) onLoadChunks;

  /// Adds one note; false on failure.
  final Future<bool> Function(String itemId, String content) onAddChunk;

  /// Opens the edit sheet.
  final VoidCallback onEdit;

  /// Opens the convert sheet.
  final VoidCallback onConvert;

  /// Requests deletion.
  final VoidCallback onDelete;

  /// Reports a new whole progress percentage (0–100).
  final ValueChanged<int>? onProgressChanged;

  /// Closes the mobile detail sheet; null inside the desktop split pane.
  final VoidCallback? onClose;

  @override
  State<ItemDetailView> createState() => _ItemDetailViewState();
}

class _ItemDetailViewState extends State<ItemDetailView> {
  final _note = TextEditingController();
  List<KnowledgeChunkView> _chunks = const [];
  bool _loadingChunks = true;
  bool _chunksFailed = false;
  bool _savingNote = false;
  bool _noteFailed = false;

  @override
  void initState() {
    super.initState();
    _loadChunks();
  }

  @override
  void didUpdateWidget(covariant ItemDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _note.clear();
      _noteFailed = false;
      _chunks = const [];
      _loadChunks();
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadChunks() async {
    setState(() {
      _loadingChunks = true;
      _chunksFailed = false;
    });
    final loaded = await widget.onLoadChunks(widget.item.id);
    if (!mounted) return;
    setState(() {
      _loadingChunks = false;
      _chunksFailed = loaded == null;
      _chunks = loaded ?? const [];
    });
  }

  Future<void> _addNote() async {
    if (_savingNote) return;
    final content = _note.text.trim();
    if (content.isEmpty) return;
    setState(() {
      _savingNote = true;
      _noteFailed = false;
    });
    final ok = await widget.onAddChunk(widget.item.id, content);
    if (!mounted) return;
    if (ok) {
      _note.clear();
      setState(() => _savingNote = false);
      await _loadChunks();
    } else {
      setState(() {
        _savingNote = false;
        _noteFailed = true;
      });
    }
  }

  void _stepProgress(int delta) {
    final start = widget.item.progressWhole;
    var next = start + delta;
    if (next < 0) next = 0;
    if (next > 100) next = 100;
    widget.onProgressChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final item = widget.item;
    final progress = item.progressWhole;
    final meta = <String>[
      if (item.author != null && item.author!.isNotEmpty) item.author!,
      if (item.categoryName != null && item.categoryName!.isNotEmpty)
        item.categoryName!,
      if (item.totalPages != null) '${item.totalPages} pp',
      if (item.estimatedHours != null && item.estimatedHours!.isNotEmpty)
        '${item.estimatedHours} h',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.detailsTitle,
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (widget.onClose != null)
              IconButton(
                key: const ValueKey<String>('detail-close'),
                tooltip: strings.close,
                icon: const Icon(Icons.close),
                onPressed: widget.onClose,
              ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(item.title, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          [
            strings.itemTypeLabel(item.itemType),
            if (meta.isNotEmpty) meta.join(' · '),
          ].join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        if (item.topics.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            item.topics.join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (item.isbn != null && item.isbn!.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            '${strings.isbnLabel}: ${item.isbn}',
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (item.url != null && item.url!.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            item.url!,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Row(
          children: [
            IconButton(
              key: const ValueKey<String>('detail-progress-down'),
              tooltip: strings.decreaseProgress,
              icon: const Icon(Icons.remove),
              onPressed: widget.onProgressChanged == null || progress <= 0
                  ? null
                  : () => _stepProgress(-10),
            ),
            Expanded(
              child: Text(
                strings.progressLabel('$progress'),
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('detail-progress-up'),
              tooltip: strings.increaseProgress,
              icon: const Icon(Icons.add),
              onPressed: widget.onProgressChanged == null || progress >= 100
                  ? null
                  : () => _stepProgress(10),
            ),
          ],
        ),
        if (widget.experiments.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(strings.experimentsTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (final experiment in widget.experiments)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Text(
                strings.experimentLabel(experiment),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOSTokens.statusPositive,
                ),
              ),
            ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            LifeOsTextButton(
              key: const ValueKey<String>('detail-edit'),
              label: strings.editAction,
              onPressed: widget.onEdit,
            ),
            LifeOsTextButton(
              key: const ValueKey<String>('detail-convert'),
              label: strings.convertAction,
              onPressed: widget.onConvert,
            ),
            LifeOsTextButton(
              key: const ValueKey<String>('detail-delete'),
              label: strings.deleteAction,
              onPressed: widget.onDelete,
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.notesLabel, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (_loadingChunks)
          const KnowledgeSkeleton(height: LifeOSTokens.spaceXl)
        else if (_chunksFailed) ...[
          Text(
            strings.notesLoadFailed,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
          LifeOsTextButton(
            label: strings.retry,
            onPressed: _loadChunks,
          ),
        ] else if (_chunks.isEmpty)
          Text(
            strings.notesEmpty,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          )
        else
          for (final chunk in _chunks)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.surfacesElevatedDark
                      : LifeOSTokens.surfacesElevatedLight,
                  borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    LifeOSTokens.spaceXs,
                  ),
                  child: Text(
                    chunk.content,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
            ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TextField(
          key: const ValueKey<String>('note-field'),
          controller: _note,
          minLines: 1,
          maxLines: 3,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: strings.addNoteHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
            ),
          ),
        ),
        if (_noteFailed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.noteFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.brightness == Brightness.dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LifeOsTextButton(
            key: const ValueKey<String>('note-save'),
            label: strings.saveNote,
            onPressed: _savingNote ? null : _addNote,
          ),
        ),
      ],
    );
  }
}
