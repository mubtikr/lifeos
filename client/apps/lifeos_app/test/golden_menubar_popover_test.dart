@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/macos_menubar/application/menubar_controller.dart';
import 'package:lifeos_app/features/macos_menubar/domain/focus_breakdown.dart';
import 'package:lifeos_app/features/macos_menubar/domain/menubar_layout.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/macos_menubar_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

class _FakeController extends MenubarController {
  _FakeController(this.value);

  final MenubarState value;

  @override
  Future<MenubarState> build() async => value;
}

class _PendingController extends MenubarController {
  @override
  Future<MenubarState> build() => Completer<MenubarState>().future;
}

const _summary = MenubarSummary(
  breakdown: FocusBreakdown(
    deepWorkSec: 42 * 60,
    workMaintenanceSec: 18 * 60,
    driftSec: 7 * 60,
    otherSec: 0,
    totalSec: 67 * 60,
  ),
  highlight: HighlightBrief(
    title: 'Ship Shelvo Auth',
    status: 'locked',
    category: 'satisfaction',
  ),
);

MenubarState _stateFor(String scene) => switch (scene) {
  'empty' => const MenubarEmpty(),
  'populated_laser' => const MenubarPopulated(
    summary: _summary,
    laserActive: true,
    elapsedMinutes: 42,
  ),
  'populated_normal' => const MenubarPopulated(
    summary: MenubarSummary(
      breakdown: FocusBreakdown(
        deepWorkSec: 25 * 60,
        workMaintenanceSec: 40 * 60,
        driftSec: 5 * 60,
        otherSec: 0,
        totalSec: 70 * 60,
      ),
      highlight: HighlightBrief(
        title: 'Ship Shelvo Auth',
        status: 'locked',
        category: 'satisfaction',
      ),
    ),
    laserActive: false,
  ),
  'offline' => const MenubarOffline(pendingSessions: 10),
  'error' => const MenubarError(),
  _ => const MenubarError(),
};

void main() {
  setUpAll(loadAppFonts);

  const popoverSize = Size(
    MenubarLayout.popoverWidth,
    MenubarLayout.popoverHeight,
  );
  const scenes = [
    'loading',
    'empty',
    'populated_laser',
    'populated_normal',
    'offline',
    'error',
  ];

  for (final scene in scenes) {
    for (final variant in goldenVariants) {
      testWidgets('golden menubar_${scene}_${variant.name}', (tester) async {
        applyVariant(tester, variant, surface: popoverSize);
        final override = scene == 'loading'
            ? menubarControllerProvider.overrideWith(_PendingController.new)
            : menubarControllerProvider.overrideWith(
                () => _FakeController(_stateFor(scene)),
              );
        await tester.pumpWidget(
          goldenApp(
            variant: variant,
            overrides: [override],
            home: const MacOsMenubarScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        if (scene != 'loading') {
          await tester.pumpAndSettle();
        }
        await expectLater(
          find.byType(MacOsMenubarScreen),
          matchesGoldenFile('goldens/menubar_${scene}_${variant.name}.png'),
        );
      });
    }
  }
}
