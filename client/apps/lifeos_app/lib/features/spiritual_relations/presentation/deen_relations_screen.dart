/// Deen & Relations Deep View (Doc 01 §5-21.3, Doc 02 Module 6, TASK-401).
///
/// Sanctuary Teal prayer consistency heat-strip + one-tap prayer logging
/// with non-judgmental bedtime/Fajr insight, Quran/Adhkar tiny habits,
/// Warm Rose relatives cadence list with Green/Amber/Rose badges and
/// one-tap interaction logging, and the exact-decimal Zakat Hawl card —
/// token-only, all five mandatory states (Doc 01 §8-9).
library;

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/hud_brief_card.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/spiritual_relations_routes.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/add_relative_sheet.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/interaction_log_sheet.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/prayer_heat_strip.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/prayer_log_sheet.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/relatives_cadence_card.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/tiny_habits_card.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/zakat_hawl_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Deen & Relations Deep View screen.
class DeenRelationsScreen extends ConsumerWidget {
  /// Creates the Deen & Relations Deep View.
  const DeenRelationsScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = SpiritualRelationsRoutes.deepViewPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = SpiritualRelationsStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(deenRelationsControllerProvider);

    final body = switch (async) {
      AsyncLoading<DeenRelationsState>() => _DeenLoading(strings: strings),
      AsyncError<DeenRelationsState>() => _DeenError(
        strings: strings,
        onRetry: () => ref.invalidate(deenRelationsControllerProvider),
      ),
      AsyncData<DeenRelationsState>(:final value) => switch (value) {
        DeenRelationsLoading() => _DeenLoading(strings: strings),
        DeenRelationsEmpty() => _EmptyView(strings: strings),
        DeenRelationsError() => _DeenError(
          strings: strings,
          onRetry: () => ref.invalidate(deenRelationsControllerProvider),
        ),
        final DeenRelationsData data => _DeenDataView(
          data: data,
          offline: value is DeenRelationsOffline,
          strings: strings,
        ),
      },
    };

    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceXl,
          ),
          children: [
            Text(strings.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: LifeOSTokens.spaceSm),
            body,
          ],
        ),
      ),
    );
  }
}

class _DeenLoading extends StatelessWidget {
  const _DeenLoading({required this.strings});

  final SpiritualRelationsStrings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.loading,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(Theme.of(context).brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: LifeOSTokens.spaceXl),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(),
      ],
    );
  }
}

class _DeenError extends StatelessWidget {
  const _DeenError({required this.strings, required this.onRetry});

  final SpiritualRelationsStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.errorTitle,
        message: strings.errorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
    );
  }
}

class _EmptyView extends ConsumerWidget {
  const _EmptyView({required this.strings});

  final SpiritualRelationsStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LifeOsSurface(
      child: EmptyStateView(
        title: strings.emptyTitle,
        message: strings.emptyMessage,
        actionLabel: strings.addRelative,
        onAction: () => showAddRelativeSheet(
          context,
          onAdd:
              ({
                required String name,
                required Ring ring,
                int? cadenceDays,
                String? notes,
                String? communicationStyle,
              }) => ref
                  .read(deenRelationsControllerProvider.notifier)
                  .addRelative(
                    name: name,
                    ring: ring,
                    cadenceDays: cadenceDays,
                    notes: notes,
                    communicationStyle: communicationStyle,
                  ),
        ),
      ),
    );
  }
}

class _DeenDataView extends ConsumerWidget {
  const _DeenDataView({
    required this.data,
    required this.offline,
    required this.strings,
  });

  final DeenRelationsData data;
  final bool offline;
  final SpiritualRelationsStrings strings;

  String _todayDate() {
    final now = DateTime.now();
    final year = now.year.toString().padLeft(4, '0');
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String _prayerEventId(PrayerName prayer, String date) {
    final suffix = Random.secure().nextInt(1 << 32).toRadixString(16);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return 'prayer-${prayer.wireValue}-$date-$stamp-$suffix';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(deenRelationsControllerProvider.notifier);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final analytics = data.analytics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        LifeOsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.prayerSectionTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              PrayerHeatStrip(days: analytics.heatStrip, strings: strings),
              const SizedBox(height: LifeOSTokens.spaceSm),
              if (analytics.hasCorrelation)
                Text(
                  strings.analyticsLine(
                    formatExactDecimal(analytics.missedRateOnLateDays!),
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: LifeOSTokens.pillarSpiritual,
                  ),
                )
              else
                Text(
                  strings.analyticsEmpty,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(strings.prayerTodayTitle, style: theme.textTheme.titleSmall),
              for (final prayer in PrayerName.values)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.prayerLabel(prayer),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(
                          LifeOSTokens.spaceTouchTarget,
                          LifeOSTokens.spaceTouchTarget,
                        ),
                        foregroundColor: theme.colorScheme.onSurface,
                      ),
                      onPressed: () {
                        final date = _todayDate();
                        showPrayerLogSheet(
                          context,
                          prayer: prayer,
                          onSelect: (status) => controller.logPrayer(
                            date: date,
                            prayer: prayer,
                            status: status,
                            clientEventId: _prayerEventId(prayer, date),
                          ),
                        );
                      },
                      child: Text(strings.logAction),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TinyHabitsCard(
          presets: data.tinyHabits,
          strings: strings,
          onOpenHabits: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const HealthDeepViewScreen(),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        RelativesCadenceCard(
          entries: data.cadence,
          strings: strings,
          onLogInteraction: (entry) => showInteractionLogSheet(
            context,
            contactName: entry.contact.name,
            onSelect: (type, summary) => controller.logInteraction(
              relationshipId: entry.contact.id,
              type: type,
              occurredAt: DateTime.now().toUtc(),
              summary: summary,
            ),
          ),
          onAddRelative: () => showAddRelativeSheet(
            context,
            onAdd: controller.addRelative,
          ),
          onOpenBrief: (entry) =>
              showHudBriefSheet(context, personId: entry.contact.id),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        ZakatHawlCard(
          report: data.zakatReport,
          strings: strings,
          onCalculate: (anchorDate, nisabEgp) => controller.calculateZakat(
            anchorDate: anchorDate,
            nisabEgp: nisabEgp,
          ),
        ),
      ],
    );
  }
}
