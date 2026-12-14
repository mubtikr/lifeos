@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/main.dart';

import 'golden_shared.dart';

/// Signed-in stub so the Today goldens render the shell, not the auth gate.
class _SignedInAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

void main() {
  setUpAll(loadAppFonts);

  for (final variant in goldenVariants) {
    testWidgets('golden today_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_SignedInAuthController.new),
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
