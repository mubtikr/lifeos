/// Future Self Tab (TASK-404; Doc 01 §8, Doc 07 §6.4; T-W5-02 / T-W5-03).
///
/// Adaptive layout: conversation-first on mobile, two-pane on desktop
/// (North Star + Goal Tree + Memory Filmstrip rail beside the Coach). North
/// Star and the Goal Tree are editable in place, and all five mandatory
/// states keep calm bilingual copy with retry.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_chat_view.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/future_self_time.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/goal_tree_editor_sheet.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/goal_tree_view.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/north_star_card.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/north_star_editor_sheet.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/mcp_bound_goal_progress.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/filmstrip_view.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

const _emptySnapshot = FutureSelfSnapshot(
  antiVision: '',
  visionStatements: [],
  goals: [],
);

/// The Future Self tab screen.
class FutureSelfScreen extends ConsumerStatefulWidget {
  /// Creates the Future Self screen.
  const FutureSelfScreen({super.key});

  @override
  ConsumerState<FutureSelfScreen> createState() => _FutureSelfScreenState();
}

class _FutureSelfScreenState extends ConsumerState<FutureSelfScreen> {
  final GlobalKey _coachKey = GlobalKey();

  void _scrollToCoach() {
    final coachContext = _coachKey.currentContext;
    if (coachContext == null) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    unawaited(
      Scrollable.ensureVisible(
        coachContext,
        alignment: 0.05,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final async = ref.watch(futureSelfControllerProvider);
    if (async case AsyncData(:final value)) {
      if (value is FutureSelfData) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref
              .read(coachThreadProvider.notifier)
              .hydrate(
                value.thread,
                threadId: value.threadId,
                nextCursor: value.nextCursor,
              );
        });
      }
    }
    void refresh() => ref.read(futureSelfControllerProvider.notifier).refresh();

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: switch (async) {
          AsyncError() => _ErrorFace(
            strings: strings,
            kind: FutureSelfFailureKind.server,
            onRetry: refresh,
          ),
          AsyncData(value: FutureSelfLoading()) => const _LoadingFace(),
          AsyncData(
            value: FutureSelfError(
              :final kind,
              :final retryAfterSeconds,
              :final resetsAt,
            ),
          ) =>
            _ErrorFace(
              strings: strings,
              kind: kind,
              retryAfterSeconds: retryAfterSeconds,
              resetsAt: resetsAt,
              onRetry: refresh,
            ),
          AsyncData(value: FutureSelfEmpty(:final offline)) => _EmptyFace(
            strings: strings,
            offline: offline,
            onRefresh: refresh,
            onWriteNorthStar: () => unawaited(
              showNorthStarEditor(context, snapshot: _emptySnapshot),
            ),
          ),
          AsyncData(value: final FutureSelfData data) => _PopulatedFace(
            data: data,
            strings: strings,
            coachKey: _coachKey,
            onAskCoach: _scrollToCoach,
            onEditNorthStar: () => unawaited(
              showNorthStarEditor(context, snapshot: data.snapshot),
            ),
            onEditGoals: () => unawaited(
              showGoalTreeEditor(context, goals: data.snapshot.goals),
            ),
          ),
          _ => const _LoadingFace(),
        },
      ),
    );
  }
}

class _LoadingFace extends StatelessWidget {
  const _LoadingFace();

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    return Semantics(
      label: strings.loading,
      liveRegion: true,
      child: ListView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        children: const [
          LoadingShimmer(height: LifeOSTokens.spaceXl * 3),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl * 3),
        ],
      ),
    );
  }
}

class _EmptyFace extends StatelessWidget {
  const _EmptyFace({
    required this.strings,
    required this.offline,
    required this.onRefresh,
    required this.onWriteNorthStar,
  });

  final FutureSelfStrings strings;
  final bool offline;
  final VoidCallback onRefresh;
  final VoidCallback onWriteNorthStar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      children: [
        Text(strings.screenTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        LifeOsSurface(
          child: EmptyStateView(
            title: strings.emptyTitle,
            message: strings.emptyMessage,
            actionLabel: strings.writeNorthStar,
            onAction: onWriteNorthStar,
          ),
        ),
        if (offline) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey<String>('future-self-empty-refresh'),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  LifeOSTokens.spaceTouchTarget,
                  LifeOSTokens.spaceTouchTarget,
                ),
                foregroundColor: theme.colorScheme.onSurface,
              ),
              onPressed: onRefresh,
              child: Text(strings.refresh),
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceLg),
        const FilmstripView(),
      ],
    );
  }
}

