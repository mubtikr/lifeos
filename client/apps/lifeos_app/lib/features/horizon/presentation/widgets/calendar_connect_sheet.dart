/// Calendar management sheet for the Horizon tab (TASK-205B; T-P4-02; T-W6-01).
///
/// Doc 07 §6.1: progressive permission pre-prompts — never a cold OS popup.
/// The sheet is the single place where connectors are managed: Google
/// Calendar (browser OAuth consent + resume polling + deep-link return,
/// status, disconnect) and Apple Calendar (EventKit on iOS only; honest
/// "iPhone only" note elsewhere), plus the entry row into the Level 2
/// Auto-Block Rules panel. Consent URLs are never displayed, logged, or
/// stored in widget state.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/application/horizon_oauth_bootstrap.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_oauth_return_link.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_strings.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/horizon_auto_block_panel.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Theme-aware sheet surface: Warm Paper Light in light mode, Obsidian Dark
/// in dark mode (Doc 01 §3-A, §8-15 contrast in both themes).
Color calendarConnectSheetBackground(Brightness brightness) =>
    brightness == Brightness.dark
    ? LifeOSTokens.surfacesSurfaceDark
    : LifeOSTokens.surfacesSurfaceLight;

/// Opens the calendar management sheet from the connector pill or empty CTA.
Future<void> showCalendarConnectSheet(BuildContext context) {
  final brightness = Theme.of(context).brightness;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: calendarConnectSheetBackground(brightness),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
    ),
    builder: (_) => const CalendarConnectSheet(),
  );
}

/// Calendar connections + Auto-Block Rules entry sheet.
class CalendarConnectSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const CalendarConnectSheet({super.key});

  @override
  ConsumerState<CalendarConnectSheet> createState() =>
      _CalendarConnectSheetState();
}

