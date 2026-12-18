/// Coach conversation history sheet: saved threads, open, delete and start a
/// new conversation (T-P2-02 / T-W5-03).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/coach_threads_controller.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/editor_sheet.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/future_self_time.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the adaptive conversation history sheet.
Future<void> showCoachHistorySheet(BuildContext context) =>
    showFutureSelfEditor(context, const CoachHistorySheet());

/// Saved conversation list bound to [coachThreadsProvider].
class CoachHistorySheet extends ConsumerStatefulWidget {
  /// Creates the history sheet.
  const CoachHistorySheet({super.key});

  @override
  ConsumerState<CoachHistorySheet> createState() => _CoachHistorySheetState();
}

class _CoachHistorySheetState extends ConsumerState<CoachHistorySheet> {
  String? _openingId;
  String? _deletingId;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(coachThreadsProvider.notifier).load());
    });
  }

  Future<void> _open(CoachThreadSummary summary) async {
    if (_openingId != null || _deletingId != null) return;
    setState(() {
      _openingId = summary.id;
      _actionError = null;
    });
    final failure = await ref
        .read(coachThreadProvider.notifier)
        .openThread(summary);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _openingId = null;
      _actionError = FutureSelfStrings.of(context).coachErrorFor(failure.kind);
    });
  }

  Future<void> _delete(CoachThreadSummary summary) async {
    if (_openingId != null || _deletingId != null) return;
    setState(() {
      _deletingId = summary.id;
      _actionError = null;
    });
    final failure = await ref
        .read(coachThreadProvider.notifier)
        .deleteThread(summary.id);
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _deletingId = null;
        _actionError = FutureSelfStrings.of(context).actionFailed;
      });
      return;
    }
    ref.read(coachThreadsProvider.notifier).remove(summary.id);
    setState(() => _deletingId = null);
  }

  void _startNew() {
    ref.read(coachThreadProvider.notifier).newConversation();
    ref.read(coachThreadsProvider.notifier).reset();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final urgent = theme.brightness == Brightness.dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final state = ref.watch(coachThreadsProvider);
    final busy = _openingId != null || _deletingId != null;

    final children = <Widget>[];
    if (_actionError != null) {
      children.add(
        Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: LifeOSTokens.spaceSm,
          ),
          child: Text(
            _actionError!,
            key: const ValueKey<String>('coach-history-error'),
            style: theme.textTheme.bodySmall?.copyWith(color: urgent),
          ),
        ),
      );
    }
    if (state.loading && state.threads.isEmpty) {
      children.addAll(const [
        LoadingShimmer(height: LifeOSTokens.spaceXl),
        SizedBox(height: LifeOSTokens.spaceXs),
        LoadingShimmer(height: LifeOSTokens.spaceXl),
      ]);
    } else if (state.failureKind != null && state.threads.isEmpty) {
      children.addAll([
        Text(
          strings.coachErrorFor(state.failureKind),
          style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const ValueKey<String>('coach-history-retry'),
            style: TextButton.styleFrom(
              minimumSize: const Size(
                LifeOSTokens.spaceTouchTarget,
                LifeOSTokens.spaceTouchTarget,
              ),
              foregroundColor: theme.colorScheme.onSurface,
            ),
            onPressed: () =>
                unawaited(ref.read(coachThreadsProvider.notifier).load()),
            child: Text(strings.retry),
          ),
        ),
      ]);
    } else if (state.threads.isEmpty) {
      children.add(
        Text(
          strings.noConversations,
          style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
        ),
      );
    } else {
      for (final summary in state.threads) {
        children.add(
          _ThreadTile(
            summary: summary,
            strings: strings,
            opening: _openingId == summary.id,
            deleting: _deletingId == summary.id,
            busy: busy,
            onOpen: () => unawaited(_open(summary)),
            onDelete: () => unawaited(_delete(summary)),
          ),
        );
      }
    }

    return EditorSheetScaffold(
      key: const ValueKey<String>('coach-history-sheet'),
      title: strings.historyTitle,
      closeLabel: strings.close,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          LifeOsButton(
            key: const ValueKey<String>('coach-history-new'),
            label: strings.newConversation,
            onPressed: _startNew,
          ),
        ],
      ),
      children: children,
    );
  }
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({
    required this.summary,
    required this.strings,
    required this.opening,
    required this.deleting,
    required this.busy,
    required this.onOpen,
    required this.onDelete,
  });

  final CoachThreadSummary summary;
  final FutureSelfStrings strings;
  final bool opening;
  final bool deleting;
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final title = summary.title.trim().isEmpty
        ? strings.untitledConversation
        : summary.title.trim();
    final updatedAt = summary.updatedAt;
    final subtitle = updatedAt == null
        ? null
        : formatFutureSelfDate(context, updatedAt);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: DecoratedBox(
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
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                key: ValueKey<String>('coach-history-thread-${summary.id}'),
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardMacos,
                ),
                onTap: busy ? null : onOpen,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(
                    LifeOSTokens.spaceXs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: LifeOSTokens.spaceXs / 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (opening)
              const Padding(
                padding: EdgeInsetsDirectional.only(
                  end: LifeOSTokens.spaceXs,
                ),
                child: SizedBox(
                  width: LifeOSTokens.spaceSm,
                  height: LifeOSTokens.spaceSm,
                  child: CircularProgressIndicator(
                    strokeWidth: LifeOSTokens.spaceXs / 4,
                  ),
                ),
              ),
            SizedBox(
              width: LifeOSTokens.spaceTouchTarget,
              height: LifeOSTokens.spaceTouchTarget,
              child: IconButton(
                key: ValueKey<String>('coach-history-delete-${summary.id}'),
                tooltip: strings.deleteConversation,
                onPressed: busy ? null : onDelete,
                icon: deleting
                    ? const SizedBox(
                        width: LifeOSTokens.spaceSm,
                        height: LifeOSTokens.spaceSm,
                        child: CircularProgressIndicator(
                          strokeWidth: LifeOSTokens.spaceXs / 4,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
