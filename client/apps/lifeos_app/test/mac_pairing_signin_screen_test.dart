import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/mac_pairing_signin_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'golden_shared.dart';

class _StubAuthController extends AuthController {
  _StubAuthController(this.outcomes);

  final List<PairRequestOutcome> outcomes;
  int startCalls = 0;
  final List<PairingCompletion> accepted = [];

  @override
  Future<AuthState> build() async => const AuthSignedOut();

  @override
  Future<PairRequestOutcome> startPairRequest({
    required String deviceName,
    required String attestationSecret,
  }) async {
    final outcome =
        outcomes[startCalls < outcomes.length
            ? startCalls
            : outcomes.length - 1];
    startCalls += 1;
    return outcome;
  }

  @override
  Future<void> acceptPairing(PairingCompletion completion) async {
    accepted.add(completion);
  }
}

class _FakeRealtime implements PairingRealtime {
  final completer = Completer<PairingCompletion>();
  int calls = 0;

  @override
  Future<PairingCompletion> waitForCompletion({
    required String sessionId,
    required String attestationSecret,
    Duration timeout = const Duration(seconds: 20),
  }) {
    calls += 1;
    return completer.future;
  }
}

class _FixedIdentity implements DeviceIdentity {
  const _FixedIdentity(this.name);
  final String name;

  @override
  Future<String> deviceName() async => name;
}

PairRequestStarted _started() => PairRequestStarted(
  PairRequestResponse(
    sessionId: 'sid-1',
    code: '482913',
    expiresIn: 90,
    deviceName: 'MacBook Pro',
  ),
);

Future<void> _pumpScreen(
  WidgetTester tester, {
  required _StubAuthController auth,
  _FakeRealtime? realtime,
}) async {
  await tester.pumpWidget(
    goldenApp(
      home: MacPairingSignInScreen(
        now: () => DateTime.utc(2026, 12, 14, 12),
      ),
      variant: goldenVariants.first,
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        pairingRealtimeProvider.overrideWithValue(realtime ?? _FakeRealtime()),
        deviceIdentityProvider.overrideWithValue(
          const _FixedIdentity('MacBook Pro'),
        ),
      ],
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('shows the QR, digits and countdown; New code regenerates', (
    tester,
  ) async {
    final auth = _StubAuthController([_started()]);
    await _pumpScreen(tester, auth: auth);

    expect(find.text('Sign in with your iPhone'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('482 913'), findsOneWidget);
    expect(find.text('Expires in 90s'), findsOneWidget);
    // AC8: the Mac sign-in screen shows no scan/camera affordance — the only
    // primary action is "New code".
    expect(find.byType(LifeOsButton), findsOneWidget);
    expect(find.text('New code'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
    expect(find.byIcon(Icons.camera_alt_outlined), findsNothing);

    await tester.tap(find.byType(LifeOsButton));
    await tester.pump();
    await tester.pump();
    expect(auth.startCalls, 2);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('countdown expiry shows the 1-tap regenerate state', (
    tester,
  ) async {
    final auth = _StubAuthController([_started()]);
    await _pumpScreen(tester, auth: auth);

    await tester.pump(const Duration(seconds: 91));
    expect(
      find.text('This code expired. Tap New code to show a fresh one.'),
      findsOneWidget,
    );
    expect(find.text('New code'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('completion shows Connected to <phone> then signs the Mac in', (
    tester,
  ) async {
    final auth = _StubAuthController([_started()]);
    final realtime = _FakeRealtime();
    await _pumpScreen(tester, auth: auth, realtime: realtime);
    expect(realtime.calls, 1);

    realtime.completer.complete(
      const PairingCompletion(
        deviceId: 'mac-1',
        deviceName: 'MacBook Pro',
        phoneDeviceName: "Hesham's iPhone",
        accessToken: 'mac-access',
        refreshToken: 'mac-refresh',
        expiresIn: 900,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text("Connected to Hesham's iPhone"), findsOneWidget);
    expect(auth.accepted, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(auth.accepted, hasLength(1));
    expect(auth.accepted.first.accessToken, 'mac-access');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('offline and error states offer 1-tap retry', (tester) async {
    final auth = _StubAuthController([
      const PairRequestOffline(),
      const PairRequestFailed(),
      _started(),
    ]);
    await _pumpScreen(tester, auth: auth);

    expect(
      find.textContaining('No connection. The code refreshes automatically'),
      findsOneWidget,
    );

    await tester.tap(find.byType(LifeOsButton));
    await tester.pump();
    await tester.pump();
    expect(find.text("We couldn't start pairing."), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(auth.startCalls, 3);

    await tester.pumpWidget(const SizedBox());
  });
}
