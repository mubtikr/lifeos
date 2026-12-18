/// Future Self Tab (TASK-404; Doc 01 §8, Doc 07 §6.4).
///
/// North Star (Vision + Anti-Vision), Goal Tree, the interactive coach chat
/// with structured inline cards, and the Weekly Memory Filmstrip. Implements
/// all five mandatory states with exact bilingual copy: loading obsidian
/// shimmer, empty + CTA, populated, offline/cached and calm error + retry.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_chat_view.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/goal_tree_view.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/north_star_card.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/filmstrip_view.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Future Self tab screen.
class FutureSelfScreen extends ConsumerWidget {
  /// Creates the Future Self screen.
  const FutureSelfScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FutureSelfStrings.of(context);
    final async = ref.watch(futureSelfControllerProvider);
    if (async case AsyncData(:final value)) {
      if (value is FutureSelfData) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          ref.read(coachThreadProvider.notifier).hydrate(value.thread);
        });
      }
    }
    void refresh() => ref.read(futureSelfControllerProvider.notifier).refresh();

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: switch (async) {
          AsyncError() => _ErrorFace(strings: strings, onRetry: refresh),
          AsyncData(value: FutureSelfLoading()) => const _LoadingFace(),
          AsyncData(value: FutureSelfError()) => _ErrorFace(
            strings: strings,
            onRetry: refresh,
          ),
          AsyncData(value: FutureSelfEmpty(:final offline)) => _EmptyFace(
            strings: strings,
            offline: offline,
            onRefresh: refresh,
          ),
          AsyncData(value: final FutureSelfData data) => _PopulatedFace(
            data: data,
            strings: strings,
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
    return ListView(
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
    );
  }
}

class _EmptyFace extends StatelessWidget {
  const _EmptyFace({
    required this.strings,
    required this.offline,
    required this.onRefresh,
  });

  final FutureSelfStrings strings;
  final bool offline;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        LifeOsSurface(
          child: EmptyStateView(
            title: strings.emptyTitle,
            message: strings.emptyMessage,
            actionLabel: strings.refresh,
            onAction: onRefresh,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceLg),
        const FilmstripView(),
      ],
    );
  }
}

class _ErrorFace extends StatelessWidget {
  const _ErrorFace({required this.strings, required this.onRetry});

  final FutureSelfStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      children: [
        LifeOsSurface(
          child: ErrorStateView(
            title: strings.errorTitle,
            message: strings.errorMessage,
            retryLabel: strings.retry,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

class _PopulatedFace extends StatelessWidget {
  const _PopulatedFace({required this.data, required this.strings});

  final FutureSelfData data;
  final FutureSelfStrings strings;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      children: [
        if (data.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        NorthStarCard(snapshot: data.snapshot),
        const SizedBox(height: LifeOSTokens.spaceSm),
        GoalTreeView(goals: data.snapshot.goals),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const CoachChatView(),
        const SizedBox(height: LifeOSTokens.spaceLg),
        const FilmstripView(),
      ],
    );
  }
}
