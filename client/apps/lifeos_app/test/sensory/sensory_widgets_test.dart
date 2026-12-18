/// Widget and controller tests for TASK-505B sensory surfaces: nodes panel,
/// ambient privacy kill-switch, promise triage and the 3-line HUD brief.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/sensory/application/sensory_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/ambient_privacy_kill_switch_pill.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/hud_brief_card.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/post_meeting_triage_card.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/sensory_nodes_panel.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../golden_shared.dart';
import '../spiritual_relations/task401_support.dart';
import 'sensory_support.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _pump(
  WidgetTester tester,
  FakeSensoryGateway gateway,
  Widget home, {
  bool arabic = false,
  Size surface = const Size(390, 2400),
}) async {
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    goldenApp(
      variant: goldenVariants[arabic ? 2 : 0],
      overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
      home: home,
    ),
  );
}

void main() {
  group('SensoryController', () {
    test('loads dashboard and pending proposals into two buckets', () async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(),
        proposals: sampleProposals(),
      );
      final container = ProviderContainer(
        overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
      );
      addTearDown(container.dispose);

      final state = await container.read(sensoryControllerProvider.future);

      expect(gateway.dashboardFetches, 1);
      expect(gateway.proposalFetches, 1);
      expect(state.offline, isFalse);
      expect(state.owedByMe.map((p) => p.id), ['proposal-owed-1']);
      expect(state.waitingFor.map((p) => p.id), ['proposal-wait-1']);
      expect(state.pendingProposalCount, 2);
    });

    test('refresh failure keeps the last snapshot and marks offline', () async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(),
        proposals: sampleProposals(),
      );
      final container = ProviderContainer(
        overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
      );
      addTearDown(container.dispose);
      await container.read(sensoryControllerProvider.future);

      gateway.fetchError = const SensoryFailure(
        'offline',
        kind: SensoryFailureKind.offline,
      );
      await container.read(sensoryControllerProvider.notifier).refresh();

      final offline = container.read(sensoryControllerProvider).value!;
      expect(offline.offline, isTrue);
      expect(offline.dashboard.devices, hasLength(3));

      gateway.fetchError = null;
      await container.read(sensoryControllerProvider.notifier).refresh();
      final online = container.read(sensoryControllerProvider).value!;
      expect(online.offline, isFalse);
    });

    test(
      'registers, updates and resolves sanctuary statuses locally',
      () async {
        final gateway = FakeSensoryGateway(
          dashboard: streamingSensoryDashboard(),
        );
        final container = ProviderContainer(
          overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
        );
        addTearDown(container.dispose);
        await container.read(sensoryControllerProvider.future);
        final notifier = container.read(sensoryControllerProvider.notifier);

        final added = await notifier.registerDevice(
          deviceName: 'Kitchen Mic',
          modality: 'mic',
        );
        expect(gateway.registrations.single.modality, 'mic');
        var state = container.read(sensoryControllerProvider).value!;
        expect(state.dashboard.devices.map((d) => d.id), contains(added.id));

        await notifier.updateDevice(
          added.id,
          muteSchedules: [sensoryWorkHoursSchedule],
        );
        expect(gateway.updates.last.$2.muteSchedules, hasLength(1));
        state = container.read(sensoryControllerProvider).value!;
        final updated = state.dashboard.devices.firstWhere(
          (d) => d.id == added.id,
        );
        expect(updated.muteSchedules.single.label, 'Work');

        await notifier.updateDevice(added.id, status: 'paused');
        expect(gateway.updates.last.$2.status, 'paused');
        expect(gateway.updates.last.$2.muteSchedules, isNull);
        state = container.read(sensoryControllerProvider).value!;
        expect(
          state.dashboard.devices.firstWhere((d) => d.id == added.id).status,
          'paused',
        );
      },
    );

    test('pause and resume mirror backend sanctuary transitions', () async {
      final gateway = FakeSensoryGateway(
        dashboard: streamingSensoryDashboard(),
      );
      final container = ProviderContainer(
        overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
      );
      addTearDown(container.dispose);
      await container.read(sensoryControllerProvider.future);
      final notifier = container.read(sensoryControllerProvider.notifier);

      final paused = await notifier.pauseListening();
      expect(paused.listeningPaused, isTrue);
      var state = container.read(sensoryControllerProvider).value!;
      expect(state.dashboard.streaming, isFalse);
      expect(state.dashboard.preferences.listeningPaused, isTrue);
      expect(
        state.dashboard.devices.every((d) => d.status != 'listening'),
        isTrue,
      );

      await notifier.resumeListening();
      state = container.read(sensoryControllerProvider).value!;
      expect(state.dashboard.preferences.listeningPaused, isFalse);
      expect(
        state.dashboard.devices.where((d) => d.status == 'listening'),
        isNotEmpty,
      );
      expect(state.dashboard.streaming, isTrue);
    });

    test(
      'sanctuary pause resumes into sanctuary_muted, not listening',
      () async {
        final gateway = FakeSensoryGateway(
          dashboard: sampleSensoryDashboard(
            listeningPaused: true,
            devices: [sampleMicDevice(status: 'paused')],
          ),
        );
        final container = ProviderContainer(
          overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
        );
        addTearDown(container.dispose);
        await container.read(sensoryControllerProvider.future);

        await container
            .read(sensoryControllerProvider.notifier)
            .resumeListening();
        final state = container.read(sensoryControllerProvider).value!;
        expect(state.dashboard.devices.single.status, 'sanctuary_muted');
        expect(state.dashboard.streaming, isFalse);
      },
    );
  });

  group('SensoryNodesPanel', () {
    testWidgets('loading shimmer resolves into populated device cards', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(),
        proposals: sampleProposals(),
      )..fetchGate = Completer<void>();
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('sensory-nodes-loading')), findsOne);

      gateway.fetchGate!.complete();
      await _settle(tester);

      expect(find.byKey(const ValueKey('sensory-nodes-loading')), findsNothing);
      expect(find.text('Sensory Nodes'), findsOne);
      expect(find.text('Living Room Mic'), findsOne);
      expect(find.text('Smart Glasses'), findsOne);
      expect(find.text('Mac ScreenCaptureKit'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey('sensory-retention-badge')),
        findsOne,
      );
      expect(
        find.byKey(const ValueKey('sensory-status-device-mic')),
        findsOne,
      );
      expect(find.text('Sanctuary Muted — Prayer'), findsOne);
      expect(find.text('Paused'), findsOne);
      expect(find.byKey(const ValueKey('post-meeting-triage')), findsOne);
    });

    testWidgets('error state retries and offline banner shows cached nodes', (
      tester,
    ) async {
      final gateway =
          FakeSensoryGateway(
              dashboard: sampleSensoryDashboard(),
            )
            ..fetchError = const SensoryFailure(
              'down',
              kind: SensoryFailureKind.offline,
            );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);

      expect(find.byKey(const ValueKey('sensory-nodes-error')), findsOne);
      expect(find.text('Couldn’t load sensory nodes'), findsOne);

      gateway.fetchError = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.text('Living Room Mic'), findsOne);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SensoryNodesPanel)),
      );
      gateway.fetchError = const SensoryFailure(
        'down',
        kind: SensoryFailureKind.offline,
      );
      await container.read(sensoryControllerProvider.notifier).refresh();
      await tester.pump();
      expect(find.byType(OfflineBanner), findsOne);
      expect(find.text('Living Room Mic'), findsOne);
    });

    testWidgets('empty state adds a living-room mic from the CTA', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway();
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);

      expect(find.byKey(const ValueKey('sensory-nodes-empty')), findsOne);
      expect(find.text('No sensory nodes yet'), findsOne);
      await tester.tap(find.text('Add living-room mic'));
      await _settle(tester);

      expect(gateway.registrations.single.modality, 'mic');
      expect(gateway.registrations.single.deviceName, 'Living Room Mic');
      expect(find.text('Living-room mic added.'), findsOne);
      expect(find.text('Living Room Mic'), findsOne);
    });

    testWidgets('quick actions add missing glasses and Mac capture nodes', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(
          activeSanctuaryReason: null,
          devices: [sampleMicDevice()],
        ),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);

      expect(
        find.byKey(const ValueKey('sensory-add-mic')),
        findsNothing,
      );
      final glassesButton = find.byKey(
        const ValueKey('sensory-add-glasses'),
      );
      expect(glassesButton, findsOne);
      final macButton = find.byKey(
        const ValueKey('sensory-add-mac_screencapture'),
      );
      expect(macButton, findsOne);

      await tester.ensureVisible(glassesButton);
      await tester.tap(glassesButton);
      await _settle(tester);
      expect(gateway.registrations.last.modality, 'glasses');
      expect(find.text('Smart Glasses'), findsWidgets);
      expect(find.text('Smart glasses paired.'), findsOne);

      await tester.ensureVisible(macButton);
      await tester.tap(macButton);
      await _settle(tester);
      expect(gateway.registrations.last.modality, 'mac_screencapture');
      expect(find.text('Mac ScreenCaptureKit enabled.'), findsOne);
    });

    testWidgets('individual pause and resume update the node status', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(
          activeSanctuaryReason: null,
          devices: [sampleMicDevice()],
        ),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const ValueKey('sensory-pause-device-mic')));
      await _settle(tester);
      expect(gateway.updates.last.$2.status, 'paused');
      expect(find.text('Node paused.'), findsOne);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('sensory-status-device-mic')),
          matching: find.text('Paused'),
        ),
        findsOne,
      );

      await tester.tap(
        find.byKey(const ValueKey('sensory-resume-device-mic')),
      );
      await _settle(tester);
      expect(gateway.updates.last.$2.status, 'listening');
      expect(find.text('Node listening again.'), findsOne);
      expect(find.text('Listening'), findsOne);
    });

    testWidgets('Mac capture switch toggles listening through updateDevice', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(
          activeSanctuaryReason: null,
          devices: [sampleMacDevice(status: 'listening')],
        ),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);

      final toggle = find.byKey(const ValueKey('sensory-toggle-device-mac'));
      expect(toggle, findsOne);
      expect(tester.widget<Switch>(toggle).value, isTrue);

      await tester.tap(toggle);
      await _settle(tester);
      expect(gateway.updates.last.$2.status, 'paused');
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect(find.text('Node paused.'), findsOne);
    });

    testWidgets('paused banner resumes listening across nodes', (tester) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(
          listeningPaused: true,
          activeSanctuaryReason: null,
          devices: [
            sampleMicDevice(status: 'paused'),
            sampleGlassesDevice(status: 'paused'),
          ],
        ),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);

      expect(
        find.byKey(const ValueKey('sensory-listening-paused')),
        findsOne,
      );
      await tester.tap(find.text('Resume Listening'));
      await _settle(tester);
      expect(gateway.resumeCalls, 1);
      expect(find.text('Listening resumed where sanctuary allows.'), findsOne);
      expect(
        find.byKey(const ValueKey('sensory-listening-paused')),
        findsNothing,
      );
      expect(find.text('Listening'), findsNWidgets(2));
    });

    testWidgets('mute schedule sheet adds, removes and saves presets', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(
          activeSanctuaryReason: null,
          devices: [sampleMicDevice(schedules: const [])],
        ),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
      );
      await _settle(tester);
      expect(find.text('No mute schedules yet'), findsOne);

      await tester.tap(
        find.byKey(const ValueKey('sensory-edit-schedules-device-mic')),
      );
      await _settle(tester);
      expect(
        find.text('No mute windows yet — add work or sleep hours below.'),
        findsOne,
      );

      await tester.tap(
        find.byKey(const ValueKey('sensory-schedule-add-work')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('sensory-schedule-add-sleep')),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sensory-schedule-row-0')), findsOne);
      expect(find.byKey(const ValueKey('sensory-schedule-row-1')), findsOne);

      await tester.tap(
        find.byKey(const ValueKey('sensory-schedule-remove-0')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('sensory-schedule-row-1')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('sensory-schedule-row-0')), findsOne);

      await tester.tap(
        find.byKey(const ValueKey('sensory-schedule-save')),
      );
      await _settle(tester);

      final request = gateway.updates.last.$2;
      expect(request.status, isNull);
      expect(request.muteSchedules, hasLength(1));
      expect(request.muteSchedules!.single.label, 'Sleep');
      expect(request.muteSchedules!.single.startMinute, 1320);
      expect(request.muteSchedules!.single.endMinute, 360);
      expect(find.text('Mute schedules saved.'), findsOne);
    });

    testWidgets('sanctuary sleep status renders with localized Arabic copy', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: sampleSensoryDashboard(
          activeSanctuaryReason: 'sleep_hours',
          devices: [
            sampleGlassesDevice(status: 'sanctuary_muted'),
            sampleMacDevice(status: 'listening'),
          ],
        ),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: SensoryNodesPanel()),
        ),
        arabic: true,
      );
      await _settle(tester);

      expect(find.text('عُقد الاستشعار'), findsOne);
      expect(find.text('مكتوم للحماية — نوم'), findsOne);
      expect(find.text('لا نحفظ الصوت الخام'), findsOne);
      expect(tester.takeException(), isNull);
    });
  });

  group('AmbientPrivacyKillSwitchPill', () {
    testWidgets('stays hidden when no node is streaming', (tester) async {
      final gateway = FakeSensoryGateway(dashboard: sampleSensoryDashboard());
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(LifeOSTokens.spaceMd),
            child: AmbientPrivacyKillSwitchPill(),
          ),
        ),
      );
      await _settle(tester);

      expect(
        find.byKey(const ValueKey('ambient-privacy-kill-switch')),
        findsNothing,
      );
    });

    testWidgets('pause hides the pill and confirms across every node', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: streamingSensoryDashboard(),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(LifeOSTokens.spaceMd),
            child: AmbientPrivacyKillSwitchPill(),
          ),
        ),
      );
      await _settle(tester);

      expect(
        find.byKey(const ValueKey('ambient-privacy-kill-switch')),
        findsOne,
      );
      expect(find.text('Ambient listening is on'), findsOne);

      await tester.tap(find.byKey(const ValueKey('kill-switch-pause')));
      await _settle(tester);

      expect(gateway.pauseCalls, 1);
      expect(find.text('Listening paused on every node.'), findsOne);
      expect(
        find.byKey(const ValueKey('ambient-privacy-kill-switch')),
        findsNothing,
      );
    });

    testWidgets('forget last 5 minutes reports purge counts and failures', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: streamingSensoryDashboard(),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(LifeOSTokens.spaceMd),
            child: AmbientPrivacyKillSwitchPill(),
          ),
        ),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const ValueKey('kill-switch-forget')));
      await _settle(tester);
      expect(gateway.forgetCalls, 1);
      expect(
        find.text(
          'Wiped the last 5 minutes: 2 events, 1 facts, 3 transcripts.',
        ),
        findsOne,
      );

      gateway.forgetError = const SensoryFailure(
        'offline',
        kind: SensoryFailureKind.offline,
      );
      await tester.tap(find.byKey(const ValueKey('kill-switch-forget')));
      await _settle(tester);
      expect(gateway.forgetCalls, 2);
      expect(
        find.text('Couldn’t complete that step. Try again.'),
        findsOne,
      );
    });
  });

  group('PostMeetingTriageSection', () {
    testWidgets('renders both buckets and 1-tap approve removes pending row', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: emptySensoryDashboard(),
        proposals: sampleProposals(),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: PostMeetingTriageSection()),
        ),
      );
      await _settle(tester);

      expect(find.text('Post-meeting promises'), findsOne);
      expect(find.text('Owed by Me'), findsOne);
      expect(find.text('Waiting For'), findsOne);
      expect(find.text('Send the Q3 forecast to Omar'), findsOne);
      expect(find.text('Share the signed contract draft'), findsOne);
      expect(find.text('Omar Khaled'), findsOne);
      expect(find.text('Sara Adel'), findsOne);
      expect(find.text('1 promise'), findsNWidgets(2));

      await tester.tap(
        find.byKey(const ValueKey('sensory-triage-approve-proposal-owed-1')),
      );
      await _settle(tester);

      expect(gateway.approvedIds, ['proposal-owed-1']);
      expect(
        find.text('Approved — added to ClickUp with a calendar suggestion.'),
        findsOne,
      );
      expect(
        find.byKey(const ValueKey('sensory-proposal-proposal-owed-1')),
        findsNothing,
      );
      expect(find.text('Owed by Me'), findsNothing);
      expect(
        find.byKey(const ValueKey('sensory-proposal-proposal-wait-1')),
        findsOne,
      );
    });

    testWidgets('empty, loading and error states with retry', (tester) async {
      final gateway = FakeSensoryGateway()..fetchGate = Completer<void>();
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(child: PostMeetingTriageSection()),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('sensory-triage-loading')),
        findsOne,
      );

      gateway.fetchGate!.complete();
      await _settle(tester);
      expect(find.byKey(const ValueKey('sensory-triage-empty')), findsOne);
      expect(find.text('No promises waiting'), findsOne);

      await tester.pumpWidget(const SizedBox.shrink());
      final failing =
          FakeSensoryGateway(
              proposals: sampleProposals(),
            )
            ..fetchError = const SensoryFailure(
              'server',
              statusCode: 500,
            );
      await _pump(
        tester,
        failing,
        const Scaffold(
          body: SingleChildScrollView(child: PostMeetingTriageSection()),
        ),
      );
      await _settle(tester);
      expect(find.byKey(const ValueKey('sensory-triage-error')), findsOne);
      expect(find.text('Couldn’t load meeting promises'), findsOne);

      failing.fetchError = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(
        find.byKey(const ValueKey('sensory-proposal-proposal-owed-1')),
        findsOne,
      );
    });

    testWidgets('offline refresh shows cached banner above triage', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        dashboard: emptySensoryDashboard(),
        proposals: sampleProposals(),
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(
          body: SingleChildScrollView(
            child: PostMeetingTriageSection(),
          ),
        ),
      );
      await _settle(tester);
      expect(find.byType(OfflineBanner), findsNothing);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(PostMeetingTriageSection)),
      );
      gateway.fetchError = const SensoryFailure(
        'offline',
        kind: SensoryFailureKind.offline,
      );
      await container.read(sensoryControllerProvider.notifier).refresh();
      await tester.pump();
      expect(find.byType(OfflineBanner), findsOne);
      expect(
        find.byKey(const ValueKey('sensory-proposal-proposal-owed-1')),
        findsOne,
      );
    });
  });

  group('HudBriefCard and HudBriefSheet', () {
    testWidgets('sheet shows populated 3-line brief', (tester) async {
      final brief = sampleBrief();
      final gateway = FakeSensoryGateway(
        briefs: {'rel-1': brief},
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(body: HudBriefSheet(personId: 'rel-1')),
      );
      await _settle(tester);

      expect(find.byKey(const ValueKey('hud-brief-card')), findsOne);
      expect(find.text('Pre-meeting brief'), findsOne);
      expect(find.byKey(const ValueKey('hud-line-person-role')), findsOne);
      expect(
        find.byKey(const ValueKey('hud-line-last-conversation')),
        findsOne,
      );
      expect(find.byKey(const ValueKey('hud-line-open-promises')), findsOne);
      expect(find.text('Omar Khaled'), findsOne);
      expect(find.text('Close family'), findsOne);
      expect(
        find.textContaining('Agreed to review the Q3 forecast'),
        findsOne,
      );
      expect(find.textContaining('You owe: '), findsOne);
      expect(find.textContaining('Send the Q3 forecast'), findsOne);
      expect(find.textContaining('Waiting for: '), findsOne);
      expect(find.textContaining('Board deck feedback'), findsOne);
      expect(gateway.briefFetches, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sheet loading then empty state for an unknown history', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        briefs: {'rel-empty': emptyBrief()},
      )..briefGate = Completer<void>();
      await _pump(
        tester,
        gateway,
        const Scaffold(body: HudBriefSheet(personId: 'rel-empty')),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('hud-brief-loading')), findsOne);

      gateway.briefGate!.complete();
      await _settle(tester);
      expect(find.byKey(const ValueKey('hud-brief-empty')), findsOne);
      expect(find.text('Nothing to brief yet'), findsOne);
    });

    testWidgets('sheet offline and error states retry successfully', (
      tester,
    ) async {
      final gateway =
          FakeSensoryGateway(
              briefs: {'rel-1': sampleBrief()},
            )
            ..briefError = const SensoryFailure(
              'offline',
              kind: SensoryFailureKind.offline,
            );
      await _pump(
        tester,
        gateway,
        const Scaffold(body: HudBriefSheet(personId: 'rel-1')),
      );
      await _settle(tester);
      expect(find.byKey(const ValueKey('hud-brief-offline')), findsOne);
      expect(find.byType(OfflineBanner), findsOne);

      gateway.briefError = const SensoryFailure(
        'boom',
        statusCode: 500,
      );
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.byKey(const ValueKey('hud-brief-error')), findsOne);
      expect(find.text('Couldn’t load the brief'), findsOne);

      gateway.briefError = null;
      await tester.tap(find.text('Try again'));
      await _settle(tester);
      expect(find.byKey(const ValueKey('hud-brief-card')), findsOne);
      expect(find.text('Omar Khaled'), findsOne);
    });

    testWidgets('Arabic sheet mirrors RTL copy without overflow', (
      tester,
    ) async {
      final gateway = FakeSensoryGateway(
        briefs: {'rel-1': sampleBrief()},
      );
      await _pump(
        tester,
        gateway,
        const Scaffold(body: HudBriefSheet(personId: 'rel-1')),
        arabic: true,
      );
      await _settle(tester);

      expect(find.text('موجز ما قبل الاجتماع'), findsOne);
      expect(find.text('العائلة القريبة'), findsOne);
      expect(find.text('الشخص والدور'), findsOne);
      expect(find.text('آخر حديث'), findsOne);
      expect(find.text('الوعود المفتوحة'), findsOne);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Deen relations Brief action opens the HUD brief sheet', (
    tester,
  ) async {
    final gateway = FakeSensoryGateway(
      briefs: {'rel-1': sampleBrief()},
    );
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      goldenApp(
        variant: goldenVariants[0],
        overrides: [
          deenRelationsControllerProvider.overrideWith(
            () => FixedDeenRelationsController(samplePopulated()),
          ),
          sensoryGatewayProvider.overrideWithValue(gateway),
        ],
        home: const DeenRelationsScreen(),
      ),
    );
    await _settle(tester);

    final briefButton = find.byKey(const ValueKey('relative-brief-rel-1'));
    await tester.ensureVisible(briefButton);
    await tester.pump();
    await tester.tap(briefButton);
    await _settle(tester);

    expect(find.byKey(const ValueKey('hud-brief-card')), findsOne);
    expect(find.text('Omar Khaled'), findsOne);
    expect(tester.takeException(), isNull);
  });
}
