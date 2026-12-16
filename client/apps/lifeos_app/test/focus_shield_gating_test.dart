import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';

void main() {
  test(
    'Focus Shield is available on iOS Debug/Profile builds (USB installs)',
    () {
      expect(
        focusShieldAvailable(
          isIOS: true,
          isRelease: false,
          distributionApproved: false,
        ),
        isTrue,
      );
      expect(
        focusShieldPendingApproval(
          isIOS: true,
          isRelease: false,
          distributionApproved: false,
        ),
        isFalse,
      );
    },
  );

  test('Focus Shield is disabled in iOS Release builds until Apple approves '
      'the Family Controls (Distribution) entitlement', () {
    expect(
      focusShieldAvailable(
        isIOS: true,
        isRelease: true,
        distributionApproved: false,
      ),
      isFalse,
    );
    expect(
      focusShieldPendingApproval(
        isIOS: true,
        isRelease: true,
        distributionApproved: false,
      ),
      isTrue,
    );
  });

  test('Focus Shield re-enables in iOS Release builds once approved', () {
    expect(
      focusShieldAvailable(
        isIOS: true,
        isRelease: true,
        distributionApproved: true,
      ),
      isTrue,
    );
    expect(
      focusShieldPendingApproval(
        isIOS: true,
        isRelease: true,
        distributionApproved: true,
      ),
      isFalse,
    );
  });

  test('off iOS the shield is unavailable and never marked pending', () {
    expect(
      focusShieldAvailable(
        isIOS: false,
        isRelease: false,
        distributionApproved: true,
      ),
      isFalse,
    );
    expect(
      focusShieldPendingApproval(
        isIOS: false,
        isRelease: true,
        distributionApproved: false,
      ),
      isFalse,
    );
  });
}
