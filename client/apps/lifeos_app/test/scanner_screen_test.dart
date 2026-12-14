import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/domain/pairing_qr.dart';
import 'package:lifeos_app/features/auth/presentation/scanner_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

class _StubAuthController extends AuthController {
  _StubAuthController(this.failure);

  /// Null means confirm succeeds.
  final AuthFailure? failure;
  final List<Map<String, String>> confirmCalls = [];

  @override
  Future<AuthState> build() async => const AuthSignedIn();

  @override
  Future<AuthFailure?> confirmPairing({
    required String sessionId,
    required String code,
    required String platform,
    required String deviceName,
  }) async {
    confirmCalls.add({
      'sessionId': sessionId,
      'code': code,
      'platform': platform,
      'deviceName': deviceName,
    });
    return failure;
  }
}

class _FakeSessionGateway extends SessionGateway {
  _FakeSessionGateway(this.email) : super(Dio());

  final String? email;

  @override
  Future<String?> accountEmail() async => email;
}

class _FixedIdentity implements DeviceIdentity {
  const _FixedIdentity(this.name);
  final String name;

  @override
  Future<String> deviceName() async => name;
}

String _payload({
  String baseUrl = lifeosApiBaseUrl,
  DateTime? expiresAt,
  String deviceName = 'MacBook Pro',
}) => PairingQrPayload.encode(
  baseUrl: baseUrl,
  sessionId: 'sid-1',
  code: '482913',
  expiresAt:
      expiresAt ?? DateTime.now().toUtc().add(const Duration(seconds: 90)),
  deviceName: deviceName,
);

QrScannerBuilder _scannerWith(String raw) =>
    (context, onDetect) => TextButton(
      onPressed: () => onDetect(raw),
      child: const Text('scan'),
    );

