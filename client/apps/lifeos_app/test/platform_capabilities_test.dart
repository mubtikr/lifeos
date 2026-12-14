import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';

void main() {
  test('macOS is the desktop companion: QR display only, no scanner', () {
    const caps = PlatformCapabilities(platform: TargetPlatform.macOS);
    expect(caps.isMacCompanion, isTrue);
    expect(caps.isMobile, isFalse);
    expect(caps.canDisplayPairingQr, isTrue);
    expect(caps.canScanPairingQr, isFalse);
    expect(caps.canUseKeyboardShortcuts, isTrue);
    expect(caps.canUseTouchHaptics, isFalse);
    expect(caps.registrationPlatform, 'macos');
  });

  test('iOS is mobile: scanner only, no QR display', () {
    const caps = PlatformCapabilities(platform: TargetPlatform.iOS);
    expect(caps.isMacCompanion, isFalse);
    expect(caps.isMobile, isTrue);
    expect(caps.canDisplayPairingQr, isFalse);
    expect(caps.canScanPairingQr, isTrue);
    expect(caps.canUseKeyboardShortcuts, isFalse);
    expect(caps.canUseTouchHaptics, isTrue);
    expect(caps.registrationPlatform, 'ios');
  });

  test('device names strip Bonjour .local and fall back calmly', () {
    expect(
      normalizeDeviceName('Heshams-MacBook-Pro.local', isMac: true),
      'Heshams-MacBook-Pro',
    );
    expect(normalizeDeviceName('localhost', isMac: true), 'My Mac');
    expect(normalizeDeviceName('', isMac: false), 'My Phone');
    expect(normalizeDeviceName('Pixel 9', isMac: false), 'Pixel 9');
  });

  test('Android is mobile: scanner only, no QR display', () {
    const caps = PlatformCapabilities(platform: TargetPlatform.android);
    expect(caps.isMobile, isTrue);
    expect(caps.canDisplayPairingQr, isFalse);
    expect(caps.canScanPairingQr, isTrue);
    expect(caps.registrationPlatform, 'android');
  });

  test(
    'Windows is a desktop target: shared core only, no Apple-only or '
    'mobile-only affordances (Doc 09 v3.8/v3.9)',
    () {
      const caps = PlatformCapabilities(platform: TargetPlatform.windows);
      expect(caps.isMacCompanion, isFalse);
      expect(caps.isWindowsDesktop, isTrue);
      expect(caps.isDesktop, isTrue);
      expect(caps.isMobile, isFalse);
      expect(caps.canDisplayPairingQr, isFalse);
      expect(caps.canScanPairingQr, isFalse);
      expect(caps.canUseKeyboardShortcuts, isFalse);
      expect(caps.canUseTouchHaptics, isFalse);
      expect(caps.registrationPlatform, 'windows');
    },
  );

  test('Windows falls back to a calm desktop device label, not "My Phone"', () {
    expect(
      normalizeDeviceName('localhost', isMac: false, isDesktop: true),
      'My PC',
    );
    expect(
      normalizeDeviceName('', isMac: false, isDesktop: true),
      'My PC',
    );
    expect(
      normalizeDeviceName('STUDIO-PC', isMac: false, isDesktop: true),
      'STUDIO-PC',
    );
  });
}
