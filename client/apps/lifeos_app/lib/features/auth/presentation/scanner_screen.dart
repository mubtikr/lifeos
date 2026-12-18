import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/domain/pairing_qr.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/pairing_confirm_sheet.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

/// Outcome of checking the camera permission.
enum CameraAccess {
  /// Camera access was granted (now or after the OS prompt).
  granted,

  /// Camera access is denied or permanently denied; deep-link to Settings.
  denied,
}

/// Checks (and may prompt for) camera access.
typedef PairPermissionChecker = Future<CameraAccess> Function();

/// Builds the camera view; called with the scan callback.
typedef QrScannerBuilder = Widget Function(
  BuildContext context,
  void Function(String payload) onDetect,
);

/// Visual stages of the mobile scanner (TASK-010 AC2/AC4/AC5).
enum ScannerStage {
  /// Camera permission is being checked / camera is starting (shimmer).
  checking,

  /// Camera access denied: purposeful explanation + Settings deep link.
  denied,

  /// Live camera viewfinder waiting for a QR.
  scanning,

  /// Scanned code expired or already used (AC4).
  invalid,

  /// Scanned QR was minted for a different server.
  wrongServer,

  /// Confirm could not reach the server.
  offline,

  /// Any other confirm failure.
  error,

  /// The Mac is connected and signed in to this account (AC3).
  paired,
}

Future<CameraAccess> _defaultPermissionCheck() async {
  var status = await Permission.camera.status;
  if (status.isGranted) return CameraAccess.granted;
  if (status.isPermanentlyDenied) return CameraAccess.denied;
  status = await Permission.camera.request();
  return status.isGranted ? CameraAccess.granted : CameraAccess.denied;
}

/// "Pair a Mac": the phone scans the QR shown on the Mac, confirms the
/// counterpart by name, and approves the session as the signed-in device
/// (Doc 07 §6.1-39, TASK-010). Mobile-only: the Mac never renders a scan
/// option (Doc 09 v3.8).
///
/// Five states (Doc 01 §8-3): Loading shimmer while the camera starts; Empty
/// n/a (the viewfinder is the populated state); Populated live scanner with
/// touch-phrased guidance; Offline banner when confirm cannot reach the
/// server; Error calm copy + 1-tap Retry. Purposeful variants cover
/// camera-permission denied (deep-links to Settings, AC5), an expired or
/// already-used code (AC4) and a QR for another server.
class ScannerScreen extends ConsumerStatefulWidget {
  /// Creates the scanner.
  const ScannerScreen({this.permissionChecker, this.scannerBuilder, super.key});

  /// Injectable permission check (tests/goldens drive the denied state).
  final PairPermissionChecker? permissionChecker;

