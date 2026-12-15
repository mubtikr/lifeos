import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:web_socket_channel/io.dart';

/// The token pair the Mac receives over the open pairing channel.
class PairingCompletion {
  /// Creates a completion from the `pairing.completed` envelope.
  const PairingCompletion({
    required this.deviceId,
    required this.deviceName,
    required this.phoneDeviceName,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  /// The Mac's new device id.
  final String deviceId;

  /// The Mac's display name.
  final String deviceName;

  /// The confirming phone's display name.
  final String phoneDeviceName;

  /// Access JWT for the paired account.
  final String accessToken;

  /// Rotating refresh secret for the paired account.
  final String refreshToken;

  /// Access-token lifetime in seconds.
  final int expiresIn;
}

/// A `device.revoked` event pushed to the account's live sockets.
class DeviceRevoked {
  /// Creates the event.
  const DeviceRevoked(this.deviceId);

  /// The device that was signed out remotely.
  final String deviceId;
}

/// Realtime transport used by pairing-as-sign-in (TASK-010).
///
/// The unpaired Mac cannot present a JWT, so the pairing socket is
/// authenticated by the session id plus the initiator-held attestation secret;
/// the backend pushes the token pair once the phone confirms.
// Injectable seam: tests/goldens substitute a fake transport.
// ignore: one_member_abstracts
abstract class PairingRealtime {
  /// Opens `/api/v1/ws/pair/{sessionId}` and waits for `pairing.completed`.
  ///
  /// Throws [TimeoutException] when the phone does not confirm in time and
  /// [StateError] when the channel closes before the envelope arrives.
  Future<PairingCompletion> waitForCompletion({
    required String sessionId,
    required String attestationSecret,
    Duration timeout,
  });
}

/// Post-auth realtime transport on `/api/v1/ws` (Doc 07 §3.1-4).
// Injectable seam: tests substitute a fake event stream.
// ignore: one_member_abstracts
abstract class UserRealtime {
  /// Emits `device.revoked` events for the signed-in account.
  Stream<DeviceRevoked> revokedDevices(String accessToken);
}

/// Typed `{type, payload}` envelopes on the signed-in account's `/api/v1/ws`
/// socket (TASK-107: `laser.sync` consumers subscribe here).
// Injectable seam: tests substitute a fake envelope stream.
// ignore: one_member_abstracts
abstract class UserRealtimeEvents {
  /// Emits every well-formed envelope pushed to the account's room.
  Stream<Map<String, dynamic>> envelopes(String accessToken);
}

Uri _wsUri(String path) {
  final base = Uri.parse(lifeosApiBaseUrl);
  return base.replace(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    path: path,
  );
}

/// `web_socket_channel` implementation of [PairingRealtime].
class WebSocketPairingRealtime implements PairingRealtime {
  /// Creates the transport.
  const WebSocketPairingRealtime();

  @override
  Future<PairingCompletion> waitForCompletion({
    required String sessionId,
    required String attestationSecret,
    Duration timeout = const Duration(seconds: 120),
  }) async {
    final channel = IOWebSocketChannel.connect(
      _wsUri('/api/v1/ws/pair/$sessionId'),
      headers: {'x-pairing-secret': attestationSecret},
    );
    try {
      await channel.ready.timeout(timeout);
      await for (final raw in channel.stream.timeout(timeout)) {
        final envelope = _decodeEnvelope(raw);
        if (envelope == null || envelope['type'] != 'pairing.completed') {
          continue;
        }
        final payload = envelope['payload'];
        if (payload is! Map) continue;
        return PairingCompletion(
          deviceId: payload['device_id'] as String? ?? '',
          deviceName: payload['device_name'] as String? ?? '',
          phoneDeviceName: payload['phone_device_name'] as String? ?? '',
          accessToken: payload['access_token'] as String? ?? '',
          refreshToken: payload['refresh_token'] as String? ?? '',
          expiresIn: (payload['expires_in'] as num?)?.toInt() ?? 0,
        );
      }
      throw StateError('the pairing channel closed before completion');
    } finally {
      await channel.sink.close();
    }
  }
}

/// `web_socket_channel` implementation of [UserRealtime] and
/// [UserRealtimeEvents].
class WebSocketUserRealtime implements UserRealtime, UserRealtimeEvents {
  /// Creates the transport.
  const WebSocketUserRealtime();

  @override
  Stream<Map<String, dynamic>> envelopes(String accessToken) {
    final channel = IOWebSocketChannel.connect(
      _wsUri('/api/v1/ws'),
      headers: {'authorization': 'Bearer $accessToken'},
    );
    return channel.stream
        .map(_decodeEnvelope)
        .expand((e) => e == null ? const <Map<String, dynamic>>[] : [e]);
  }

  @override
  Stream<DeviceRevoked> revokedDevices(String accessToken) {
    final channel = IOWebSocketChannel.connect(
      _wsUri('/api/v1/ws'),
      headers: {'authorization': 'Bearer $accessToken'},
    );
    return channel.stream
        .map(_decodeEnvelope)
        .where((envelope) => envelope?['type'] == 'device.revoked')
        .map((envelope) {
          final payload = envelope?['payload'];
          final deviceId = payload is Map
              ? payload['device_id'] as String?
              : null;
          return DeviceRevoked(deviceId ?? '');
        });
  }
}

Map<String, dynamic>? _decodeEnvelope(Object? raw) {
  if (raw is! String) return null;
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}

/// The pairing transport used by the Mac sign-in screen.
final pairingRealtimeProvider = Provider<PairingRealtime>(
  (ref) => const WebSocketPairingRealtime(),
);

/// The post-auth transport used for remote revocation.
final userRealtimeProvider = Provider<UserRealtime>(
  (ref) => const WebSocketUserRealtime(),
);

/// The post-auth transport delivering typed account envelopes (TASK-107).
final userRealtimeEventsProvider = Provider<UserRealtimeEvents>(
  (ref) => const WebSocketUserRealtime(),
);
