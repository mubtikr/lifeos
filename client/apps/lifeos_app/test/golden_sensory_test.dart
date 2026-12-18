@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/ambient_privacy_kill_switch_pill.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/hud_brief_card.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/post_meeting_triage_card.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/sensory_nodes_panel.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'sensory/sensory_support.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Widget _padded(Widget child) => Scaffold(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: child,
    ),
  ),
);

Widget _sheet(Widget child) => Scaffold(
  body: Align(
    alignment: AlignmentDirectional.bottomCenter,
    child: SizedBox(width: 390, child: child),
  ),
);

void main() {
  setUpAll(loadAppFonts);

  Future<void> expectNodes(
    WidgetTester tester,
    GoldenVariant variant, {
    required String scene,
    required FakeSensoryGateway gateway,
    required Size surface,
  }) async {
    applyVariant(tester, variant, surface: surface);
    await tester.pumpWidget(
      goldenApp(
        variant: variant,
        overrides: [sensoryGatewayProvider.overrideWithValue(gateway)],
        home: _padded(const SensoryNodesPanel()),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/sensory_${scene}_${variant.name}.png'),
    );
  }

  for (final variant in goldenVariants) {
    testWidgets('golden sensory_nodes_panel_populated_${variant.name}', (
      tester,
    ) async {
      await expectNodes(
        tester,
        variant,
        scene: 'nodes_panel_populated',
        gateway: FakeSensoryGateway(
          dashboard: sampleSensoryDashboard(),
          proposals: sampleProposals(),
        ),
        surface: const Size(390, 3000),
      );
    });

    testWidgets('golden sensory_nodes_panel_empty_${variant.name}', (
      tester,
    ) async {
      await expectNodes(
        tester,
        variant,
        scene: 'nodes_panel_empty',
        gateway: FakeSensoryGateway(),
        surface: const Size(390, 1200),
      );
    });

    testWidgets('golden sensory_nodes_panel_error_${variant.name}', (
      tester,
    ) async {
      await expectNodes(
        tester,
        variant,
        scene: 'nodes_panel_error',
        gateway: FakeSensoryGateway()
          ..fetchError = const SensoryFailure(
            'offline',
            kind: SensoryFailureKind.offline,
          ),
        surface: const Size(390, 560),
      );
    });

    testWidgets('golden sensory_privacy_kill_switch_${variant.name}', (
      tester,
    ) async {
      applyVariant(tester, variant, surface: const Size(390, 380));
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway(dashboard: streamingSensoryDashboard()),
            ),
          ],
          home: _padded(const AmbientPrivacyKillSwitchPill()),
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/sensory_privacy_kill_switch_${variant.name}.png',
        ),
      );
    });

    testWidgets('golden sensory_triage_card_${variant.name}', (tester) async {
      applyVariant(tester, variant, surface: const Size(390, 1080));
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway(
                dashboard: emptySensoryDashboard(),
                proposals: sampleProposals(),
              ),
            ),
          ],
          home: _padded(const PostMeetingTriageSection()),
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/sensory_triage_card_${variant.name}.png'),
      );
    });

    testWidgets('golden sensory_hud_brief_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway(briefs: {'rel-1': sampleBrief()}),
            ),
          ],
          home: _sheet(const HudBriefSheet(personId: 'rel-1')),
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(HudBriefSheet),
        matchesGoldenFile('goldens/sensory_hud_brief_${variant.name}.png'),
      );
    });

    testWidgets('golden sensory_mute_schedules_${variant.name}', (
      tester,
    ) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        goldenApp(
          variant: variant,
          overrides: [
            sensoryGatewayProvider.overrideWithValue(FakeSensoryGateway()),
          ],
          home: _sheet(
            SensoryMuteScheduleSheet(
              device: sampleMicDevice(
                schedules: [
                  sensoryWorkHoursSchedule,
                  sensorySleepHoursSchedule,
                ],
              ),
            ),
          ),
        ),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(SensoryMuteScheduleSheet),
        matchesGoldenFile(
          'goldens/sensory_mute_schedules_${variant.name}.png',
        ),
      );
    });
  }
}
