@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

void main() {
  setUpAll(loadAppFonts);

  final now = DateTime.utc(2026, 12, 15, 8, 14);

  final context = DriftContext(
    highlightIncomplete: true,
    highlightTitle: 'Ship cross-device laser sync',
    antiVisionExcerpt:
        'A doomed Tuesday six years from now: endless feeds, shipped nothing, '
        'family calls missed.',
    driftMinutes: 12,
    domain: 'youtube.com',
    highlightScheduledEnd: now.add(const Duration(minutes: 20)),
  );

  final scenes = <String, ({DriftBannerPhase phase, DriftContext? context})>{
    'drift_banner_populated': (
      phase: DriftBannerPhase.populated,
      context: context,
    ),
    'drift_banner_loading': (
      phase: DriftBannerPhase.loading,
      context: null,
    ),
    'drift_banner_empty': (
      phase: DriftBannerPhase.empty,
      context: null,
    ),
    'drift_banner_offline': (
      phase: DriftBannerPhase.offline,
      context: context,
    ),
    'drift_banner_error': (
      phase: DriftBannerPhase.error,
      context: null,
    ),
  };

  for (final entry in scenes.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant, surface: const Size(420, 460));
        final dark = variant.brightness == Brightness.dark;
        await tester.pumpWidget(
          goldenApp(
            variant: variant,
            home: Scaffold(
              backgroundColor: dark
                  ? LifeOSTokens.surfacesCanvasDark
                  : LifeOSTokens.surfacesCanvasLight,
              body: Center(
                child: DriftBannerView(
                  phase: entry.value.phase,
                  driftContext: entry.value.context,
                  clock: () => now,
                  onResume: () {},
                  onPrimaryAction: () {},
                  onReturnToFocus: () {},
                  onDismiss: () {},
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        if (entry.value.phase != DriftBannerPhase.loading) {
          await tester.pumpAndSettle();
        }
        await expectLater(
          find.byType(DriftBannerView),
          matchesGoldenFile('goldens/${entry.key}_${variant.name}.png'),
        );
      });
    }
  }
}
