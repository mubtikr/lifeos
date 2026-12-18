import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/platform/device_identity.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/domain/pairing_qr.dart';
import 'package:lifeos_app/features/auth/l10n/auth_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Internal visual stages of the Mac sign-in screen (TASK-010 AC1/AC4/AC7).
enum MacPairingStage {
  /// Requesting the short-lived session (shimmer).
  loading,

  /// QR + digits + countdown visible.
  populated,

  /// The 90s code elapsed; one tap shows a fresh QR (AC4).
  expired,

  /// The server could not be reached.
  offline,

  /// The server rejected the request or the body was unreadable.
  error,

  /// The phone confirmed and the Mac is signed in.
  connected,
}

/// The Mac's sign-in screen and QR display (Doc 07 §6.1-39, TASK-010).
///
/// Pairing IS the Mac's sign-in method: the brand-new companion starts a
/// pre-auth pairing session (`POST /api/v1/devices/pair/request`) and shows
/// the QR immediately — no email, no password, no stored credentials. When the
/// signed-in phone confirms, the Mac receives its token pair over the open
/// pairing WebSocket, shows "Connected to the phone", and lands in the live
/// companion. Mac-only: no camera or scan affordance ever renders here
/// (Doc 09 v3.8, AC8).
///
/// Five states (Doc 01 §8-3): Loading shimmer; Empty n/a (a session is always
/// requested); Populated QR + digits + countdown; Offline banner with retry;
/// Error calm copy + 1-tap Retry. Expired is the explicit 1-tap regenerate
/// state (AC4).
class MacPairingSignInScreen extends ConsumerStatefulWidget {
  /// Creates the Mac sign-in screen.
  const MacPairingSignInScreen({this.now = DateTime.now, super.key});

  /// Clock source; tests and goldens inject a fixed instant so the QR payload
  /// (which carries the expiry) renders deterministically.
  final DateTime Function() now;

  @override
  ConsumerState<MacPairingSignInScreen> createState() =>
      _MacPairingSignInScreenState();
}

