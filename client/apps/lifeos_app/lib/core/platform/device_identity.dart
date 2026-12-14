import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Resolves the human-readable name this device shows to its counterpart
/// ("MacBook Pro", "Hesham's iPhone") for the pairing confirm sheet and the
/// "Connected to …" states (TASK-010 Edit 1 anti-phishing).
// Injectable seam: tests/goldens substitute a fixed device name.
// ignore: one_member_abstracts
abstract class DeviceIdentity {
  /// Returns a display name for this device, never empty.
  Future<String> deviceName();
}

/// Default implementation over `dart:io` host metadata.
class IoDeviceIdentity implements DeviceIdentity {
  /// Creates the identity resolver.
  const IoDeviceIdentity();

  @override
  Future<String> deviceName() async {
    var host = '';
    try {
      host = Platform.localHostname.trim();
    } on Object {
      host = '';
    }
    return normalizeDeviceName(
      host,
      isMac: Platform.isMacOS,
      isDesktop: Platform.isWindows,
    );
  }
}

/// Turns a host name into a clean display name: strips the Bonjour `.local`
/// suffix macOS advertises and falls back to a calm platform label.
String normalizeDeviceName(
  String host, {
  required bool isMac,
  bool isDesktop = false,
}) {
  var name = host.trim();
  if (name.toLowerCase().endsWith('.local')) {
    name = name.substring(0, name.length - 6).trim();
  }
  if (name.isEmpty || name.toLowerCase() == 'localhost') {
    if (isMac) return 'My Mac';
    return isDesktop ? 'My PC' : 'My Phone';
  }
  return name;
}

/// The device-name resolver used by pairing surfaces.
final deviceIdentityProvider = Provider<DeviceIdentity>(
  (ref) => const IoDeviceIdentity(),
);
