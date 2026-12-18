@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/pulse/presentation/pulse_hub_screen.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

Future<void> _pumpPulse(
  WidgetTester tester,
  GoldenVariant variant, {
  required Size surface,
  TargetPlatform? platform,
}) async {
  applyVariant(tester, variant, surface: surface);
  await tester.pumpWidget(
    goldenApp(
      variant: variant,
      overrides: [
        sensoryGatewayProvider.overrideWithValue(
          FakeSensoryGateway.empty(),
        ),
        if (platform != null)
          platformCapabilitiesProvider.overrideWithValue(
            PlatformCapabilities(platform: platform),
          ),
        todayHomeProvider.overrideWith(
          () => FakeTodayHome(samplePopulatedDay()),
        ),
        prayerHorizonProvider.overrideWith(FixedHorizon.new),
        filmstripProvider.overrideWith(
          () => FakeFilmstrip(const FilmstripEmpty()),
        ),
        regimenStackControllerProvider.overrideWith(
          () => FixedRegimenStackController(emptyRegimenState()),
        ),
        supervisorProposalsProvider.overrideWith(
          () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
        ),
      ],
      home: const TodayNavShell(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(find.byIcon(Icons.grid_view_outlined));
  await tester.pumpAndSettle();
  expect(find.byType(PulseHubScreen), findsOneWidget);
}

void main() {
  setUpAll(loadAppFonts);

  for (final variant in goldenVariants) {
    testWidgets('golden pulse_hub_${variant.name}', (tester) async {
      await _pumpPulse(tester, variant, surface: const Size(390, 844));
      await expectLater(
        find.byType(TodayNavShell),
        matchesGoldenFile('goldens/pulse_hub_${variant.name}.png'),
      );
    });

    testWidgets('golden pulse_hub_desktop_${variant.name}', (tester) async {
      await _pumpPulse(
        tester,
        variant,
        surface: const Size(1280, 900),
        platform: TargetPlatform.macOS,
      );
      expect(
        find.text(
          variant.locale.languageCode == 'ar'
              ? 'غرفة الاستراتيجية'
              : 'Strategy War Room',
        ),
        findsOneWidget,
      );
      await expectLater(
        find.byType(TodayNavShell),
        matchesGoldenFile('goldens/pulse_hub_desktop_${variant.name}.png'),
      );
    });
  }
}
