/// Provider for the single Time & Focus gateway (TASK-103B, D13).
library;

import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'time_focus_gateway_provider.g.dart';

/// The gateway over the JWT-bearing Dio transport.
@Riverpod(keepAlive: true)
TimeFocusGateway timeFocusGateway(Ref ref) =>
    TimeFocusGateway(ref.watch(dioProvider));
