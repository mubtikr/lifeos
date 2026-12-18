@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'golden_shared.dart';
import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

/// Signed-in stub so the Today goldens render the shell, not the auth gate.
class _SignedInAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    // The Today shell's horizon card reads the persisted city preference;
    // an unanswered channel would leave its shimmer running forever.
    SharedPreferences.setMockInitialValues({});
  });

  for (final variant in goldenVariants) {
    testWidgets('golden today_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sensoryGatewayProvider.overrideWithValue(
              FakeSensoryGateway.empty(),
            ),
            todayClockProvider.overrideWithValue(DateTime(2026, 12, 18, 9)),
            authControllerProvider.overrideWith(_SignedInAuthController.new),
            todayHomeProvider.overrideWith(
              () => FakeTodayHome(samplePopulatedDay()),
            ),
            regimenStackControllerProvider.overrideWith(
              () => FixedRegimenStackController(emptyRegimenState()),
            ),
            supervisorProposalsProvider.overrideWith(
              () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
            ),
          ],
          child: LifeOsApp(
            brightness: variant.brightness,
            locale: variant.locale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(LifeOsApp),
        matchesGoldenFile('goldens/today_${variant.name}.png'),
      );
    });
  }
}