class _MacPairingSignInScreenState
    extends ConsumerState<MacPairingSignInScreen> {
  late final String _attestationSecret;

  MacPairingStage _stage = MacPairingStage.loading;
  PairRequestResponse? _session;
  String? _phoneName;
  DateTime _expiresAt = DateTime.utc(2000);
  int _remainingSeconds = 0;
  Timer? _ticker;
  Timer? _offlineRetryTimer;
  bool _retryingOffline = false;
  late int _generation;

  static String _newAttestationSecret() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  @override
  void initState() {
    super.initState();
    _attestationSecret = _newAttestationSecret();
    _generation = 0;
    _start();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _offlineRetryTimer?.cancel();
    super.dispose();
  }

  Future<void> _start({bool showLoading = true}) async {
    _ticker?.cancel();
    _offlineRetryTimer?.cancel();
    _offlineRetryTimer = null;
    final generation = ++_generation;
    if (showLoading) {
      setState(() {
        _stage = MacPairingStage.loading;
        _session = null;
        _phoneName = null;
      });
    }
    final deviceName = await ref.read(deviceIdentityProvider).deviceName();
    if (!mounted || generation != _generation) return;
    final outcome = await ref
        .read(authControllerProvider.notifier)
        .startPairRequest(
          deviceName: deviceName,
          attestationSecret: _attestationSecret,
        );
    if (!mounted || generation != _generation) return;
    switch (outcome) {
      case PairRequestStarted(:final response):
        final expiresAt = widget.now().toUtc().add(
          Duration(seconds: response.expiresIn),
        );
        setState(() {
          _stage = MacPairingStage.populated;
          _session = response;
          _expiresAt = expiresAt;
          _remainingSeconds = response.expiresIn;
        });
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
        unawaited(_awaitCompletion(generation, response.sessionId));
      case PairRequestOffline():
        setState(() => _stage = MacPairingStage.offline);
        _scheduleOfflineRetry(generation);
      case PairRequestFailed():
        if (!showLoading) {
          // A silent auto-retry stays on the offline state and keeps polling;
          // only an explicit user retry surfaces the error state.
          _scheduleOfflineRetry(generation);
          return;
        }
        setState(() => _stage = MacPairingStage.error);
    }
  }

  void _scheduleOfflineRetry(int generation) {
    _offlineRetryTimer?.cancel();
    _offlineRetryTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted ||
          generation != _generation ||
          _stage != MacPairingStage.offline ||
          _retryingOffline) {
        return;
      }
      _retryingOffline = true;
      unawaited(
        _start(showLoading: false).whenComplete(() {
          _retryingOffline = false;
        }),
      );
    });
  }

  void _tick() {
    if (!mounted || _stage != MacPairingStage.populated) return;
    if (_remainingSeconds <= 1) {
      _ticker?.cancel();
      setState(() {
        _remainingSeconds = 0;
        _stage = MacPairingStage.expired;
      });
      return;
    }
    setState(() => _remainingSeconds -= 1);
  }

  Future<void> _awaitCompletion(int generation, String sessionId) async {
    try {
      final completion = await ref
          .read(pairingRealtimeProvider)
          .waitForCompletion(
            sessionId: sessionId,
            attestationSecret: _attestationSecret,
          );
      if (!mounted || generation != _generation) return;
      _ticker?.cancel();
      setState(() {
        _stage = MacPairingStage.connected;
        _phoneName = completion.phoneDeviceName.isEmpty
            ? completion.deviceName
            : completion.phoneDeviceName;
      });
      // Let the "Connected to …" state be seen before the router moves the
      // newly signed-in Mac into the live companion.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      await ref.read(authControllerProvider.notifier).acceptPairing(completion);
    } on Object {
      // Timeout / closed socket: the QR stays available and the user can
      // regenerate with one tap; never a dead end.
    }
  }

  String _qrPayload(PairRequestResponse session) => PairingQrPayload.encode(
    baseUrl: lifeosApiBaseUrl,
    sessionId: session.sessionId,
    code: session.code,
    expiresAt: _expiresAt,
    deviceName: session.deviceName,
  );

  String _formattedCode(String code) {
    if (code.length != 6) return code;
    return '${code.substring(0, 3)} ${code.substring(3)}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AuthStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: _content(strings, Theme.of(context)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(AuthStrings strings, ThemeData theme) {
    switch (_stage) {
      case MacPairingStage.loading:
        return const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
            SizedBox(height: LifeOSTokens.spaceSm),
            LoadingShimmer(
              height: LifeOSTokens.spaceXl * 4 + LifeOSTokens.spaceUnit,
            ),
            SizedBox(height: LifeOSTokens.spaceSm),
            LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
          ],
        );
      case MacPairingStage.offline:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: OfflineBanner(message: strings.macSignInOffline),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            LifeOsButton(label: strings.retry, onPressed: _start),
          ],
        );
      case MacPairingStage.error:
        return ErrorStateView(
          title: strings.macSignInErrorTitle,
          message: strings.macSignInErrorMessage,
          retryLabel: strings.retry,
          onRetry: _start,
        );
      case MacPairingStage.connected:
        return Column(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: LifeOSTokens.statusPositive,
              size: LifeOSTokens.spaceXl,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Semantics(
              liveRegion: true,
              child: Text(
                strings.macSignInConnected(_phoneName ?? ''),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
            ),
          ],
        );
      case MacPairingStage.populated:
      case MacPairingStage.expired:
        final session = _session;
        if (session == null) {
          return const SizedBox.shrink();
        }
        final expired = _stage == MacPairingStage.expired;
        const qrSize = LifeOSTokens.spaceXl * 4 + LifeOSTokens.spaceUnit;
        final secondary = LifeOsTheme.secondaryText(theme.brightness);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.macSignInTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.macSignInSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            LifeOsSurface(
              child: Column(
                children: [
                  if (expired)
                    // An expired code must never stay scannable: the QR is
                    // replaced by a same-size, clearly labelled placeholder
                    // until the user taps New code.
                    Semantics(
                      image: true,
                      label: strings.macSignInExpiredPlaceholder,
                      child: Container(
                        width: qrSize,
                        height: qrSize,
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark
                              ? LifeOSTokens.surfacesElevatedDark
                              : LifeOSTokens.surfacesElevatedLight,
                          borderRadius: BorderRadius.circular(
                            LifeOSTokens.radiusCardIos,
                          ),
                          border: Border.all(
                            color: theme.brightness == Brightness.dark
                                ? LifeOSTokens.surfacesBorderSubtleDark
                                : LifeOSTokens.surfacesBorderSubtleLight,
                          ),
                        ),
                        child: const Icon(
                          Icons.timer_off_outlined,
                          size: LifeOSTokens.spaceXl,
                          color: LifeOSTokens.statusUrgent,
                        ),
                      ),
                    )
                  else
                    Semantics(
                      image: true,
                      label: strings.macSignInQrLabel,
                      child: ExcludeSemantics(
                        child: RepaintBoundary(
                          child: QrImageView(
                            data: _qrPayload(session),
                            size: qrSize,
                            // A QR must stay scannable: near-black modules on
                            // a near-white plate in both themes (>= 12:1),
                            // from tokens only — tinted modules fail contrast
                            // on light.
                            backgroundColor: LifeOSTokens.textPrimaryDark,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: LifeOSTokens.textOnAccentDark,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: LifeOSTokens.textOnAccentDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: LifeOSTokens.spaceMd),
                  if (expired)
                    Text(
                      strings.macSignInExpired,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.brightness == Brightness.dark
                            ? LifeOSTokens.statusUrgent
                            : LifeOSTokens.textPrimaryLight,
                      ),
                    )
                  else ...[
                    // Digits are always LTR: in the Arabic RTL layout the two
                    // 3-digit blocks would otherwise bidi-swap on screen while
                    // the QR still carries the true order.
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        _formattedCode(session.code),
                        maxLines: 1,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    // The per-second countdown repaints only itself.
                    RepaintBoundary(
                      child: Text(
                        strings.pairingExpiresIn(_remainingSeconds),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: LifeOsTheme.mutedText(theme.brightness),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            LifeOsButton(
              label: strings.macSignInNewCode,
              onPressed: _start,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(
              strings.macSignInHelp,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ],
        );
    }
  }
}
