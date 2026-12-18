/// Today Home: the four-card daily cockpit (TASK-103B, D3;
/// Doc 01 §5-17, §8-13). Enter Laser Mode starts the Laser Live Activity
/// and keeps the widget snapshot in sync (TASK-104, Doc 07 §3.2-7).
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_slot_section.dart';
import 'package:lifeos_app/features/rituals/presentation/morning_ritual_sheet.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/features/today/presentation/widgets/hero_highlight_card.dart';
import 'package:lifeos_app/features/today/presentation/widgets/micro_habit_pills.dart';
import 'package:lifeos_app/features/today/presentation/widgets/next_up_list.dart';
import 'package:lifeos_app/features/today/presentation/widgets/pending_triage_banner.dart';
import 'package:lifeos_app/features/today/presentation/widgets/supervisor_triage_sheet.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Today Home's four cards in one calm scroll.
class TodayScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const TodayScreen({this.now, super.key});

  /// Fixed clock reference for goldens and widget tests; wall clock when null.
  final DateTime? now;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Drain any AppIntent flags and publish the current widget snapshot
      // without blocking the first paint (TASK-104 D7).
      unawaited(
        ref.read(laserLiveActivityProvider.notifier).replayPendingIntents(),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref.read(laserLiveActivityProvider.notifier).replayPendingIntents(),
      );
    }
  }

  void _startLaser() {
    HapticFeedback.mediumImpact();
    unawaited(ref.read(laserLiveActivityProvider.notifier).start());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(todayHomeProvider);
    // Every Highlight change republishes the Lock Screen snapshot.
    ref.listen(todayHomeProvider, (previous, next) {
      unawaited(
        ref
            .read(laserLiveActivityProvider.notifier)
            .syncSnapshot(now: widget.now),
      );
    });
    return SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceLg,
          LifeOSTokens.spaceMd,
          // Clear the floating capture button (Doc 01 §8-12 thumb zone).
          LifeOSTokens.spaceXl * 2,
        ),
        children: [
          _header(context, l10n),
          const SizedBox(height: LifeOSTokens.spaceSm),
          ..._body(context, ref, l10n, async),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(l10n.todayGreeting, style: theme.textTheme.headlineSmall),
        ),
        IconButton(
          tooltip: l10n.settingsTitle,
          onPressed: () => context.push('/settings'),
          icon: Icon(
            Icons.settings_outlined,
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
      ],
    );
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<TodayHomeState> async,
  ) {
    return switch (async) {
      AsyncData(value: TodayHomeLoading()) => const [
        LoadingShimmer(),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 160),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 96),
      ],
      AsyncData(value: TodayHomeError()) => [
        LifeOsSurface(
          child: ErrorStateView(
            title: l10n.errorTitle,
            message: l10n.todayErrorMessage,
            retryLabel: l10n.retry,
            onRetry: () => ref.read(todayHomeProvider.notifier).refresh(),
          ),
        ),
      ],
      AsyncData(
        value: TodayHomeEmpty(:final triage, :final nextUp, :final pills),
      ) =>
        _cards(
          context,
          ref,
          l10n,
          triage: triage,
          nextUp: nextUp,
          pills: pills,
        ),
      AsyncData(
        value: TodayHomePopulated(
          :final highlight,
          :final triage,
          :final nextUp,
          :final pills,
        ),
      ) =>
        _cards(
          context,
          ref,
          l10n,
          highlight: highlight,
          triage: triage,
          nextUp: nextUp,
          pills: pills,
        ),
      AsyncData(
        value: TodayHomeOffline(
          :final highlight,
          :final triage,
          :final nextUp,
          :final pills,
        ),
      ) =>
        _cards(
          context,
          ref,
          l10n,
          highlight: highlight,
          triage: triage,
          nextUp: nextUp,
          pills: pills,
          offline: true,
        ),
      AsyncError() => [
        LifeOsSurface(
          child: ErrorStateView(
            title: l10n.errorTitle,
            message: l10n.todayErrorMessage,
            retryLabel: l10n.retry,
            onRetry: () => ref.read(todayHomeProvider.notifier).refresh(),
          ),
        ),
      ],
      _ => const [
        LoadingShimmer(),
        SizedBox(height: LifeOSTokens.spaceSm),
        LoadingShimmer(height: 160),
      ],
    };
  }

  List<Widget> _cards(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    HighlightDto? highlight,
    List<TriageItem> triage = const [],
    List<NextUpItem> nextUp = const [],
    List<String> pills = const [],
    bool offline = false,
  }) {
    final spiritualPill = _spiritualPill(context, ref, l10n);
    final allPills = [
      if (spiritualPill != null) spiritualPill,
      ...pills,
    ];
    // Pending Supervisor proposals group INSIDE Card 3 (the collapsible
    // triage banner) so Today Home never exceeds four top-level cards
    // (TASK-502 AC1; Doc 01 §8-13, §5-17.3).
    final supervisorCount = _pendingSupervisorCount(
      ref.watch(supervisorProposalsProvider),
    );
    return [
      if (offline) ...[
        OfflineBanner(message: l10n.todayOfflineNote),
        const SizedBox(height: LifeOSTokens.spaceSm),
      ],
      // Card 1 — Temporal Horizon (self-driven by the spiritual feature).
      // The screen owns the single cached-mode banner (the card must not
      // duplicate it — TASK-102's shell contract).
      const TemporalHorizonCard(),
      const SizedBox(height: LifeOSTokens.spaceSm),
      // Card 2 — the Dawn Gold hero with the single primary CTA.
      HeroHighlightCard(
        highlight: highlight,
        now: widget.now,
        onPlan: () => showMorningRitual(context),
        onEnterLaserMode: _startLaser,
      ),
      if (triage.isNotEmpty || supervisorCount > 0) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        // Card 3 — collapsible triage + Supervisor proposals (one card).
        PendingTriageBanner(
          items: triage,
          supervisorCount: supervisorCount,
          onSupervisorTap: supervisorCount > 0
              ? () => showSupervisorTriageSheet(context)
              : null,
        ),
      ],
      const SizedBox(height: LifeOSTokens.spaceSm),
      // Card 4 — compact pills + Next Up.
      LifeOsSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (allPills.isNotEmpty) ...[
              Text(
                l10n.pillsTitle,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: LifeOsTheme.secondaryText(
                    Theme.of(context).brightness,
                  ),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              MicroHabitPills(
                pills: allPills,
                onChecked: (_) => HapticFeedback.lightImpact(),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
            ],
            // Regimen slots (TASK-304B, Doc 07 §6.7-59) render INSIDE this
            // existing Card 4 and self-hide when the stack is empty — the
            // four-card cap stays intact (Today Home <= 4 top-level cards).
            const RegimenSlotSection(),
            NextUpList(
              items: nextUp,
              onPlan: () => showMorningRitual(context),
            ),
          ],
        ),
      ),
    ];
  }

  /// Pending proposals currently awaiting a decision.
  int _pendingSupervisorCount(AsyncValue<SupervisorProposalsState> async) =>
      switch (async) {
        AsyncData(value: final SupervisorProposalsPopulated populated) =>
          populated.proposals.where((proposal) => proposal.isPending).length,
        _ => 0,
      };

  /// The next prayer anchor as a compact pill ("Asr · 15:42").
  String? _spiritualPill(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final horizon = ref.watch(prayerHorizonProvider);
    final snapshot = switch (horizon) {
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => snapshot,
      _ => null,
    };
    if (snapshot == null) return null;
    final currentTime = widget.now ?? DateTime.now();
    final entries = snapshot.clockTimes.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final next = entries
        .where((entry) => entry.value.isAfter(currentTime))
        .firstOrNull;
    if (next == null) return null;
    final name = switch (next.key) {
      'fajr' => l10n.prayerFajr,
      'dhuhr' => l10n.prayerDhuhr,
      'asr' => l10n.prayerAsr,
      'maghrib' => l10n.prayerMaghrib,
      _ => l10n.prayerIsha,
    };
    String two(int n) => n.toString().padLeft(2, '0');
    return '$name · ${two(next.value.hour)}:${two(next.value.minute)}';
  }
}
