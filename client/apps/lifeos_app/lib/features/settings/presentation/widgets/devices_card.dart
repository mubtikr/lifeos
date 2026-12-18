import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeos_app/features/settings/data/export_delivery.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:lifeos_app/features/settings/l10n/settings_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Devices card (T-W7-01): every platform (iPhone/iPad, Android,
/// Mac, Windows), current-device marker, last seen time, 1-tap rename and
/// remote sign-out. Shown on mobile and desktop alike.
///
/// Five states (Doc 01 §8-3): Loading shimmer rows; Empty guidance; Populated
/// device rows; Offline banner when a refresh fails without connectivity;
/// Error calm copy + real one-tap Retry.
class DevicesCard extends ConsumerStatefulWidget {
  /// Creates the devices card.
  const DevicesCard({super.key});

  @override
  ConsumerState<DevicesCard> createState() => _DevicesCardState();
}

class _DevicesCardState extends ConsumerState<DevicesCard> {
  List<ManagedDevice> _devices = const [];
  bool _loading = true;
  bool _offline = false;
  String? _loadError;
  String? _actionError;
  String? _busyId;
  Future<void> Function()? _retryAction;

  SettingsGateway get _gateway => ref.read(settingsGatewayProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _actionError = null;
    });
    try {
      final rows = await _gateway.listDevices();
      if (!mounted) return;
      setState(() {
        _devices = rows;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      final failure = classifySettingsError(error);
      setState(() {
        _loading = false;
        _offline = failure.kind == SettingsFailureKind.offline;
        _loadError = SettingsStrings.of(context).devicesErrorBody;
      });
    }
  }

  String _displayName(SettingsStrings strings, ManagedDevice device) {
    final name = device.deviceName;
    if (name != null && name.isNotEmpty) return name;
    return strings.devicePlatform(device.platform);
  }

  String? _lastSeen(SettingsStrings strings, ManagedDevice device) {
    final raw = device.lastSeenAt;
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    try {
      final locale = strings.isArabic ? 'ar' : 'en';
      final formatted = DateFormat.yMMMd(
        locale,
      ).add_Hm().format(parsed.toLocal());
      return strings.deviceLastSeen(formatted);
    } on Object {
      return strings.deviceLastSeen(raw);
    }
  }

  Future<void> _rename(ManagedDevice device) async {
    final strings = SettingsStrings.of(context);
    final updated = await showDialog<ManagedDevice>(
      context: context,
      builder: (dialogContext) => _RenameDeviceDialog(
        strings: strings,
        initialName: device.deviceName ?? '',
        platformLabel: strings.devicePlatform(device.platform),
        onSave: (name) => _gateway.renameDevice(device.deviceId, name),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _devices = [
        for (final row in _devices)
          if (row.deviceId == updated.deviceId)
            updated.copyWithName(
              updated.deviceName ?? _displayName(strings, device),
            )
          else
            row,
      ];
      _actionError = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            strings.deviceRenamed(
              updated.deviceName ?? _displayName(strings, device),
            ),
          ),
        ),
      );
  }

  Future<void> _revoke(ManagedDevice device) async {
    final strings = SettingsStrings.of(context);
    final name = _displayName(strings, device);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.deviceRevokeTitle),
        content: Text(strings.deviceRevokeBody(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            key: const ValueKey<String>('devices-revoke-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.deviceRevokeAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _revokeConfirmed(device);
  }

  Future<void> _revokeConfirmed(ManagedDevice device) async {
    final strings = SettingsStrings.of(context);
    final name = _displayName(strings, device);
    setState(() {
      _busyId = device.deviceId;
      _actionError = null;
      _retryAction = null;
    });
    try {
      await _gateway.revokeDevice(device.deviceId);
      if (!mounted) return;
      setState(() {
        _busyId = null;
        _devices = [
          for (final row in _devices)
            if (row.deviceId == device.deviceId) row.copyWithRevoked() else row,
        ];
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(strings.deviceRevokedSnack(name))),
        );
    } on Object catch (error) {
      if (!mounted) return;
      final failure = classifySettingsError(error);
      final localized = strings.serverCode(failure.code);
      setState(() {
        _busyId = null;
        if (failure.kind == SettingsFailureKind.offline) _offline = true;
        _actionError = localized ?? strings.deviceRevokeFailed(name);
        _retryAction = () => _revokeConfirmed(device);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SettingsStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.devicesTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        strings.devicesSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            if (_loading) ...[
              const LoadingShimmer(height: 56),
              const SizedBox(height: LifeOSTokens.spaceXs),
              const LoadingShimmer(height: 56),
            ] else if (_loadError != null) ...[
              ErrorStateView(
                title: strings.devicesErrorTitle,
                message: _loadError!,
                retryLabel: strings.retry,
                onRetry: _load,
              ),
            ] else if (_devices.isEmpty) ...[
              Text(
                strings.devicesEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LifeOsTextButton(label: strings.retry, onPressed: _load),
              ),
            ] else ...[
              if (_offline) ...[
                OfflineBanner(message: strings.offlineBanner),
                const SizedBox(height: LifeOSTokens.spaceXs),
              ],
              for (var i = 0; i < _devices.length; i++) ...[
                _deviceRow(context, strings, _devices[i]),
                if (i != _devices.length - 1) const Divider(height: 1),
              ],
              if (_actionError != null) ...[
                const SizedBox(height: LifeOSTokens.spaceSm),
                ErrorStateView(
                  key: const ValueKey<String>('devices-action-error'),
                  title: strings.errorTitle,
                  message: _actionError!,
                  retryLabel: _retryAction != null
                      ? strings.retry
                      : strings.close,
                  onRetry: _retryAction != null
                      ? () => _retryAction!.call()
                      : () => setState(() {
                          _actionError = null;
                          _retryAction = null;
                        }),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _deviceRow(
    BuildContext context,
    SettingsStrings strings,
    ManagedDevice device,
  ) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final name = _displayName(strings, device);
    final platformLabel = strings.devicePlatform(device.platform);
    final lastSeen = _lastSeen(strings, device);
    final status = device.isActive
        ? strings.deviceActive
        : strings.deviceRevoked;
    final subtitleParts = <String>[
      platformLabel,
      if (device.isActive) status else strings.deviceRevoked,
      if (lastSeen != null) lastSeen,
    ];
    final busy = _busyId == device.deviceId;
    final icon = switch (device.platform.toLowerCase()) {
      'macos' || 'mac' => Icons.laptop_mac_outlined,
      'windows' => Icons.desktop_windows_outlined,
      'android' => Icons.phone_android_outlined,
      'ios' || 'iphone' || 'ipad' => Icons.phone_iphone_outlined,
      _ => Icons.devices_other_outlined,
    };
    return Padding(
      key: ValueKey<String>('device-row-${device.deviceId}'),
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 2),
            child: Icon(icon, color: secondary),
          ),
          const SizedBox(width: LifeOSTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: LifeOSTokens.spaceXs,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name, style: theme.textTheme.bodyLarge),
                    if (device.isCurrent)
                      _DeviceTag(label: strings.deviceThisDevice),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondary,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            if (device.isActive)
              IconButton(
                key: ValueKey<String>('device-rename-${device.deviceId}'),
                tooltip: strings.renameDevice,
                onPressed: _busyId == null ? () => _rename(device) : null,
                icon: Icon(Icons.edit_outlined, color: secondary, size: 20),
                constraints: const BoxConstraints(
                  minWidth: LifeOSTokens.spaceTouchTarget,
                  minHeight: LifeOSTokens.spaceTouchTarget,
                ),
              ),
            if (device.isActive && !device.isCurrent)
              TextButton(
                key: ValueKey<String>('device-revoke-${device.deviceId}'),
                onPressed: _busyId == null ? () => _revoke(device) : null,
                child: Text(strings.deviceRevokeAction),
              ),
          ],
        ],
      ),
    );
  }
}

class _DeviceTag extends StatelessWidget {
  const _DeviceTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarSpiritual.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        border: Border.all(color: LifeOSTokens.pillarSpiritual),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: dark
                ? LifeOSTokens.textPrimaryDark
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}

class _RenameDeviceDialog extends StatefulWidget {
  const _RenameDeviceDialog({
    required this.strings,
    required this.initialName,
    required this.platformLabel,
    required this.onSave,
  });

  final SettingsStrings strings;
  final String initialName;
  final String platformLabel;
  final Future<ManagedDevice> Function(String name) onSave;

  @override
  State<_RenameDeviceDialog> createState() => _RenameDeviceDialogState();
}

class _RenameDeviceDialogState extends State<_RenameDeviceDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _controller.text.trim();
    final strings = widget.strings;
    if (name.isEmpty) {
      setState(() => _error = strings.renameEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.onSave(name);
      if (mounted) Navigator.of(context).pop(updated);
    } on Object catch (error) {
      if (!mounted) return;
      final failure = classifySettingsError(error);
      setState(() {
        _busy = false;
        _error = strings.serverCode(failure.code) ?? strings.renameFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.renameDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey<String>('device-rename-field'),
            controller: _controller,
            autofocus: true,
            enabled: !_busy,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: strings.deviceNameLabel,
              hintText: widget.platformLabel,
            ),
            onSubmitted: (_) => _save(),
          ),
          if (_error != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        TextButton(
          key: const ValueKey<String>('device-rename-save'),
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(strings.save),
        ),
      ],
    );
  }
}
