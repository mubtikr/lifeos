@Tags(['golden'])
library;

import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/login_screen.dart';
import 'package:lifeos_app/features/auth/presentation/pairing_sheet.dart';
import 'package:lifeos_app/features/auth/presentation/reset_password_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

/// Auth controller stub with a fixed state (no Keychain in golden runs).
/// The failure overrides exist for the error-state goldens: sign-in returns a
/// credential mismatch, sign-up returns the server's own reason.
class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedOut();

  @override
  Future<AuthFailure?> login(String email, String password) async =>
      const WrongCredentials();

  @override
  Future<AuthFailure?> signUp(String email, String password) async =>
      const ServerRejected('password must be 8 to 128 characters');

  @override
  Future<PairStartResponse?> startPairing() async =>
      PairStartResponse(code: '482913', expiresIn: 600);
}

void main() {
  setUpAll(loadAppFonts);

  final screens = <String, Widget>{
    'login': const LoginScreen(),
    'reset': const ResetPasswordScreen(),
    'pairing': const PairingSheet(),
  };

  for (final entry in screens.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        await tester.pumpWidget(
          goldenApp(
            home: entry.value,
            variant: variant,
            overrides: [
              authControllerProvider.overrideWith(_StubAuthController.new),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${entry.key}_${variant.name}.png'),
        );
      });
    }
  }

  // Error states (TASK-007): one golden per failure mode, driven the way a
  // person would (fill the form, submit), so the copy under review is the copy
  // the app actually renders — now without the redundant Retry control
  // (TASK-009 edit 10).
  final errorScreens = <String, Widget>{
    'login_signin_error': const LoginScreen(),
    'login_signup_error': const LoginScreen(),
  };
  final errorDrives = <String, Future<void> Function(WidgetTester)>{
    'login_signin_error': _driveSignInFailure,
    'login_signup_error': _driveSignUpFailure,
  };

  for (final entry in errorScreens.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        await tester.pumpWidget(
          goldenApp(
            home: entry.value,
            variant: variant,
            overrides: [
              authControllerProvider.overrideWith(_StubAuthController.new),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await errorDrives[entry.key]!(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${entry.key}_${variant.name}.png'),
        );
      });
    }
  }
}

Future<void> _driveSignInFailure(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'founder@lifeos.app',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
  await tester.tap(find.byType(LifeOsButton));
  await tester.pumpAndSettle();
}

Future<void> _driveSignUpFailure(WidgetTester tester) async {
  await tester.tap(find.byType(LifeOsTextButton).first);
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'founder@lifeos.app',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'valid-password');
  await tester.tap(find.byType(LifeOsButton));
  await tester.pumpAndSettle();
}
