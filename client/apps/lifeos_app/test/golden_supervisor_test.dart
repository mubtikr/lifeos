@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/supervisor_proposal_card.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/presentation/widgets/supervisor_triage_sheet.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'supervisor_support.dart';
import 'war_room_support.dart';

/// The sheet anchored at the bottom like a real modal sheet over the app bg.
Widget _sheetHome() => const Scaffold(
  body: Align(
    alignment: AlignmentDirectional.bottomCenter,
    child: SupervisorTriageSheet(),
  ),
);

/// One dedicated Proposal Card rendering bound to a pending proposal, in a
/// scroll view so the card hugs its content like it does in the chat list.
Widget _proposalCardHome() => const Scaffold(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: SupervisorProposalCard(
          card: SupervisorProposalCardView(
            title: 'Shift deep work',
            summary: 'Move the 9:00 block to 10:00 on Tuesday.',
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadAppFonts);

  SupervisorProposalsState stateFor(String scene) => switch (scene) {
    'sheet_empty' => const SupervisorProposalsEmpty(),
    'sheet_populated' => samplePopulated(),
    'sheet_rebalance' => samplePopulated(
      proposals: [
        sampleSecondProposal(),
        sampleProposal(
          id: 'rebalance-proposal-1',
          start: DateTime(2026, 12, 18, 16, 15),
          end: DateTime(2026, 12, 18, 17, 15),
        ),
      ],
      rebalancePlan: sampleRebalancePlan(),
    ),
    'sheet_offline' => samplePopulated(offline: true),
    'sheet_error' => const SupervisorProposalsError(),
    'proposal_card' => samplePopulated(
      proposals: [
        sampleProposal(
          id: 'coach-proposal-1',
          title: 'Shift deep work',
          sourceModule: 'ai_coach',
          start: DateTime(2026, 12, 17, 10),
          end: DateTime(2026, 12, 17, 11),
          rationale: null,
          cognitiveProfile: 'deep_creative',
        ),
      ],
    ),
    _ => samplePopulated(),
  };

  for (final scene in [
    'sheet_loading',
    'sheet_empty',
    'sheet_populated',
    'sheet_rebalance',
    'sheet_offline',
    'sheet_error',
    'proposal_card',
    'war_room_queue',
  ]) {
    for (final variant in goldenVariants) {
      testWidgets('golden supervisor_${scene}_${variant.name}', (tester) async {
        final isWarRoom = scene == 'war_room_queue';
        // The 320px inspector stacks the queue inside the Proposals tab; a
        // taller surface keeps both proposals and the rebalance action inside
        // the golden frame.
        final surface = scene == 'war_room_queue'
            ? const Size(WarRoomLayout.goldenWidth, 1200)
            : const Size(390, 844);
        applyVariant(tester, variant, surface: surface);
        final overrides = <Object>[
          if (isWarRoom)
            platformCapabilitiesProvider.overrideWithValue(
              const PlatformCapabilities(platform: TargetPlatform.macOS),
            ),
          if (isWarRoom)
            warRoomControllerProvider.overrideWith(
              () => FixedWarRoomController(
                warRoomPopulated(
                  section: WarRoomSection.today,
                  inspectorTab: WarRoomInspectorTab.proposals,
                ),
              ),
            ),
          supervisorProposalsProvider.overrideWith(
            () => scene == 'sheet_loading'
                ? PendingSupervisorProposals()
                : FixedSupervisorProposals(
                    isWarRoom ? warRoomSupervisor() : stateFor(scene),
                  ),
          ),
        ];
        final home = switch (scene) {
          'war_room_queue' => const WarRoomScreen(),
          'proposal_card' => _proposalCardHome(),
          _ => _sheetHome(),
        };
        await tester.pumpWidget(
          goldenApp(variant: variant, overrides: overrides, home: home),
        );
        if (scene == 'sheet_loading') {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
        } else {
          await tester.pumpAndSettle();
        }
        final finder = switch (scene) {
          'war_room_queue' => find.byType(WarRoomScreen),
          'proposal_card' => find.byType(SupervisorProposalCard),
          _ => find.byType(SupervisorTriageSheet),
        };
        await expectLater(
          finder,
          matchesGoldenFile('goldens/supervisor_${scene}_${variant.name}.png'),
        );
      });
    }
  }
}
