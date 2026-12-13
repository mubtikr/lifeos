@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/main.dart';
import 'package:material_ui/material_ui.dart';

/// Signed-in stub so the Today goldens render the shell, not the auth gate.
class _SignedInAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

typedef _Variant = ({
  String name,
  Brightness brightness,
  Locale locale,
  double textScale,
});

/// Three mandatory variants (Doc 01 §8-16) at the base 1.0× scale and again at
/// 1.3× Dynamic Type (Doc 01 §8-15). A RenderFlex overflow throws inside
/// [testWidgets], so a green run proves zero overflow at 1.3× (AC-1).
const _variants = <_Variant>[
  (
    name: 'today_dark_en',
    brightness: Brightness.dark,
    locale: Locale('en'),
    textScale: 1,
  ),
  (
    name: 'today_light_en',
    brightness: Brightness.light,
    locale: Locale('en'),
    textScale: 1,
  ),
  (
    name: 'today_dark_rtl_ar',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1,
  ),
  (
    name: 'today_dark_en_t13',
    brightness: Brightness.dark,
    locale: Locale('en'),
    textScale: 1.3,
  ),
  (
    name: 'today_light_en_t13',
    brightness: Brightness.light,
    locale: Locale('en'),
    textScale: 1.3,
  ),
  (
    name: 'today_dark_rtl_ar_t13',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1.3,
  ),
];

void main() {
  for (final variant in _variants) {
    testWidgets('golden ${variant.name}', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = variant.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
        matchesGoldenFile('goldens/${variant.name}.png'),
      );
    });
  }
}
