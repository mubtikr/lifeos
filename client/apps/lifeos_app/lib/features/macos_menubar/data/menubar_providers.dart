/// Providers for the Menu Bar Popover data layer (TASK-106).
library;

import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/macos_menubar/data/menubar_status_publisher.dart';
import 'package:lifeos_app/features/macos_menubar/data/native_telemetry_host.dart';
import 'package:lifeos_app/features/macos_menubar/data/telemetry_gateway.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'menubar_providers.g.dart';

/// The telemetry gateway over the JWT-bearing Dio transport.
@Riverpod(keepAlive: true)
TelemetryGateway telemetryGateway(Ref ref) =>
    TelemetryGateway(ref.watch(dioProvider));

/// The native daemon seam (no-op off macOS).
@Riverpod(keepAlive: true)
NativeTelemetryHost nativeTelemetryHost(Ref ref) =>
    const PigeonNativeTelemetryHost();

/// The pill status publisher.
@Riverpod(keepAlive: true)
MenubarStatusPublisher menubarStatusPublisher(Ref ref) =>
    MenubarStatusPublisher(ref.watch(nativeTelemetryHostProvider));
