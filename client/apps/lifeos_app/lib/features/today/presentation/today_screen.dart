/// Today Home: the four-card daily cockpit (TASK-103B, D3;
/// Doc 01 §5-17, §8-13; T-W1-01). Enter Laser Mode starts the Laser Live
/// Activity and keeps the widget snapshot in sync (TASK-104, Doc 07 §3.2-7).
///
/// Desktop/tablet widths flow into two calm columns; the four-card cap and the
/// single Dawn Gold primary CTA hold at every width.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/regimen_slot_section.dart';
import 'package:lifeos_app/features/rituals/presentation/evening_ritual_sheet.dart';
import 'package:lifeos_app/features/rituals/presentation/morning_ritual_sheet.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/ambient_privacy_kill_switch_pill.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/features/today/l10n/today_strings.dart';
import 'package:lifeos_app/features/today/presentation/widgets/hero_highlight_card.dart';
import 'package:lifeos_app/features/today/presentation/widgets/micro_habit_pills.dart';
import 'package:lifeos_app/features/today/presentation/widgets/next_up_list.dart';
import 'package:lifeos_app/features/today/presentation/widgets/pending_triage_banner.dart';
import 'package:lifeos_app/features/today/presentation/widgets/supervisor_triage_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Fixed clock override for goldens and widget tests; null uses wall clock.
final todayClockProvider = Provider<DateTime?>((ref) => null);

/// Whether touch haptics are appropriate on the current platform.
bool get _supportsHaptics =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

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
  DateTime? _nowOverride;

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
    if (_supportsHaptics) {
      HapticFeedback.mediumImpact();
    }
    unawaited(ref.read(laserLiveActivityProvider.notifier).start());
  }

  @override
  Widget build(BuildContext context) {
    _nowOverride = widget.now ?? ref.watch(todayClockProvider);
    final strings = TodayStrings.of(context);
    final async = ref.watch(todayHomeProvider);
    // Every Highlight change republishes the Lock Screen snapshot.
    ref.listen(todayHomeProvider, (previous, next) {
      unawaited(
        ref
            .read(laserLiveActivityProvider.notifier)
            .syncSnapshot(now: _nowOverride),
      );
    });
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceMd,
              LifeOSTokens.spaceLg,
              LifeOSTokens.spaceMd,
              // Clear the floating capture button (Doc 01 §8-12 thumb zone).
              LifeOSTokens.spaceXl * 2,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: wide ? 1180 : double.infinity,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(context, strings),
                      const AmbientPrivacyKillSwitchPill(),
                      const SizedBox(height: LifeOSTokens.spaceSm),
                      ..._body(context, ref, strings, async, wide: wide),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, TodayStrings strings) {
    final theme = Theme.of(context);
    final clock = _nowOverride ?? DateTime.now();
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.greeting(clock),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: LifeOSTokens.spaceUnit / 2),
              Text(
                strings.dateLine(clock),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: strings.settingsTitle,
          child: IconButton(
            tooltip: strings.settingsTitle,
            onPressed: () => context.push('/settings'),
            icon: Icon(
              Icons.settings_outlined,
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    TodayStrings strings,
    AsyncValue<TodayHomeState> async, {
    required bool wide,
  }) {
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
            title: strings.errorTitle,
            message: strings.errorMessage,
            retryLabel: strings.retry,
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
          strings,
          triage: triage,
          nextUp: nextUp,
          pills: pills,
          wide: wide,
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
          strings,
          highlight: highlight,
          triage: triage,
          nextUp: nextUp,
          pills: pills,
          wide: wide,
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
          strings,
          highlight: highlight,
          triage: triage,
          nextUp: nextUp,
          pills: pills,
          offline: true,
          wide: wide,
        ),
      AsyncError() => [
        LifeOsSurface(
          child: ErrorStateView(
            title: strings.errorTitle,
            message: strings.errorMessage,
            retryLabel: strings.retry,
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
    TodayStrings strings, {
    required bool wide,
    HighlightDto? highlight,
    List<TriageItem> triage = const [],
    List<NextUpItem> nextUp = const [],
    List<String> pills = const [],
    bool offline = false,
  }) {
    final spiritualPill = _spiritualPill(context, ref, strings);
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
    final hero = HeroHighlightCard(
      highlight: highlight,
      now: _nowOverride,
      onPlan: () => showMorningRitual(context),
      onEnterLaserMode: _startLaser,
      onCloseDay: () => showEveningRitual(context),
    );
    final triageCard = triage.isNotEmpty || supervisorCount > 0
        ? PendingTriageBanner(
            items: triage,
            supervisorCount: supervisorCount,
            onSupervisorTap: supervisorCount > 0
                ? () => showSupervisorTriageSheet(context)
                : null,
            onTriageTap: triage.isNotEmpty
                ? () => _openFinanceTriage(context)
                : null,
          )
        : null;
    final nextUpCard = LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (allPills.isNotEmpty) ...[
            Text(
              strings.pillsTitle,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: LifeOsTheme.secondaryText(Theme.of(context).brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            MicroHabitPills(
              pills: allPills,
              prayerPills: {if (spiritualPill != null) spiritualPill},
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
    );
    final offlineBanner = offline
        ? [
            OfflineBanner(message: strings.todayOfflineNote),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ]
        : const <Widget>[];
    if (wide) {
      // Desktop two-column cockpit: focus (temporal + hero) on the left,
      // triage + support on the right. Never adds cards beyond the four.
      return [
        ...offlineBanner,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TemporalHorizonCard(),
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  hero,
                ],
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceMd),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (triageCard != null) ...[
                    triageCard,
                    const SizedBox(height: LifeOSTokens.spaceSm),
                  ],
                  nextUpCard,
                ],
              ),
            ),
          ],
        ),
      ];
    }
    return [
      ...offlineBanner,
      // Card 1 — Temporal Horizon (self-driven by the spiritual feature).
      // The screen owns the single cached-mode banner (the card must not
      // duplicate it — TASK-102's shell contract).
      const TemporalHorizonCard(),
      const SizedBox(height: LifeOSTokens.spaceSm),
      // Card 2 — the Dawn Gold hero with the single primary CTA.
      hero,
      if (triageCard != null) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        // Card 3 — collapsible triage + Supervisor proposals (one card).
        triageCard,
      ],
      const SizedBox(height: LifeOSTokens.spaceSm),
      // Card 4 — compact pills + Next Up.
      nextUpCard,
    ];
  }

  void _openFinanceTriage(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(FinanceDeepViewScreen.routePath));
    }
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
    TodayStrings strings,
  ) {
    final horizon = ref.watch(prayerHorizonProvider);
    final snapshot = switch (horizon) {
      AsyncData(value: PrayerHorizonPopulated(:final snapshot)) => snapshot,
      _ => null,
    };
    if (snapshot == null) return null;
    final currentTime = _nowOverride ?? DateTime.now();
    final entries = snapshot.clockTimes.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final next = entries
        .where((entry) => entry.value.isAfter(currentTime))
        .firstOrNull;
    if (next == null) return null;
    final name = strings.prayerName(next.key);
    final clock = bidiClock(next.value);
    return '$name · $clock';
  }
}
