import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Devices card (TASK-010 AC3 / Edit 1): the tenanted device list
/// with 1-tap remote sign-out. Mobile surfaces only (the Mac shows no scan or
/// list affordances of its own; Doc 09 v3.8).
///
/// Five states (Doc 01 §8-3): Loading shimmer rows; Empty guidance; Populated
/// device rows; Offline banner when a refresh/revoke cannot reach the server;
/// Error calm copy + 1-tap Retry.
class DevicesCard extends ConsumerStatefulWidget {
  /// Creates the devices card.
  const DevicesCard({super.key});

  @override
  ConsumerState<DevicesCard> createState() => _DevicesCardState();
}

class _DevicesCardState extends ConsumerState<DevicesCard> {
  Future<List<DeviceListItem>>? _devices;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _devices = ref.read(deviceGatewayProvider).list();
  }

  void _reload() {
    setState(() {
      _actionError = null;
      _devices = ref.read(deviceGatewayProvider).list();
    });
  }

  Future<void> _revoke(DeviceListItem device) async {
    final l10n = AppLocalizations.of(context);
    final name = device.deviceName ?? _platformLabel(l10n, device.platform);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.devicesRevokeTitle),
        content: Text(l10n.devicesRevokeBody(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.confirmPairingCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.devicesRevokeAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(deviceGatewayProvider).revoke(device.deviceId);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.devicesRevokedSnack(name))));
      _reload();
    } on Object {
      if (mounted) {
        setState(() => _actionError = l10n.devicesRevokeFailed);
      }
    }
  }

  String _platformLabel(AppLocalizations l10n, String platform) =>
      switch (platform) {
        'macos' => l10n.devicePlatformMac,
        'android' => l10n.devicePlatformAndroid,
        _ => l10n.devicePlatformIos,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<List<DeviceListItem>>(
      future: _devices,
      builder: (context, snapshot) {
        final children = <Widget>[];
        if (snapshot.connectionState == ConnectionState.waiting) {
          children.addAll(const [
            LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
            SizedBox(height: LifeOSTokens.spaceXs),
            LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
          ]);
        } else if (snapshot.hasError) {
          children.add(
            ErrorStateView(
              title: l10n.devicesErrorTitle,
              message: l10n.errorMessage,
              retryLabel: l10n.retry,
              onRetry: _reload,
            ),
          );
        } else {
          final devices = snapshot.data ?? const <DeviceListItem>[];
          if (devices.isEmpty) {
            children.add(
              Text(
                l10n.devicesEmptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            );
          } else {
            for (final device in devices) {
              final name =
                  device.deviceName ?? _platformLabel(l10n, device.platform);
              final revoked = device.revokedAt != null;
              children.add(
                Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      device.platform == 'macos'
                          ? Icons.laptop_mac_outlined
                          : Icons.smartphone_outlined,
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                    title: Text(name),
                    subtitle: Text(
                      '${_platformLabel(l10n, device.platform)} · '
                      '${revoked ? l10n.devicesRevoked : l10n.devicesActive}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                    trailing: revoked
                        ? null
                        : TextButton(
                            onPressed: () => _revoke(device),
                            child: Text(l10n.devicesRevokeAction),
                          ),
                  ),
                ),
              );
            }
          }
        }
        if (_actionError != null) {
          children.addAll([
            const SizedBox(height: LifeOSTokens.spaceXs),
            ErrorStateView(
              title: l10n.settingsErrorTitle,
              message: _actionError!,
              retryLabel: l10n.retry,
              onRetry: () => setState(() => _actionError = null),
            ),
          ]);
        }
        return LifeOsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.devicesTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: LifeOSTokens.spaceXs),
              ...children,
            ],
          ),
        );
      },
    );
  }
}
