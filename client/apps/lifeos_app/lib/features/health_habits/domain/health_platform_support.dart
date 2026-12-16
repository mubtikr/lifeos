/// Feature-local platform gating for the health surfaces (TASK-303B plan
/// D4/D5; Doc 09 v3.8 platform-capability gating).
///
/// The app-wide capability matrix lives in `core/platform/` — outside the
/// TASK-303B Allowed PR Scope — so the health policy consults the matrix
/// provider and applies the HealthKit rule locally (follow-up F6 moves it
/// into the matrix when a shared-scope task touches it).
library;

import 'package:flutter/foundation.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';

/// Which health data sources the running platform can offer.
class HealthPlatformSupport {
  /// Creates the support verdict.
  const HealthPlatformSupport({required this.usesHealthKit});

  /// Resolves support from the live capability matrix.
  factory HealthPlatformSupport.resolve(PlatformCapabilities capabilities) =>
      HealthPlatformSupport(
        usesHealthKit: capabilities.platform == TargetPlatform.iOS,
      );

  /// Whether the Apple HealthKit bridge host is present (iOS runner only).
  final bool usesHealthKit;
}