class _CalendarConnectSheetState extends ConsumerState<CalendarConnectSheet>
    with WidgetsBindingObserver {
  /// How often the sheet re-checks connector status while the browser consent
  /// page is open (in addition to the app-resume and deep-link paths).
  static const _pollInterval = Duration(seconds: 3);

  bool _opening = false;
  bool _waiting = false;
  bool _checking = false;
  bool _pollInFlight = false;
  bool _disconnecting = false;
  bool _appleBusy = false;
  bool _appleDenied = false;
  HorizonGoogleStatus _lastStatus = const HorizonGoogleStatus();
  bool _lastAppleAllowed = false;
  String? _errorCode;
  String? _notice;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Drop any stale deep-link outcome from a previous attempt once the first
    // frame is built so a freshly opened sheet starts calm.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(horizonOAuthOutcomeProvider.notifier).clear();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waiting) {
      unawaited(_pollStatus());
    }
  }

  void _handleDeepLinkOutcome(HorizonOAuthReturnLink? link) {
    if (link == null || !mounted) return;
    Future<void>.microtask(() {
      if (!mounted) return;
      ref.read(horizonOAuthOutcomeProvider.notifier).clear();
    });
    switch (link.status) {
      case HorizonOAuthReturnStatus.connected:
        if (_waiting) unawaited(_pollStatus());
      case HorizonOAuthReturnStatus.denied:
      case HorizonOAuthReturnStatus.error:
        if (!_waiting && !_opening) return;
        _stopPolling();
        setState(() {
          _waiting = false;
          _opening = false;
          _checking = false;
          _notice = null;
          _errorCode = link.errorCode ?? 'access_denied';
        });
    }
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _startPolling() {
    _stopPolling();
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      unawaited(_pollStatus());
    });
  }

  Future<void> _connectGoogle() async {
    if (_opening) return;
    setState(() {
      _opening = true;
      _errorCode = null;
      _notice = null;
    });
    final result = await ref
        .read(horizonControllerProvider.notifier)
        .startGoogleConnect();
    if (!mounted) return;
    switch (result) {
      case HorizonConnectLaunched():
        setState(() {
          _opening = false;
          _waiting = true;
        });
        _startPolling();
      case HorizonConnectFailed(:final code):
        setState(() {
          _opening = false;
          _waiting = false;
          _errorCode = code;
        });
    }
  }

  void _cancelWaiting() {
    _stopPolling();
    setState(() {
      _waiting = false;
      _checking = false;
    });
  }

  Future<void> _pollStatus({bool manual = false}) async {
    if (_pollInFlight) return;
    _pollInFlight = true;
    if (manual && mounted) setState(() => _checking = true);
    final status = await ref
        .read(horizonControllerProvider.notifier)
        .refreshGoogleStatus();
    _pollInFlight = false;
    if (!mounted) return;
    setState(() {
      _checking = false;
      if (status != null) _lastStatus = status;
      final connected =
          status != null && status.connected && !status.needsReconnect;
      if (connected) {
        _stopPolling();
        _waiting = false;
        _errorCode = null;
        _notice = 'connected';
      }
    });
  }

  Future<void> _disconnectGoogle() async {
    final strings = HorizonStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.disconnectDialogTitle),
        content: Text(strings.disconnectDialogMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.disconnectKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.disconnectConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _disconnecting = true;
      _errorCode = null;
      _notice = null;
    });
    final ok = await ref
        .read(horizonControllerProvider.notifier)
        .disconnectGoogle();
    if (!mounted) return;
    setState(() {
      _disconnecting = false;
      if (ok) {
        _lastStatus = const HorizonGoogleStatus();
        _waiting = false;
        _opening = false;
        _notice = 'disconnected';
      } else {
        _errorCode = 'disconnect_failed';
      }
    });
  }

  Future<void> _allowApple() async {
    setState(() {
      _appleBusy = true;
      _notice = null;
    });
    final granted = await ref
        .read(horizonControllerProvider.notifier)
        .allowAppleCalendar();
    if (!mounted) return;
    setState(() {
      _appleBusy = false;
      _appleDenied = !granted;
      _lastAppleAllowed = granted;
    });
  }

  Future<void> _openSettings() async {
    await ref.read(externalUrlLauncherProvider).openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final caps = ref.watch(platformCapabilitiesProvider);
    final async = ref.watch(horizonControllerProvider);
    final state = async.value;
    if (state != null) {
      _lastStatus = state.googleStatus;
      final appleAllowed = switch (state) {
        HorizonPopulated(:final timeline) ||
        HorizonEmpty(:final timeline) ||
        HorizonOffline(:final timeline) => timeline.appleCalendarAllowed,
        HorizonLoading() || HorizonError() => null,
      };
      if (appleAllowed != null) _lastAppleAllowed = appleAllowed;
    }
    ref.listen(horizonOAuthOutcomeProvider, (_, next) {
      _handleDeepLinkOutcome(next);
    });
    final status = _lastStatus;
    final connected = status.connected && !status.needsReconnect;
    final needsReconnect = status.connected && status.needsReconnect;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceSm,
          LifeOSTokens.spaceMd,
          LifeOSTokens.spaceMd + bottomInset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: LifeOSTokens.spaceLg,
                height: LifeOSTokens.spaceUnit / 2,
                decoration: BoxDecoration(
                  color: muted,
                  borderRadius: BorderRadius.circular(LifeOSTokens.spaceUnit),
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      strings.calendarConnectionsTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.closeSheet,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            _GoogleSection(
              status: status,
              connected: connected,
              needsReconnect: needsReconnect,
              opening: _opening,
              waiting: _waiting,
              checking: _checking,
              disconnecting: _disconnecting,
              errorText: _errorCode == null
                  ? null
                  : strings.connectErrorFor(_errorCode!),
              onConnect: _connectGoogle,
              onCancel: _cancelWaiting,
              onCheck: () => unawaited(_pollStatus(manual: true)),
              onDisconnect: _disconnectGoogle,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            _AppleSection(
              caps: caps,
              allowed: _lastAppleAllowed,
              denied: _appleDenied,
              busy: _appleBusy,
              onAllow: _allowApple,
              onOpenSettings: _openSettings,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            _AutoBlockRow(
              onTap: () => unawaited(showHorizonAutoBlockPanel(context)),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.closeSheet,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            if (_notice != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: LifeOSTokens.spaceXs,
                ),
                child: Text(
                  _notice!,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Monochrome status icon + text used by provider rows.
class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Icon(icon, size: LifeOSTokens.spaceSm, color: color);
  }
}

class _GoogleSection extends StatelessWidget {
  const _GoogleSection({
    required this.status,
    required this.connected,
    required this.needsReconnect,
    required this.opening,
    required this.waiting,
    required this.checking,
    required this.disconnecting,
    required this.errorText,
    required this.onConnect,
    required this.onCancel,
    required this.onCheck,
    required this.onDisconnect,
  });

  final HorizonGoogleStatus status;
  final bool connected;
  final bool needsReconnect;
  final bool opening;
  final bool waiting;
  final bool checking;
  final bool disconnecting;
  final String? errorText;
  final VoidCallback onConnect;
  final VoidCallback onCancel;
  final VoidCallback onCheck;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final warningText = dark
        ? LifeOSTokens.statusWarning
        : LifeOSTokens.textPrimaryLight;
    final positiveIcon = dark
        ? LifeOSTokens.statusPositive
        : LifeOSTokens.pillarSpiritual;
    final body = theme.textTheme.bodyMedium?.copyWith(color: secondary);
    final detail = theme.textTheme.bodySmall?.copyWith(color: muted);

    final children = <Widget>[
      Row(
        children: [
          _StatusIcon(
            icon: connected
                ? Icons.check_circle_outline
                : needsReconnect
                ? Icons.error_outline
                : Icons.link_off,
            color: connected
                ? positiveIcon
                : needsReconnect
                ? LifeOSTokens.statusWarning
                : muted,
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Text(strings.googleTitle, style: theme.textTheme.titleSmall),
          ),
        ],
      ),
      const SizedBox(height: LifeOSTokens.spaceXs),
    ];

    if (connected) {
      final email = status.email;
      children.addAll([
        if (email != null)
          Text(strings.connectedAs(email), style: body)
        else
          Text(strings.connectorConnected, style: body),
        const SizedBox(height: LifeOSTokens.spaceXs / 2),
        Text(
          status.lastSyncAt == null
              ? strings.noSyncYet
              : strings.lastSync(
                  horizonClock(
                    status.lastSyncAt!,
                    isArabic: strings.isArabic,
                  ),
                ),
          style: detail,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.disconnectCta,
          onPressed: disconnecting ? null : onDisconnect,
        ),
      ]);
    } else if (needsReconnect) {
      children.addAll([
        Text(
          strings.tokenExpiredMessage,
          style: theme.textTheme.bodyMedium?.copyWith(color: warningText),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsButton(
          label: opening ? strings.openingGoogle : strings.connectGoogleCta,
          onPressed: opening ? null : onConnect,
        ),
      ]);
    } else if (waiting) {
      children.addAll([
        Row(
          children: [
            const SizedBox(
              width: LifeOSTokens.spaceSm,
              height: LifeOSTokens.spaceSm,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: LifeOSTokens.pillarHighlight,
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: Text(strings.waitingForBrowser, style: body),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: checking
              ? strings.checkingConnection
              : strings.checkConnection,
          onPressed: checking ? null : onCheck,
        ),
        LifeOsTextButton(label: strings.cancel, onPressed: onCancel),
      ]);
    } else {
      children.addAll([
        Text(strings.googleDisconnectedHint, style: body),
        if (errorText != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dark
                  ? LifeOSTokens.statusUrgent
                  : LifeOSTokens.textPrimaryLight,
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsButton(
          label: opening ? strings.openingGoogle : strings.connectGoogleCta,
          onPressed: opening ? null : onConnect,
        ),
      ]);
    }

    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _AppleSection extends StatelessWidget {
  const _AppleSection({
    required this.caps,
    required this.allowed,
    required this.denied,
    required this.busy,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final PlatformCapabilities caps;
  final bool allowed;
  final bool denied;
  final bool busy;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final positiveIcon = dark
        ? LifeOSTokens.statusPositive
        : LifeOSTokens.pillarSpiritual;
    final body = theme.textTheme.bodyMedium?.copyWith(color: secondary);
    final children = <Widget>[
      Row(
        children: [
          _StatusIcon(
            icon: allowed
                ? Icons.check_circle_outline
                : caps.canUseAppleCalendar
                ? Icons.calendar_today_outlined
                : Icons.info_outline,
            color: allowed ? positiveIcon : muted,
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Text(strings.appleTitle, style: theme.textTheme.titleSmall),
          ),
        ],
      ),
      const SizedBox(height: LifeOSTokens.spaceXs),
    ];
    if (!caps.canUseAppleCalendar) {
      children.add(Text(strings.appleUnavailable, style: body));
    } else if (allowed) {
      children.add(Text(strings.appleConnected, style: body));
    } else {
      children.addAll([
        Text(strings.appleDisconnectedHint, style: body),
        if (denied) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(strings.appleDenied, style: body),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.openSettingsCta,
            onPressed: onOpenSettings,
          ),
        ] else ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.appleAllowCta,
            onPressed: busy ? null : onAllow,
          ),
        ],
      ]);
    }
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _AutoBlockRow extends StatelessWidget {
  const _AutoBlockRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = HorizonStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Semantics(
      button: true,
      label: strings.autoBlockTitle,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    size: LifeOSTokens.spaceSm,
                    color: LifeOSTokens.pillarHighlight,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      strings.autoBlockTitle,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward,
                    size: LifeOSTokens.spaceSm,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
