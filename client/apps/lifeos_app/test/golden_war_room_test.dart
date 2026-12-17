@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_min_width_notice.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'supervisor_support.dart';
import 'war_room_support.dart';

WarRoomState _stateFor(String scene) => switch (scene) {
  'populated_week' => warRoomPopulated(),
  'populated_day' => warRoomPopulated(section: WarRoomSection.today),
  'palette_open' => warRoomPopulated(paletteOpen: true),
  'memory_timeline' => warRoomPopulated(section: WarRoomSection.memoryTimeline),
  'clickup_workspaces' => warRoomPopulated(
    section: WarRoomSection.clickupWorkspaces,
  ),
  'empty' => const WarRoomEmpty(),
  'error' => const WarRoomError(),
  'offline' => warRoomPopulated(offline: true),
  'min_width' => warRoomPopulated(),
  _ => warRoomPopulated(),
};

void main() {
  setUpAll(loadAppFonts);

  const scenes = [
    'loading',
    'populated_week',
    'populated_day',
    'palette_open',
    'memory_timeline',
    'clickup_workspaces',
    'empty',
    'error',
    'offline',
    'min_width',
  ];

  for (final scene in scenes) {
    for (final variant in goldenVariants) {
      testWidgets('golden war_room_${scene}_${variant.name}', (tester) async {
        final surface = scene == 'min_width'
            ? const Size(900, 900)
            : const Size(
                WarRoomLayout.goldenWidth,
                WarRoomLayout.goldenHeight,
              );
        applyVariant(tester, variant, surface: surface);
        final override = scene == 'loading'
            ? warRoomControllerProvider.overrideWith(
                PendingWarRoomController.new,
              )
            : warRoomControllerProvider.overrideWith(
                () => FixedWarRoomController(_stateFor(scene)),
              );
        await tester.pumpWidget(
          goldenApp(
            variant: variant,
            overrides: [
              override,
              supervisorProposalsProvider.overrideWith(
                () => FixedSupervisorProposals(warRoomSupervisor()),
              ),
            ],
            home: const WarRoomScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        if (scene != 'loading') {
          await tester.pumpAndSettle();
        }
        final finder = scene == 'min_width'
            ? find.byType(WarRoomMinWidthNotice)
            : find.byType(WarRoomScreen);
        await expectLater(
          finder,
          matchesGoldenFile('goldens/war_room_${scene}_${variant.name}.png'),
        );
      });
    }
  }
}
