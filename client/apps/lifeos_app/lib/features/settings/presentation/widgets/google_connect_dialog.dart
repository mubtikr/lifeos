/// Google Calendar OAuth connect dialog (multi-account support).
///
/// Opens the consent URL in the external browser, polls the connectors list
/// while the browser is open, and closes automatically as soon as a new
/// Google connection appears. If the browser cannot be launched it falls back
/// to a copyable link instead of failing silently.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/data/external_url_launcher.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/l10n/settings_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the Google connect flow for [url]; resolves `true` when a new Google
/// connection id appears in the connectors list.
Future<bool> showGoogleConnectDialog({
  required BuildContext context,
  required SettingsGateway gateway,
  required String url,
  required Set<String> existingConnectionIds,
}) async {
  final connected = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _GoogleConnectDialog(
      gateway: gateway,
      url: url,
      existingConnectionIds: existingConnectionIds,
    ),
  );
  return connected ?? false;
}

class _GoogleConnectDialog extends ConsumerStatefulWidget {
  const _GoogleConnectDialog({
    required this.gateway,
    required this.url,
    required this.existingConnectionIds,
  });

  final SettingsGateway gateway;
  final String url;
  final Set<String> existingConnectionIds;

  @override
  ConsumerState<_GoogleConnectDialog> createState() =>
      _GoogleConnectDialogState();
}

class _GoogleConnectDialogState extends ConsumerState<_GoogleConnectDialog>
    with WidgetsBindingObserver {
  static const _pollInterval = Duration(seconds: 3);

  Timer? _timer;
  bool _launchAttempted = false;
  bool _launched = false;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_launch());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _launched) {
      unawaited(_check());
    }
  }

  Future<void> _launch() async {
    final uri = Uri.tryParse(widget.url);
    var launched = false;
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      launched = await ref
          .read(externalUrlLauncherProvider)
          .launchExternal(uri);
    }
    if (!mounted) return;
    setState(() {
      _launchAttempted = true;
      _launched = launched;
    });
    if (launched) {
      _timer ??= Timer.periodic(_pollInterval, (_) => unawaited(_check()));
    }
  }

  Future<void> _check() async {
    if (_polling) return;
    _polling = true;
    try {
      final rows = await widget.gateway.fetchConnectors();
      final google = rows
          .where((row) => row.id == 'google-calendar' && row.connected)
          .toList(growable: false);
      final hasNew = google.any((row) {
        final id = row.connectorId;
        if (id == null || id.isEmpty) {
          return google.length > widget.existingConnectionIds.length;
        }
        return !widget.existingConnectionIds.contains(id);
      });
      if (!hasNew || !mounted) return;
      _timer?.cancel();
      Navigator.of(context).pop(true);
    } on Object {
      // Transient failures while the browser is open are expected.
    } finally {
      _polling = false;
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.url));
    if (!mounted) return;
    final strings = SettingsStrings.of(context);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(strings.linkCopied)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = SettingsStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final launched = _launched;
    return AlertDialog(
      title: Text(strings.connectDialogTitle(strings.connectorGoogleCalendar)),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_launchAttempted)
                Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Expanded(
                      child: Text(
                        strings.connectDialogBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ),
                  ],
                )
              else if (launched)
                Text(
                  strings.googleConnectWaiting,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: secondary,
                  ),
                )
              else ...[
                Text(
                  strings.googleConnectLaunchFailed,
                  style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                SelectableText(widget.url),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (launched)
          TextButton(
            key: const ValueKey<String>('settings-google-connect-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          )
        else if (_launchAttempted) ...[
          TextButton(
            key: const ValueKey<String>('settings-google-connect-close'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.close),
          ),
          TextButton(
            key: const ValueKey<String>('settings-connector-copy-link'),
            onPressed: _copy,
            child: Text(strings.copyLink),
          ),
        ] else
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
      ],
    );
  }
}
