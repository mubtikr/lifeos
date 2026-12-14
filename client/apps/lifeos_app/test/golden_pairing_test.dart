@Tags(['golden'])
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/domain/pairing_qr.dart';
import 'package:lifeos_app/features/auth/presentation/mac_pairing_signin_screen.dart';
import 'package:lifeos_app/features/auth/presentation/scanner_screen.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/pairing_confirm_sheet.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

class _StubAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedOut();

  @override
  Future<PairRequestOutcome> startPairRequest({
    required String deviceName,
    required String attestationSecret,
  }) async => PairRequestStarted(
    PairRequestResponse(
      sessionId: 'sid-1',
      code: '482913',
      expiresIn: 90,
      deviceName: 'MacBook Pro',
    ),
  );
}

class _PendingRealtime implements PairingRealtime {
  @override
  Future<PairingCompletion> waitForCompletion({
    required String sessionId,
    required String attestationSecret,
    Duration timeout = const Duration(seconds: 20),
  }) => Completer<PairingCompletion>().future;
}

class _FixedIdentity implements DeviceIdentity {
  const _FixedIdentity(this.name);
  final String name;

  @override
  Future<String> deviceName() async => name;
}

void main() {
  setUpAll(loadAppFonts);

  Future<void> match(WidgetTester tester, String key, GoldenVariant variant) =>
      expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${key}_${variant.name}.png'),
      );

  for (final variant in goldenVariants) {
    testWidgets('golden mac_pairing_qr_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        goldenApp(
          home: MacPairingSignInScreen(
            now: () => DateTime.utc(2026, 12, 14, 12),
          ),
          variant: variant,
          overrides: [
            authControllerProvider.overrideWith(_StubAuthController.new),
            pairingRealtimeProvider.overrideWithValue(_PendingRealtime()),
            deviceIdentityProvider.overrideWithValue(
              const _FixedIdentity('MacBook Pro'),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      await match(tester, 'mac_pairing_qr', variant);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('golden scanner_permission_denied_${variant.name}', (
      tester,
    ) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        goldenApp(
          home: ScannerScreen(
            permissionChecker: () async => CameraAccess.denied,
          ),
          variant: variant,
          overrides: [
            authControllerProvider.overrideWith(_StubAuthController.new),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      await match(tester, 'scanner_permission_denied', variant);
    });

    testWidgets('golden scanner_invalid_code_${variant.name}', (tester) async {
      applyVariant(tester, variant);
      final expired = PairingQrPayload.encode(
        baseUrl: lifeosApiBaseUrl,
        sessionId: 'sid-1',
        code: '482913',
        expiresAt: DateTime.utc(2026, 12, 14, 11),
        deviceName: 'MacBook Pro',
      );
      await tester.pumpWidget(
        goldenApp(
          home: ScannerScreen(
            permissionChecker: () async => CameraAccess.granted,
            scannerBuilder: (context, onDetect) => TextButton(
              onPressed: () => onDetect(expired),
              child: const Text('scan'),
            ),
          ),
          variant: variant,
          overrides: [
            authControllerProvider.overrideWith(_StubAuthController.new),
            deviceIdentityProvider.overrideWithValue(
              const _FixedIdentity("Hesham's iPhone"),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('scan'));
      await tester.pump();
      await match(tester, 'scanner_invalid_code', variant);
    });

    testWidgets('golden pairing_confirm_sheet_${variant.name}', (
      tester,
    ) async {
      applyVariant(tester, variant);
      await tester.pumpWidget(
        goldenApp(
          home: Scaffold(
            body: Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: PairingConfirmSheet(
                deviceName: 'MacBook Pro',
                accountEmail: 'founder@lifeos.app',
                onConfirm: () {},
                onCancel: () {},
              ),
            ),
          ),
          variant: variant,
        ),
      );
      await tester.pump();
      await match(tester, 'pairing_confirm_sheet', variant);
    });
  }
}
