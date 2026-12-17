/// Pigeon native bridge package (Doc 07 §3.2).
///
/// Pigeon schemas live in `pigeons/`; generated bindings are checked into
/// `lib/src/generated/`. Regenerate from CI (Gate 4) or locally:
///
/// ```bash
/// cd client/packages/native_bridge
/// dart run pigeon --input pigeons/local_auth_service.dart
/// ```
library;

export 'src/generated/biometric_health_service.g.dart';
export 'src/generated/calendar_write_service.g.dart';
export 'src/generated/finance_capture_service.g.dart';
export 'src/generated/focus_shield_service.g.dart';
export 'src/generated/local_auth_service.g.dart';
export 'src/generated/mac_sensory_and_mcp_service.g.dart';
export 'src/generated/mac_telemetry_service.g.dart';
export 'src/generated/widget_live_activity_service.g.dart';
