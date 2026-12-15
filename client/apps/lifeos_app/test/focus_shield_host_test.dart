import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Pigeon Focus Shield host is a safe no-op when the platform channel is '
      'missing', () async {
    const host = PigeonFocusShieldHost();

    expect(await host.requestAuthorization(), isFalse);
    expect(
      await host.applyShield(
        bundleIds: const ['com.instagram.ios'],
        domains: const ['instagram.com'],
        mode: 'standard',
      ),
      isFalse,
    );
    expect(await host.clearShield(), isFalse);
    expect(
      await host.grantEmergencyPass(minutes: 5, reason: 'family'),
      isFalse,
    );
    expect(await host.drainPendingBypassRequests(), isEmpty);
    expect(await host.presentShieldSelectionPicker(), isFalse);
  });
}
