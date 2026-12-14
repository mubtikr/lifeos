/// Publishes the Menu Bar pill's status snapshot to the Swift host
/// (TASK-106; Doc 01 §6A.22).
library;

import 'dart:convert';

import 'package:lifeos_app/features/macos_menubar/data/native_telemetry_host.dart';

/// Builds and pushes the pill snapshot.
class MenubarStatusPublisher {
  /// Creates the publisher over the native host seam.
  const MenubarStatusPublisher(this._host);

  final NativeTelemetryHost _host;

  /// Pushes the current highlight/Laser/prayer snapshot.
  Future<void> publish({
    required String? highlightTitle,
    required bool laserActive,
    DateTime? laserStartedAt,
    String? nextPrayerNameEn,
    String? nextPrayerNameAr,
    DateTime? nextPrayerAt,
  }) async {
    final snapshot = <String, Object?>{
      'mode': laserActive ? 'laser' : 'normal',
      'highlightTitle': highlightTitle,
      'laserActive': laserActive,
      'laserStartedAt': laserStartedAt?.toUtc().toIso8601String(),
      'nextPrayerNameEn': nextPrayerNameEn,
      'nextPrayerNameAr': nextPrayerNameAr,
      'nextPrayerAt': nextPrayerAt?.toUtc().toIso8601String(),
    };
    await _host.updateStatusSnapshot(jsonEncode(snapshot));
  }
}
