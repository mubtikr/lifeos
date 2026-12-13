import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native_bridge/native_bridge.dart';

/// Face ID / Touch ID app-lock over the Pigeon `LocalAuthService` contract
/// (Doc 07 §3.2-5). The Swift host lands with TASK-005/TASK-106; until then a
/// missing host reports "unavailable" instead of crashing (graceful degrade,
/// not a stub — the toggle simply hides).
class LocalAuthGate {
  /// Creates the gate over the generated Pigeon binding.
  LocalAuthGate({LocalAuthService? service})
    : _service = service ?? LocalAuthService();

  final LocalAuthService _service;

  /// Whether the device has an enrolled biometric and a native host.
  Future<bool> isBiometricAvailable() async {
    try {
      return await _service.isBiometricAvailable();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Prompts Face ID / Touch ID with the localized [reason].
  Future<bool> authenticate(String reason) async {
    try {
      return await _service.authenticateWithBiometrics(reason);
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Injectable gate so widget tests and goldens never touch the native channel.
final localAuthGateProvider = Provider<LocalAuthGate>((ref) => LocalAuthGate());
