/// Memory Inspector fact detail panel (T-W7-02).
///
/// Shows the full fact text, provenance (source excerpt/title/device and
/// participants) and the supersession chain from `/history`. Never renders a
/// raw UUID — chain nodes and successors resolve to readable fact text.
library;

import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/features/settings/memory_inspector/l10n/memory_inspector_strings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/widgets/provenance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Fact detail panel used by the desktop pane and the mobile sheet.
class MemoryDetailPanel extends StatelessWidget {
  /// Creates the detail panel.
  const MemoryDetailPanel({
    required this.fact,
    required this.strings,
    this.history,
    this.historyLoading = false,
    this.historyUnavailable = false,
    this.successorText,
    this.onClose,
    this.onPin,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  /// The selected fact.
  final MemoryFactView fact;

  /// Active localized copy.
  final MemoryInspectorStrings strings;

  /// Loaded supersession chain, when available.
  final MemoryHistory? history;

  /// True while the chain request is in flight.
  final bool historyLoading;

  /// True when the history endpoint is unavailable.
  final bool historyUnavailable;

  /// Readable successor fact text, when known.
  final String? successorText;

  /// Closes the panel/sheet (desktop pane omits it).
  final VoidCallback? onClose;

  /// Pins/unpins the fact.
  final VoidCallback? onPin;

  /// Edits the fact.
  final VoidCallback? onEdit;

  /// Deletes the fact.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final primary = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;

    return SingleChildScrollView(
      key: ValueKey<String>('memory-detail-${fact.id}'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.detailTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (onPin != null)
                IconButton(
                  key: const ValueKey<String>('memory-detail-pin'),
                  tooltip: fact.pinnedInCore ? strings.unpin : strings.pin,
                  onPressed: onPin,
                  icon: Icon(
                    fact.pinnedInCore
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                    color: secondary,
                  ),
                ),
              if (onEdit != null)
                IconButton(
                  key: const ValueKey<String>('memory-detail-edit'),
                  tooltip: strings.edit,
                  onPressed: onEdit,
                  icon: Icon(Icons.edit_outlined, color: secondary),
                ),
              if (onDelete != null)
                IconButton(
                  key: const ValueKey<String>('memory-detail-delete'),
                  tooltip: strings.delete,
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, color: secondary),
                ),
              if (onClose != null)
                IconButton(
                  key: const ValueKey<String>('memory-detail-close'),
                  tooltip: strings.close,
                  onPressed: onClose,
                  icon: Icon(Icons.close, color: secondary),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ProvenancePill(
                modality: fact.sourceModality,
                label: strings.modality(fact.sourceModality),
              ),
              if (fact.pillarKey != null)
                _DetailTag(label: strings.pillar(fact.pillarKey!)),
              _DetailTag(label: strings.importance(fact.importance)),
              if (fact.pinnedInCore) _DetailTag(label: strings.pinned),
              if (fact.isHistorical) _DetailTag(label: strings.superseded),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            fact.factText,
            style: theme.textTheme.bodyLarge?.copyWith(color: primary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.validity(fact.validFrom, fact.validUntil),
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
          if (fact.supersededBy != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.supersededBy(
                successorText ?? strings.supersededByUnknown,
              ),
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceMd),
          Text(
            strings.sourceLabel,
            style: theme.textTheme.titleSmall?.copyWith(color: primary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          _DetailRow(
            label: strings.sourceLabel,
            value: strings.modality(fact.sourceModality),
          ),
          if (fact.sourceTitle != null && fact.sourceTitle!.trim().isNotEmpty)
            _DetailRow(
              label: strings.sourceTitleLabel,
              value: fact.sourceTitle!.trim(),
            ),
          if (fact.sourceExcerpt != null &&
              fact.sourceExcerpt!.trim().isNotEmpty)
            _DetailRow(
              label: strings.sourceExcerptLabel,
              value: fact.sourceExcerpt!.trim(),
            ),
          if (fact.sourceDeviceName != null &&
              fact.sourceDeviceName!.trim().isNotEmpty)
            _DetailRow(
              label: strings.deviceLabel,
              value: fact.sourceDeviceName!.trim(),
            ),
          if (fact.participants.isNotEmpty)
            _DetailRow(
              label: strings.participantsLabel,
              value: fact.participants.join(strings.isArabic ? '، ' : ', '),
            ),
          const SizedBox(height: LifeOSTokens.spaceMd),
          Text(
            strings.historyTitle,
            style: theme.textTheme.titleSmall?.copyWith(color: primary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (historyLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: LifeOSTokens.spaceSm),
              child: LinearProgressIndicator(
                key: ValueKey<String>('memory-history-loading'),
                minHeight: 3,
              ),
            )
          else if (historyUnavailable)
            Text(
              strings.historyUnavailable,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            )
          else
            ..._historyEntries(theme, border, secondary, muted),
        ],
      ),
    );
  }

  List<Widget> _historyEntries(
    ThemeData theme,
    Color border,
    Color secondary,
    Color muted,
  ) {
    final chain = history?.chain ?? const <MemoryHistoryEntry>[];
    if (chain.isEmpty) {
      return [
        Text(
          strings.historyEmpty,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
      ];
    }
    return [
      for (final entry in chain)
        DecoratedBox(
          key: ValueKey<String>('memory-history-${entry.id}'),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: border),
            ),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: LifeOSTokens.spaceXs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.relation(entry.relation),
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  entry.factText.trim().isEmpty
                      ? strings.historyUnknownFact
                      : entry.factText,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
                if (entry.validFrom != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: LifeOSTokens.spaceXs,
                    ),
                    child: Text(
                      strings.validity(entry.validFrom!, entry.validUntil),
                      style: theme.textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ),
              ],
            ),
          ),
        ),
    ];
  }
}

class _DetailTag extends StatelessWidget {
  const _DetailTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ),
        ],
      ),
    );
  }
}