Future<void> _pumpScanner(
  WidgetTester tester, {
  required _StubAuthController auth,
  required String raw,
  CameraAccess access = CameraAccess.granted,
  QrScannerBuilder? scannerBuilder,
  SessionGateway? sessionGateway,
}) async {
  await tester.pumpWidget(
    goldenApp(
      home: ScannerScreen(
        permissionChecker: () async => access,
        scannerBuilder: scannerBuilder ?? _scannerWith(raw),
      ),
      variant: goldenVariants.first,
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        deviceIdentityProvider.overrideWithValue(
          const _FixedIdentity("Hesham's iPhone"),
        ),
        platformCapabilitiesProvider.overrideWithValue(
          const PlatformCapabilities(platform: TargetPlatform.iOS),
        ),
        if (sessionGateway != null)
          sessionGatewayProvider.overrideWithValue(sessionGateway),
      ],
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'lifeos.account_email': 'founder@lifeos.app',
    });
  });

  testWidgets('camera permission denied explains and deep-links to Settings', (
    tester,
  ) async {
    final auth = _StubAuthController(null);
    await _pumpScanner(
      tester,
      auth: auth,
      raw: _payload(),
      access: CameraAccess.denied,
    );

    expect(find.text('Camera access is needed'), findsOneWidget);
    expect(
      find.text('LifeOS needs camera access to scan the pairing code.'),
      findsOneWidget,
    );
    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.text('scan'), findsNothing);
  });

  testWidgets('expired code is a clear invalid state with 1-tap retry', (
    tester,
  ) async {
    final auth = _StubAuthController(null);
    final expired = _payload(
      expiresAt: DateTime.now().toUtc().subtract(const Duration(seconds: 5)),
    );
    await _pumpScanner(tester, auth: auth, raw: expired);

    expect(find.text('scan'), findsOneWidget);
    await tester.tap(find.text('scan'));
    await tester.pump();

    expect(
      find.text('This code expired or was already used.'),
      findsOneWidget,
    );
    expect(find.text('Ask your Mac to show a new code.'), findsOneWidget);
    expect(auth.confirmCalls, isEmpty);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('scan'), findsOneWidget);
  });

  testWidgets('a QR for another server is rejected before confirm', (
    tester,
  ) async {
    final auth = _StubAuthController(null);
    await _pumpScanner(
      tester,
      auth: auth,
      raw: _payload(baseUrl: 'https://other.example.com'),
    );

    await tester.tap(find.text('scan'));
    await tester.pump();

    expect(
      find.text('That code is for a different LifeOS server.'),
      findsOneWidget,
    );
    expect(auth.confirmCalls, isEmpty);
  });

  testWidgets(
    'scanned QR shows the Mac name + account, confirm signs the Mac in',
    (tester) async {
      final auth = _StubAuthController(null);
      await _pumpScanner(tester, auth: auth, raw: _payload());

      await tester.tap(find.text('scan'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in this Mac?'), findsOneWidget);
      expect(
        find.text(
          "This will sign in 'MacBook Pro' to your LifeOS account.",
        ),
        findsOneWidget,
      );
      expect(find.text('Account: founder@lifeos.app'), findsOneWidget);
      expect(
        find.text('Only confirm if this is the Mac in front of you.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Sign in Mac'));
      await tester.pumpAndSettle();

      expect(auth.confirmCalls, hasLength(1));
      expect(auth.confirmCalls.first['sessionId'], 'sid-1');
      expect(auth.confirmCalls.first['code'], '482913');
      expect(auth.confirmCalls.first['platform'], 'ios');
      expect(auth.confirmCalls.first['deviceName'], "Hesham's iPhone");
      expect(find.text('Mac connected'), findsOneWidget);
      expect(
        find.text(
          'MacBook Pro is now signed in to your LifeOS account.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('cancel on the confirm sheet grants nothing', (tester) async {
    final auth = _StubAuthController(null);
    await _pumpScanner(tester, auth: auth, raw: _payload());

    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(auth.confirmCalls, isEmpty);
    expect(find.text('scan'), findsOneWidget);
  });

  testWidgets('confirm expired state maps to the invalid screen', (
    tester,
  ) async {
    final auth = _StubAuthController(const PairingExpired());
    await _pumpScanner(tester, auth: auth, raw: _payload());

    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in Mac'));
    await tester.pumpAndSettle();

    expect(
      find.text('This code expired or was already used.'),
      findsOneWidget,
    );
  });

  testWidgets('network loss during confirm shows the offline state', (
    tester,
  ) async {
    final auth = _StubAuthController(const NetworkFailure());
    await _pumpScanner(tester, auth: auth, raw: _payload());

    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in Mac'));
    await tester.pumpAndSettle();

    expect(
      find.text("You're offline. Scanning needs a connection."),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('detections while the confirm sheet is open are ignored', (
    tester,
  ) async {
    final auth = _StubAuthController(null);
    final raw = _payload();
    late void Function(String) scan;
    await _pumpScanner(
      tester,
      auth: auth,
      raw: raw,
      scannerBuilder: (context, onDetect) {
        scan = onDetect;
        return TextButton(
          onPressed: () {
            onDetect(raw);
            onDetect(raw);
            onDetect(raw);
          },
          child: const Text('scan'),
        );
      },
    );

    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in this Mac?'), findsOneWidget);
    // More frames while the sheet is open must not stack sheets or confirms.
    scan(raw);
    scan(raw);
    await tester.pumpAndSettle();
    expect(find.text('Sign in this Mac?'), findsOneWidget);

    await tester.tap(find.text('Sign in Mac'));
    await tester.pumpAndSettle();
    expect(auth.confirmCalls, hasLength(1));
  });

  testWidgets(
    'restored session without a cached email fetches it for the sheet',
    (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({});
      final auth = _StubAuthController(null);
      await _pumpScanner(
        tester,
        auth: auth,
        raw: _payload(),
        sessionGateway: _FakeSessionGateway('founder@lifeos.app'),
      );

      await tester.tap(find.text('scan'));
      await tester.pumpAndSettle();
      expect(find.text('Account: founder@lifeos.app'), findsOneWidget);
    },
  );
}