  /// Injectable scanner view (tests/goldens avoid the platform camera plugin).
  final QrScannerBuilder? scannerBuilder;

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  ScannerStage _stage = ScannerStage.checking;
  String? _pairedDeviceName;
  MobileScannerController? _controller;
  bool _handlingDetection = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    setState(() => _stage = ScannerStage.checking);
    final checker = widget.permissionChecker ?? _defaultPermissionCheck;
    final access = await checker();
    if (!mounted) return;
    setState(() {
      _stage = access == CameraAccess.granted
          ? ScannerStage.scanning
          : ScannerStage.denied;
    });
  }

  void _resumeScanning() {
    setState(() {
      _stage = ScannerStage.scanning;
      _pairedDeviceName = null;
    });
  }

  Future<void> _onDetect(String raw) async {
    // One frame at a time: while the confirm sheet is open the camera keeps
    // delivering detections, and a second sheet/confirm must never stack.
    if (_stage != ScannerStage.scanning || _handlingDetection) return;
    _handlingDetection = true;
    try {
      final payload = PairingQrPayload.tryParse(raw);
      if (payload == null) {
        setState(() => _stage = ScannerStage.invalid);
        return;
      }
      if (!payload.matchesServer(lifeosApiBaseUrl)) {
        setState(() => _stage = ScannerStage.wrongServer);
        return;
      }
      if (payload.isExpired(DateTime.now())) {
        setState(() => _stage = ScannerStage.invalid);
        return;
      }
      var email = await ref.read(authSessionProvider).accountEmail();
      if (email == null) {
        // Restored sessions created before the email cache: ask the server so
        // the anti-phishing sheet still names the account.
        try {
          email = await ref.read(sessionGatewayProvider).accountEmail();
        } on Object {
          email = null;
        }
      }
      if (!mounted) return;
      final confirmed = await showPairingConfirmSheet(
        context,
        deviceName: payload.deviceName,
        accountEmail: email,
      );
      if (!mounted || !confirmed) return;
      await _confirm(payload);
    } finally {
      _handlingDetection = false;
    }
  }

  Future<void> _confirm(PairingQrPayload payload) async {
    final caps = ref.read(platformCapabilitiesProvider);
    final phoneName = await ref.read(deviceIdentityProvider).deviceName();
    if (!mounted) return;
    final failure = await ref
        .read(authControllerProvider.notifier)
        .confirmPairing(
          sessionId: payload.sessionId,
          code: payload.code,
          platform: caps.registrationPlatform,
          deviceName: phoneName,
        );
    if (!mounted) return;
    if (failure == null) {
      setState(() {
        _stage = ScannerStage.paired;
        _pairedDeviceName = payload.deviceName;
      });
      return;
    }
    setState(() {
      _stage = switch (failure) {
        PairingExpired() => ScannerStage.invalid,
        NetworkFailure() => ScannerStage.offline,
        _ => ScannerStage.error,
      };
    });
  }

  Widget _defaultScanner(
    BuildContext context,
    void Function(String payload) onDetect,
  ) {
    final controller = _controller ??= MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
    return MobileScanner(
      controller: controller,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null && raw.isNotEmpty) {
            onDetect(raw);
            break;
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pairingTitle)),
      body: SafeArea(child: _body(l10n, theme)),
    );
  }

  Widget _body(AppLocalizations l10n, ThemeData theme) {
    switch (_stage) {
      case ScannerStage.checking:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LoadingShimmer(height: LifeOSTokens.spaceXl * 4),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(
                l10n.scannerStarting,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.mutedText(theme.brightness),
                ),
              ),
            ],
          ),
        );
      case ScannerStage.denied:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LifeOsSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      color: LifeOSTokens.pillarSpiritual,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    Text(
                      l10n.scannerPermissionTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    Text(
                      l10n.scannerPermissionMessage,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                    LifeOsButton(
                      label: l10n.permissionOpenSettings,
                      onPressed: openAppSettings,
                    ),
                    LifeOsTextButton(
                      label: l10n.retry,
                      onPressed: _checkPermission,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      case ScannerStage.invalid:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: ErrorStateView(
            title: l10n.scannerInvalidTitle,
            message: l10n.scannerInvalidMessage,
            retryLabel: l10n.retry,
            onRetry: _resumeScanning,
          ),
        );
      case ScannerStage.wrongServer:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: ErrorStateView(
            title: l10n.scannerWrongServerTitle,
            message: l10n.scannerWrongServerMessage,
            retryLabel: l10n.retry,
            onRetry: _resumeScanning,
          ),
        );
      case ScannerStage.offline:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OfflineBanner(message: l10n.scannerOffline),
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsButton(label: l10n.retry, onPressed: _resumeScanning),
            ],
          ),
        );
      case ScannerStage.error:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: ErrorStateView(
            title: l10n.errorTitle,
            message: l10n.pairingFailedMessage,
            retryLabel: l10n.retry,
            onRetry: _resumeScanning,
          ),
        );
      case ScannerStage.paired:
        return Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: LifeOsSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: LifeOSTokens.statusPositive,
                  size: LifeOSTokens.spaceXl,
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Text(
                  l10n.pairingConnectedTitle,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  l10n.pairingConnectedBody(_pairedDeviceName ?? ''),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
                const SizedBox(height: LifeOSTokens.spaceMd),
                LifeOsButton(
                  label: l10n.pairingDone,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        );
      case ScannerStage.scanning:
        final builder = widget.scannerBuilder ?? _defaultScanner;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  builder(context, _onDetect),
                  Center(
                    child: IgnorePointer(
                      child: Container(
                        width: LifeOSTokens.spaceXl * 4,
                        height: LifeOSTokens.spaceXl * 4,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: LifeOSTokens.pillarHighlight,
                            width: LifeOSTokens.spaceXs / 4,
                          ),
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.radiusCardIos,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
              child: Text(
                l10n.scannerHint,
                textAlign: TextAlign.start,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ),
          ],
        );
    }
  }
}
