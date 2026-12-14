/// The weekly Memory Filmstrip (TASK-103B, D12; Doc 02 §2.2).
///
/// Lives in the Future Self tab — the Memory Timeline's home (Doc 01 §5-12) —
/// because Today Home's top-level card count is fixed at four (AC1).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/widgets/filmstrip_slot.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The horizontal seven-day strip with all five mandatory faces.
class FilmstripView extends ConsumerWidget {
  /// Creates the strip.
  const FilmstripView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(filmstripProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.filmstripTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        switch (async) {
          AsyncData(value: FilmstripPopulated(:final slots, :final offline)) =>
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (offline) ...[
                  OfflineBanner(message: l10n.filmstripOffline),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                ],
                SizedBox(
                  height: LifeOSTokens.spaceXl * 3,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: slots.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: LifeOSTokens.spaceXs),
                    itemBuilder: (context, index) =>
                        FilmstripSlot(slot: slots[index]),
                  ),
                ),
              ],
            ),
          AsyncData(value: FilmstripEmpty()) => EmptyStateView(
            title: l10n.filmstripTitle,
            message: l10n.filmstripEmptyMessage,
            actionLabel: l10n.ritualContinue,
            onAction: () => ref.invalidate(filmstripProvider),
            primary: false,
          ),
          AsyncData(value: FilmstripError()) => ErrorStateView(
            title: l10n.filmstripErrorTitle,
            message: l10n.filmstripErrorMessage,
            retryLabel: l10n.retry,
            onRetry: () => ref.read(filmstripProvider.notifier).refresh(),
          ),
          _ => const SizedBox(
            height: LifeOSTokens.spaceXl * 3,
            child: Row(
              children: [
                Expanded(
                  child: LoadingShimmer(height: LifeOSTokens.spaceXl * 3),
                ),
              ],
            ),
          ),
        },
      ],
    );
  }
}