class _ErrorFace extends StatelessWidget {
  const _ErrorFace({
    required this.strings,
    required this.kind,
    required this.onRetry,
    this.retryAfterSeconds,
    this.resetsAt,
  });

  final FutureSelfStrings strings;
  final FutureSelfFailureKind kind;
  final int? retryAfterSeconds;
  final DateTime? resetsAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final retryAtLabel = resetsAt == null
        ? null
        : formatFutureSelfClock(context, resetsAt!);
    return ListView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      children: [
        Text(strings.screenTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsSurface(
          child: ErrorStateView(
            title: strings.errorTitle,
            message: strings.snapshotErrorFor(
              kind,
              retryAfterSeconds: retryAfterSeconds,
              resetsAt: resetsAt,
              retryAtLabel: retryAtLabel,
            ),
            retryLabel: strings.retry,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.strings, required this.onAskCoach});

  final FutureSelfStrings strings;
  final VoidCallback onAskCoach;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            strings.screenTitle,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        TextButton(
          key: const ValueKey<String>('future-self-ask-coach'),
          style: TextButton.styleFrom(
            minimumSize: const Size(
              LifeOSTokens.spaceTouchTarget,
              LifeOSTokens.spaceTouchTarget,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceXs,
            ),
            foregroundColor: theme.colorScheme.onSurface,
          ),
          onPressed: onAskCoach,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.chat_bubble_outline_rounded,
                size: LifeOSTokens.spaceSm,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs / 2),
              Text(strings.askCoach),
            ],
          ),
        ),
      ],
    );
  }
}

class _PopulatedFace extends ConsumerWidget {
  const _PopulatedFace({
    required this.data,
    required this.strings,
    required this.coachKey,
    required this.onAskCoach,
    required this.onEditNorthStar,
    required this.onEditGoals,
  });

  final FutureSelfData data;
  final FutureSelfStrings strings;
  final GlobalKey coachKey;
  final VoidCallback onAskCoach;
  final VoidCallback onEditNorthStar;
  final VoidCallback onEditGoals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final header = _Header(strings: strings, onAskCoach: onAskCoach);
    final coach = KeyedSubtree(key: coachKey, child: const CoachChatView());
    final northStar = NorthStarCard(
      snapshot: data.snapshot,
      onEdit: onEditNorthStar,
    );
    final goals = GoalTreeView(goals: data.snapshot.goals, onEdit: onEditGoals);
    final offline = data.offline
        ? [
            OfflineBanner(message: strings.offlineBanner),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ]
        : const <Widget>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceMd,
              LifeOSTokens.spaceMd,
              LifeOSTokens.spaceMd,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: LifeOSTokens.spaceXs),
                ...offline,
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 360,
                        child: ListView(
                          padding: const EdgeInsetsDirectional.only(
                            bottom: LifeOSTokens.spaceLg,
                          ),
                          children: [
                            northStar,
                            const SizedBox(height: LifeOSTokens.spaceSm),
                            goals,
                            const McpBoundGoalProgress(),
                            const SizedBox(height: LifeOSTokens.spaceLg),
                            const FilmstripView(),
                          ],
                        ),
                      ),
                      const SizedBox(width: LifeOSTokens.spaceMd),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsetsDirectional.only(
                            bottom: LifeOSTokens.spaceLg,
                          ),
                          children: [coach],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          children: [
            header,
            const SizedBox(height: LifeOSTokens.spaceSm),
            ...offline,
            coach,
            const SizedBox(height: LifeOSTokens.spaceSm),
            northStar,
            const SizedBox(height: LifeOSTokens.spaceSm),
            goals,
            const McpBoundGoalProgress(),
            const SizedBox(height: LifeOSTokens.spaceLg),
            const FilmstripView(),
          ],
        );
      },
    );
  }
}
