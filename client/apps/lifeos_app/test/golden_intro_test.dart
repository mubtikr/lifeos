@Tags(['golden'])
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/first_run_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'golden_shared.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedOut();
}

class _NoBiometrics extends LocalAuthGate {
  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakeGateway implements AccountGateway {
  @override
  Future<void> deleteAccount() async {}

  @override
  Future<Object?> exportAllData() async => {'ok': true};
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(loadAppFonts);

  for (final variant in goldenVariants) {
    testWidgets('golden intro_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      final db = LifeOsDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        goldenApp(
          home: const FirstRunScreen(),
          variant: variant,
          overrides: [
            authControllerProvider.overrideWith(_StubAuthController.new),
            lifeOsDatabaseProvider.overrideWith((ref) async => db),
            localAuthGateProvider.overrideWithValue(_NoBiometrics()),
            accountGatewayProvider.overrideWithValue(_FakeGateway()),
          ],
        ),
      );
      await tester.pumpAndSettle();
      // The brand mark is a real bundled asset: decode it before snapshotting.
      await precacheGoldenImages(
        tester,
        const ['assets/brand/lifeos_mark.png'],
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/intro_${variant.name}.png'),
      );
    });
  }
}
