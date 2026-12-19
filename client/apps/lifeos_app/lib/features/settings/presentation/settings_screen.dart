import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/choice_row.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/mcp_hub_panel.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/sensory_nodes_panel.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/data/export_delivery.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:lifeos_app/features/settings/l10n/settings_strings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/features/settings/presentation/widgets/clickup_connect_sheet.dart';
import 'package:lifeos_app/features/settings/presentation/widgets/devices_card.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_location_store.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_preferences.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

const _graceModeKey = 'settings.grace_mode';
const _biometricLockKey = 'settings.biometric_lock';
const _appVersion = '1.0.0';

/// Settings rail categories (desktop two-pane) / scroll sections (mobile).
enum SettingsSection {
  /// Identity, sign out.
  account,

  /// Grace Mode, Prayer Auto-Pause + location consent.
  focusGrace,

  /// Appearance (theme) + Language.
  appearance,

  /// Google Calendar + ClickUp connectors.
  connectors,

  /// Biometric app lock, devices, export.
  privacy,

  /// Memory Inspector entry + data overview.
  dataMemory,

  /// Version + about copy.
  about,
}

class _ActionError {
  const _ActionError(this.message, {this.onRetry});

  final String message;
  final Future<void> Function()? onRetry;
}

/// Settings shell (T-W7-01): grouped mobile sections, desktop two-pane
/// categories rail, account identity + sign out, Focus & Grace wired to the
/// backend, Prayer Auto-Pause with location consent, connectors, privacy &
/// security (biometric lock, devices, export with share sheet), data & memory,
/// about, and a separate Danger zone for account deletion.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates the settings shell.
  const SettingsScreen({this.isOffline = false, super.key});

  /// True when the device has no network (host-provided initial hint).
  final bool isOffline;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  SettingsSection _section = SettingsSection.account;
  bool _loading = true;
  bool _offline = false;

  String? _accountEmail;
  bool _signOutBusy = false;

  bool _grace = false;
  bool _graceBusy = false;

  bool _prayer = false;
  bool _prayerBusy = false;
  bool _prayerFailed = false;

  bool _biometricAvailable = false;
  bool _biometricLock = false;
  bool _biometricBusy = false;

  List<ConnectorStatus> _connectors = const [];
  bool _connectorsLoading = true;
  bool _connectorsFailed = false;
  String? _connectorBusyId;

  ExportSummary? _exportSummary;
  bool _exportBusy = false;

  int? _memoryCount;
  bool _deleteBusy = false;

  _ActionError? _error;

  @override
  void initState() {
    super.initState();
    _offline = widget.isOffline;
    _load();
  }

  SettingsGateway get _gateway => ref.read(settingsGatewayProvider);

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  Future<void> _load() async {
    final gateway = _gateway;
    var offline = widget.isOffline;

    // Local persistence first (never blocks on the network).
    var localGrace = false;
    var localLock = false;
    var biometricAvailable = false;
    try {
      final db = await ref
          .read(lifeOsDatabaseProvider.future)
          .timeout(const Duration(seconds: 2));
      localGrace = (await db.readPayload(_graceModeKey)) == 'true';
      localLock = (await db.readPayload(_biometricLockKey)) == 'true';
    } on Object {
      // Safe defaults keep the screen usable when the cache cannot open.
    }
    try {
      biometricAvailable = await ref
          .read(localAuthGateProvider)
          .isBiometricAvailable();
    } on Object {
      biometricAvailable = false;
    }

    // Session email fallback from the Keychain cache.
    String? email;
    try {
      email = await ref.read(authSessionProvider).accountEmail();
    } on Object {
      email = null;
    }

    var grace = localGrace;
    var prayer = false;
    var prayerFailed = false;
    List<ConnectorStatus>? connectors;
    ExportSummary? summary;
    int? memoryCount;

    Future<void> track(Future<void> Function() action) async {
      try {
        await action();
      } on SettingsFailure catch (failure) {
        if (failure.kind == SettingsFailureKind.offline) offline = true;
      } on Object {
        // A single section failing never blanks the whole screen.
      }
    }

    await Future.wait([
      track(() async {
        final remote = await gateway.fetchAccountEmail();
        if (remote != null && remote.isNotEmpty) email = remote;
      }),
      track(() async {
        final remote = await gateway.fetchGraceMode();
        if (remote != null) grace = remote;
      }),
      track(() async {
        try {
          prayer = await gateway.fetchPrayerAutoPause();
        } on Object {
          prayerFailed = true;
          rethrow;
        }
      }),
      track(() async {
        connectors = await gateway.fetchConnectors();
      }),
      track(() async {
        summary = await gateway.fetchExportSummary();
      }),
      track(() async {
        memoryCount = await gateway.fetchMemoryCount();
      }),
    ]);

    if (connectors != null) {
      await _writeLocal(_graceModeKey, grace.toString());
    } else {
      // Grace chosen optimistically from cache; persist only if we loaded.
      await _writeLocal(_graceModeKey, grace.toString());
    }
    if (!mounted) return;
    setState(() {
      _offline = offline;
      _accountEmail = email;
      _grace = grace;
      _prayer = prayer;
      _prayerFailed = prayerFailed;
      _biometricAvailable = biometricAvailable;
      _biometricLock = localLock;
      _connectors = connectors ?? _defaultConnectors();
      _connectorsFailed = connectors == null;
      _connectorsLoading = false;
      _exportSummary = summary;
      _memoryCount = memoryCount;
      _loading = false;
    });
    if (!prayerFailed) {
      try {
        await ref.read(prayerPreferencesProvider.future);
        await ref
            .read(prayerPreferencesProvider.notifier)
            .setAutoPauseEnabled(prayer);
      } on Object {
        // Preference mirror is best-effort; the server value still wins.
      }
    }
  }

  List<ConnectorStatus> _defaultConnectors() => const [
    ConnectorStatus(id: 'google-calendar', connected: false),
    ConnectorStatus(id: 'clickup', connected: false),
  ];

  Future<void> _writeLocal(String key, String value) async {
    try {
      final db = await ref
          .read(lifeOsDatabaseProvider.future)
          .timeout(const Duration(seconds: 2));
      await db.writePayload(key, value);
    } on Object {
      // Cache unavailable: the in-memory toggle still applies for this visit.
    }
  }

  // ---------------------------------------------------------------------------
  // Feedback helpers
  // ---------------------------------------------------------------------------

  void _snack(String message, {String? actionLabel, VoidCallback? onAction}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(label: actionLabel, onPressed: onAction)
              : null,
        ),
      );
  }

  void _errorFrom(
    Object error,
    SettingsStrings strings, {
    Future<void> Function()? retry,
  }) {
    final failure = classifySettingsError(error);
    final localizedCode = strings.serverCode(failure.code);
    final message =
        localizedCode ??
        (failure.detail != null && failure.detail!.isNotEmpty
            ? failure.detail!
            : strings.errorTitle);
    if (!mounted) return;
    setState(() {
      if (failure.kind == SettingsFailureKind.offline) _offline = true;
      _error = _ActionError(message, onRetry: retry);
    });
  }

  // ---------------------------------------------------------------------------
  // Account
  // ---------------------------------------------------------------------------

  Future<void> _signOut() async {
    final strings = SettingsStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.signOutConfirmTitle),
        content: Text(strings.signOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            key: const ValueKey<String>('settings-sign-out-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.signOutConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _signOutBusy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).signOut();
      if (!mounted) return;
      setState(() => _signOutBusy = false);
      GoRouter.maybeOf(context)?.go('/login');
    } on Object catch (error) {
      if (mounted) {
        setState(() => _signOutBusy = false);
        _errorFrom(error, strings, retry: _signOut);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Focus & Grace / prayer
  // ---------------------------------------------------------------------------

  Future<void> _setGrace(bool value, {bool allowUndo = true}) async {
    if (_graceBusy) return;
    final previous = _grace;
    setState(() {
      _grace = value;
      _graceBusy = true;
      _error = null;
    });
    await _writeLocal(_graceModeKey, value.toString());
    try {
      await _gateway.setGraceMode(value);
      if (!mounted) return;
      setState(() => _graceBusy = false);
      final strings = SettingsStrings.of(context);
      _snack(
        value ? strings.graceEnabledSnack : strings.graceDisabledSnack,
        actionLabel: allowUndo ? strings.undo : null,
        onAction: allowUndo
            ? () => _setGrace(previous, allowUndo: false)
            : null,
      );
    } on Object catch (error) {
      if (!mounted) return;
      await _writeLocal(_graceModeKey, previous.toString());
      if (!mounted) return;
      setState(() {
        _grace = previous;
        _graceBusy = false;
      });
      _errorFrom(
        error,
        SettingsStrings.of(context),
        retry: () => _setGrace(value),
      );
    }
  }

  Future<void> _setPrayerAutoPause(bool value) async {
    if (_prayerBusy) return;
    final previous = _prayer;
    setState(() {
      _prayer = value;
      _prayerBusy = true;
      _prayerFailed = false;
      _error = null;
    });
    try {
      final enabled = await _gateway.setPrayerAutoPause(value);
      if (!mounted) return;
      try {
        await ref.read(prayerPreferencesProvider.future);
        final prefs = ref.read(prayerPreferencesProvider.notifier);
        if (enabled) {
          await prefs.setAutoPauseEnabled(true);
        } else {
          await prefs.disableAutoPause();
        }
      } on Object {
        // Preference mirror is best-effort; the server toggle already saved.
      }
      if (!mounted) return;
      setState(() {
        _prayer = enabled;
        _prayerBusy = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _prayer = previous;
        _prayerBusy = false;
      });
      _errorFrom(
        error,
        SettingsStrings.of(context),
        retry: () => _setPrayerAutoPause(value),
      );
    }
  }

  Future<void> _retryPrayer() async {
    setState(() {
      _prayerFailed = false;
      _prayerBusy = true;
    });
    try {
      final enabled = await _gateway.fetchPrayerAutoPause();
      if (!mounted) return;
      setState(() {
        _prayer = enabled;
        _prayerBusy = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _prayerFailed = true;
        _prayerBusy = false;
      });
      _errorFrom(error, SettingsStrings.of(context), retry: _retryPrayer);
    }
  }

  Future<void> _choosePrayerCity() async {
    final strings = SettingsStrings.of(context);
    final selected = await showDialog<LifeOsCity>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.cityDialogTitle),
        contentPadding: const EdgeInsetsDirectional.only(
          top: LifeOSTokens.spaceSm,
        ),
        content: SizedBox(
          width: 320,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: lifeOsCities.length,
            itemBuilder: (context, index) {
              final city = lifeOsCities[index];
              return ListTile(
                key: ValueKey<String>('settings-city-${city.id}'),
                title: Text(strings.isArabic ? city.nameAr : city.nameEn),
                onTap: () => Navigator.of(dialogContext).pop(city),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    await _savePrayerLocation(selected);
  }

  Future<void> _savePrayerLocation(LifeOsCity city) async {
    setState(() {
      _error = null;
    });
    try {
      await _gateway.setPrayerLocation(
        latitude: city.latitude,
        longitude: city.longitude,
        utcOffsetSeconds: city.utcOffsetSeconds,
      );
      await ref.read(selectedPrayerCityProvider.notifier).select(city);
      try {
        await ref.read(prayerPreferencesProvider.future);
        final prefs = ref.read(prayerPreferencesProvider.notifier);
        await prefs.setLocationConsent(true);
        if (_prayer) await prefs.setAutoPauseEnabled(true);
      } on Object {
        // Preference mirror is best-effort; the server location already saved.
      }
      if (!mounted) return;
      _snack(SettingsStrings.of(context).locationSaved);
    } on Object catch (error) {
      if (!mounted) return;
      _errorFrom(
        error,
        SettingsStrings.of(context),
        retry: () => _savePrayerLocation(city),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Appearance
  // ---------------------------------------------------------------------------

  Future<void> _setTheme(ThemeMode mode) =>
      ref.read(appSettingsProvider.notifier).setThemeMode(mode);

  Future<void> _setLocale(LocalePreference preference) =>
      ref.read(appSettingsProvider.notifier).setLocalePreference(preference);

  // ---------------------------------------------------------------------------
  // Biometric lock
  // ---------------------------------------------------------------------------

  Future<void> _setBiometricLock(bool value) async {
    if (_biometricBusy) return;
    final previous = _biometricLock;
    final strings = SettingsStrings.of(context);
    if (value) {
      setState(() => _biometricBusy = true);
      var confirmed = false;
      try {
        confirmed = await ref
            .read(localAuthGateProvider)
            .authenticate(strings.biometricPromptReason);
      } on Object {
        confirmed = false;
      }
      if (!mounted) return;
      setState(() => _biometricBusy = false);
      if (!confirmed) return;
    }
    setState(() {
      _biometricLock = value;
      _biometricBusy = true;
      _error = null;
    });
    await _writeLocal(_biometricLockKey, value.toString());
    if (!mounted) return;
    setState(() => _biometricBusy = false);
    if (!value && previous) return;
  }

  // ---------------------------------------------------------------------------
  // Connectors
  // ---------------------------------------------------------------------------

  Future<void> _reloadConnectors() async {
    setState(() {
      _connectorsLoading = true;
      _connectorsFailed = false;
      _error = null;
    });
    try {
      final rows = await _gateway.fetchConnectors();
      if (!mounted) return;
      setState(() {
        _connectors = rows;
        _connectorsLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _connectorsFailed = true;
        _connectorsLoading = false;
        _connectors = _defaultConnectors();
      });
      final failure = classifySettingsError(error);
      if (failure.kind == SettingsFailureKind.offline) {
        setState(() => _offline = true);
      }
    }
  }

  Future<void> _connect(String id) async {
    if (_connectorBusyId != null) return;
    if (id == 'clickup') {
      await _connectClickUp();
      return;
    }
    final strings = SettingsStrings.of(context);
    setState(() {
      _connectorBusyId = id;
      _error = null;
    });
    try {
      final url = await _gateway.connectorAuthorizeUrl(id);
      if (!mounted) return;
      setState(() => _connectorBusyId = null);
      if (url == null) {
        _snack(strings.connectorUnavailable);
        return;
      }
      final name = id == 'google-calendar'
          ? strings.connectorGoogleCalendar
          : strings.connectorClickUp;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.connectDialogTitle(name)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.connectDialogBody),
              const SizedBox(height: LifeOSTokens.spaceSm),
              SelectableText(url),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.close),
            ),
            TextButton(
              key: const ValueKey<String>('settings-connector-copy-link'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (!context.mounted) return;
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                _snack(strings.linkCopied);
              },
              child: Text(strings.copyLink),
            ),
          ],
        ),
      );
      if (mounted) await _reloadConnectors();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _connectorBusyId = null);
      _errorFrom(error, strings, retry: () => _connect(id));
    }
  }

  Future<void> _connectClickUp() async {
    final strings = SettingsStrings.of(context);
    final existingTags = <String>{
      for (final row in _connectors)
        if (row.id == 'clickup' &&
            row.connected &&
            (row.workspaceTag ?? '').isNotEmpty)
          row.workspaceTag!,
    };
    final connected = await showClickUpConnectSheet(
      context: context,
      gateway: _gateway,
      existingTags: existingTags,
    );
    if (!mounted || !connected) return;
    await _reloadConnectors();
    if (!mounted) return;
    _snack(strings.clickupConnectedSnack);
  }

  Future<void> _syncClickUp(ConnectorStatus row) async {
    final connectorId = row.connectorId;
    if (_connectorBusyId != null ||
        connectorId == null ||
        connectorId.isEmpty) {
      return;
    }
    final strings = SettingsStrings.of(context);
    setState(() {
      _connectorBusyId = 'sync:$connectorId';
      _error = null;
    });
    try {
      await _gateway.syncClickUpWorkspace(connectorId);
      if (!mounted) return;
      setState(() => _connectorBusyId = null);
      await _reloadConnectors();
      if (!mounted) return;
      _snack(strings.connectorSynced);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _connectorBusyId = null);
      _errorFrom(error, strings, retry: () => _syncClickUp(row));
    }
  }

  Future<void> _disconnect(ConnectorStatus row) async {
    if (_connectorBusyId != null) return;
    final strings = SettingsStrings.of(context);
    final providerName = row.id == 'google-calendar'
        ? strings.connectorGoogleCalendar
        : strings.connectorClickUp;
    final accountLabel = row.accountLabel?.trim() ?? '';
    final name = accountLabel.isNotEmpty ? accountLabel : providerName;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.disconnectDialogTitle(name)),
        content: Text(strings.disconnectDialogBody(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            key: const ValueKey<String>(
              'settings-connector-disconnect-confirm',
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.disconnect),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _connectorBusyId = 'disconnect:${row.connectorId ?? row.id}';
      _error = null;
    });
    try {
      final connectorId = row.connectorId;
      if (row.id == 'clickup' &&
          connectorId != null &&
          connectorId.isNotEmpty) {
        await _gateway.disconnectClickUpWorkspace(connectorId);
      } else if (row.id == 'google-calendar' &&
          connectorId != null &&
          connectorId.isNotEmpty) {
        await _gateway.disconnectGoogleConnection(connectorId);
      } else {
        await _gateway.disconnectConnector(row.id);
      }
      if (!mounted) return;
      setState(() => _connectorBusyId = null);
      await _reloadConnectors();
      if (!mounted) return;
      _snack(strings.disconnectedSnack(name));
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _connectorBusyId = null);
      _errorFrom(error, strings, retry: () => _disconnect(row));
    }
  }

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  Future<void> _export() async {
    if (_exportBusy) return;
    final strings = SettingsStrings.of(context);
    setState(() {
      _exportBusy = true;
      _error = null;
    });
    try {
      final data = await ref.read(accountGatewayProvider).exportAllData();
      final file = await ref.read(exportDeliveryProvider).save(data);
      if (!mounted) return;
      setState(() => _exportBusy = false);
      final records = _exportSummary?.records ?? _countRecords(data);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _ExportResultDialog(
          strings: strings,
          file: file,
          records: records,
          delivery: ref.read(exportDeliveryProvider),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _exportBusy = false);
      _errorFrom(error, strings, retry: _export);
    }
  }

  int _countRecords(Object? data) {
    if (data is List) return data.length;
    if (data is Map) {
      var total = 0;
      for (final value in data.values) {
        if (value is List) total += value.length;
        if (value is Map) {
          for (final inner in value.values) {
            if (inner is List) total += inner.length;
          }
        }
      }
      return total;
    }
    return 0;
  }

  // ---------------------------------------------------------------------------
  // Delete account
  // ---------------------------------------------------------------------------

  Future<void> _confirmDelete() async {
    if (_deleteBusy) return;
    final strings = SettingsStrings.of(context);
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _DeleteAccountDialog(
        strings: strings,
        onConfirm: () async {
          await ref.read(accountGatewayProvider).deleteAccount();
          try {
            final db = await ref.read(lifeOsDatabaseProvider.future);
            await db.clearAll();
          } on Object {
            // Local cache clearing is best-effort after the server deletion.
          }
          await ref.read(authSessionProvider).clear();
          await ref.read(authControllerProvider.notifier).signOut();
        },
      ),
    );
    if (deleted != true || !mounted) return;
    setState(() => _deleteBusy = false);
    GoRouter.maybeOf(context)?.go('/login');
  }

  // ---------------------------------------------------------------------------
  // Sections
  // ---------------------------------------------------------------------------

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) =>
      LifeOsSurface(
        padding:
            padding ?? const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Material(type: MaterialType.transparency, child: child),
      );

  Widget _sectionHeader(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: LifeOSTokens.spaceSm,
        bottom: LifeOSTokens.spaceXs,
        start: LifeOSTokens.spaceXs,
      ),
      child: Text(
        title,
        style: theme.textTheme.labelMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Key? key,
    bool destructive = false,
    Color? iconColor,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final resolvedIcon = iconColor ?? secondary;
    final titleColor = destructive
        ? (dark ? LifeOSTokens.statusUrgent : LifeOSTokens.textPrimaryLight)
        : null;
    return ListTile(
      key: key,
      contentPadding: EdgeInsets.zero,
      minTileHeight: LifeOSTokens.spaceTouchTarget,
      leading: Icon(icon, color: resolvedIcon),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(color: titleColor),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
      trailing: trailing,
      onTap: onTap,
      enabled: onTap != null || trailing != null,
    );
  }

  List<Widget> _accountWidgets(SettingsStrings strings) {
    final l10n = AppLocalizations.of(context);
    final caps = ref.watch(platformCapabilitiesProvider);
    final secondary = LifeOsTheme.secondaryText(Theme.of(context).brightness);
    final email = _accountEmail;
    return [
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(
              icon: Icons.person_outline,
              title: email == null || email.isEmpty
                  ? strings.sectionAccount
                  : strings.signedInAs(email),
              subtitle: email == null || email.isEmpty
                  ? strings.accountEmailUnknown
                  : null,
            ),
            const Divider(height: 1),
            _row(
              key: const ValueKey<String>('settings-sign-out'),
              icon: Icons.logout,
              title: _signOutBusy ? '${strings.signOut}…' : strings.signOut,
              onTap: _signOutBusy ? null : _signOut,
              trailing: _signOutBusy
                  ? const SizedBox(
                      width: LifeOSTokens.spaceTouchTarget,
                      child: LoadingShimmer(height: LifeOSTokens.spaceMd),
                    )
                  : Icon(
                      Icons.chevron_right,
                      color: LifeOsTheme.secondaryText(
                        Theme.of(context).brightness,
                      ),
                    ),
            ),
            if (caps.canScanPairingQr) ...[
              const Divider(height: 1),
              _row(
                key: const ValueKey<String>('settings-pair-mac'),
                icon: Icons.devices_outlined,
                title: l10n.authPairDevice,
                subtitle: l10n.settingsPairSubtitle,
                onTap: () => context.push('/pair'),
                trailing: Icon(Icons.chevron_right, color: secondary),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _focusGraceWidgets(SettingsStrings strings) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final caps = ref.watch(platformCapabilitiesProvider);
    final shieldStrings = FocusShieldStrings.of(context);
    final shieldSupported = ref.watch(focusShieldSupportedProvider);
    final selectedCity = ref.watch(selectedPrayerCityProvider).value;
    return [
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(
              key: const ValueKey<String>('settings-focus-shield'),
              icon: Icons.shield_outlined,
              title: shieldStrings.settingsTitle,
              subtitle: shieldSupported
                  ? shieldStrings.settingsSubtitle
                  : shieldStrings.settingsSubtitleUnsupported,
              onTap: () => context.push(BypassFlowScreen.routePath),
              trailing: Icon(Icons.chevron_right, color: secondary),
            ),
            if (caps.isDesktop) ...[
              const Divider(height: 1),
              _row(
                key: const ValueKey<String>('settings-drift-banner'),
                icon: Icons.notifications_active_outlined,
                title: shieldStrings.settingsDriftTitle,
                subtitle: shieldStrings.settingsDriftSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DriftBannerScreen(preview: true),
                  ),
                ),
                trailing: Icon(Icons.chevron_right, color: secondary),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile.adaptive(
              key: const ValueKey<String>('settings-grace-switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(strings.graceTitle),
              subtitle: Text(
                '${strings.graceSubtitle}\n'
                '${_grace ? strings.graceOnCaption : strings.graceOffCaption}',
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
              value: _grace,
              onChanged: _graceBusy ? null : _setGrace,
            ),
          ],
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile.adaptive(
              key: const ValueKey<String>('settings-prayer-switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(strings.prayerAutoPauseTitle),
              subtitle: Text(
                '${strings.prayerAutoPauseSubtitle}\n'
                '${_prayer ? strings.prayerOn : strings.prayerOff}',
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
              value: _prayer,
              onChanged: _prayerBusy || _prayerFailed
                  ? null
                  : _setPrayerAutoPause,
            ),
            if (_prayerFailed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LifeOsTextButton(
                  label: strings.retry,
                  onPressed: _retryPrayer,
                ),
              ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: LifeOSTokens.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.prayerLocationTitle,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    strings.prayerLocationConsent,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    selectedCity == null
                        ? strings.prayerLocationUnset
                        : (strings.isArabic
                              ? selectedCity.nameAr
                              : selectedCity.nameEn),
                    style: theme.textTheme.bodyMedium,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey<String>('settings-choose-city'),
                      onPressed: _choosePrayerCity,
                      child: Text(
                        selectedCity == null
                            ? strings.chooseCity
                            : strings.changeCity,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _appearanceWidgets(SettingsStrings strings) {
    final l10n = AppLocalizations.of(context);
    final appearance =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final theme = Theme.of(context);
    return [
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.appearanceSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            ChoiceRow<ThemeMode>(
              title: l10n.appearanceTitle,
              selected: appearance.themeMode,
              options: [
                ChoiceOption(
                  value: ThemeMode.system,
                  label: l10n.appearanceSystem,
                ),
                ChoiceOption(
                  value: ThemeMode.light,
                  label: l10n.appearanceLight,
                ),
                ChoiceOption(value: ThemeMode.dark, label: l10n.appearanceDark),
              ],
              onSelected: _setTheme,
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            ChoiceRow<LocalePreference>(
              title: l10n.languageTitle,
              selected: appearance.localePreference,
              options: [
                ChoiceOption(
                  value: LocalePreference.system,
                  label: l10n.languageSystem,
                ),
                ChoiceOption(
                  value: LocalePreference.english,
                  label: l10n.languageEnglish,
                ),
                ChoiceOption(
                  value: LocalePreference.arabic,
                  label: l10n.languageArabic,
                ),
              ],
              onSelected: _setLocale,
            ),
          ],
        ),
      ),
    ];
  }

  String _clickupCategoryLabel(SettingsStrings strings, String? tag) {
    final normalized = (tag ?? '').trim().toLowerCase();
    if (normalized.startsWith('career_income') ||
        normalized.startsWith('work')) {
      return strings.clickupTagWork;
    }
    if (normalized.startsWith('business_mission') ||
        normalized.startsWith('private')) {
      return strings.clickupTagPrivate;
    }
    final raw = (tag ?? '').trim();
    return raw.isEmpty ? strings.connectorClickUp : raw;
  }

  Widget _connectorConnectionRow(
    SettingsStrings strings,
    ConnectorStatus row, {
    required bool primaryKey,
  }) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final providerId = row.id;
    final connectorId = row.connectorId;
    final isClickUp = providerId == 'clickup';
    final category = isClickUp
        ? _clickupCategoryLabel(strings, row.workspaceTag ?? row.accountLabel)
        : null;
    final label = (row.accountLabel ?? '').trim();
    String title;
    String subtitle;
    if (isClickUp) {
      final isTagLike =
          label.isEmpty ||
          label == row.workspaceTag ||
          const {'career_income', 'business_mission'}.contains(label) ||
          label.startsWith('career_income_') ||
          label.startsWith('business_mission_');
      title = isTagLike ? category! : label;
      subtitle = isTagLike
          ? strings.connectorConnected
          : '$category · ${strings.connectorConnected}';
    } else {
      title = label.isEmpty ? strings.connectorGoogleCalendar : label;
      subtitle = strings.connectorConnected;
    }
    final busy = _connectorBusyId != null;
    final disconnectKey = primaryKey
        ? ValueKey<String>('settings-connector-disconnect-$providerId')
        : ValueKey<String>(
            'settings-connector-disconnect-$providerId-${connectorId ?? label}',
          );
    final canSync = isClickUp && connectorId != null && connectorId.isNotEmpty;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: LifeOSTokens.spaceXs,
      ),
      child: Row(
        children: [
          Icon(
            isClickUp ? Icons.task_alt_outlined : Icons.calendar_month_outlined,
            size: 20,
            color: secondary,
          ),
          const SizedBox(width: LifeOSTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (canSync)
            IconButton(
              key: ValueKey<String>(
                'settings-connector-sync-$providerId-$connectorId',
              ),
              tooltip: strings.connectorSyncNow,
              icon: const Icon(Icons.sync),
              onPressed: busy ? null : () => _syncClickUp(row),
            ),
          TextButton(
            key: disconnectKey,
            onPressed: busy ? null : () => _disconnect(row),
            child: Text(strings.disconnect),
          ),
        ],
      ),
    );
  }

  Widget _connectorProviderCard(
    SettingsStrings strings, {
    required String providerId,
    required IconData icon,
    required String name,
  }) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final rows = _connectors
        .where((row) => row.id == providerId)
        .toList(growable: false);
    final connectedRows = rows
        .where((row) => row.connected)
        .toList(growable: false);
    final available = rows.isEmpty || rows.any((row) => row.available);
    final hasConnections = connectedRows.isNotEmpty;
    final headerSubtitle = hasConnections
        ? strings.connectorConnected
        : available
        ? strings.connectorNotConnected
        : strings.connectorUnavailable;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: secondary),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.bodyLarge),
                    Text(
                      headerSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>(
                  'settings-connector-refresh-$providerId',
                ),
                tooltip: strings.connectorRefresh,
                icon: const Icon(Icons.refresh),
                onPressed: _connectorsLoading ? null : _reloadConnectors,
              ),
            ],
          ),
          if (hasConnections)
            for (var index = 0; index < connectedRows.length; index++) ...[
              const Divider(height: 1),
              _connectorConnectionRow(
                strings,
                connectedRows[index],
                primaryKey: index == 0,
              ),
            ],
          const SizedBox(height: LifeOSTokens.space2xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: ValueKey<String>(
                'settings-connector-connect-$providerId',
              ),
              onPressed: available ? () => _connect(providerId) : null,
              icon: Icon(hasConnections ? Icons.add : Icons.link),
              label: Text(
                hasConnections ? strings.connectorAdd : strings.connect,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _connectorWidgets(SettingsStrings strings) {
    return [
      if (_connectorsLoading)
        _card(
          child: const LoadingShimmer(height: LifeOSTokens.spaceXl),
        )
      else if (_connectorsFailed)
        _card(
          child: ErrorStateView(
            title: strings.connectorsFailed,
            message: strings.errorTitle,
            retryLabel: strings.retry,
            onRetry: _reloadConnectors,
          ),
        )
      else ...[
        _connectorProviderCard(
          strings,
          providerId: 'google-calendar',
          icon: Icons.calendar_month_outlined,
          name: strings.connectorGoogleCalendar,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _connectorProviderCard(
          strings,
          providerId: 'clickup',
          icon: Icons.task_alt_outlined,
          name: strings.connectorClickUp,
        ),
      ],
      const SizedBox(height: LifeOSTokens.spaceSm),
      const McpHubPanel(),
      const SizedBox(height: LifeOSTokens.spaceSm),
      const SensoryNodesPanel(),
    ];
  }

  List<Widget> _privacyWidgets(SettingsStrings strings) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final caps = ref.watch(platformCapabilitiesProvider);
    final (biometricTitle, biometricSubtitle) = switch (caps.platform) {
      TargetPlatform.iOS => (
        strings.biometricIosTitle,
        strings.biometricIosSubtitle,
      ),
      TargetPlatform.android => (
        strings.biometricAndroidTitle,
        strings.biometricAndroidSubtitle,
      ),
      TargetPlatform.macOS => (
        strings.biometricMacTitle,
        strings.biometricMacSubtitle,
      ),
      _ => (strings.biometricTitle, strings.biometricSubtitle),
    };
    final summary = _exportSummary;
    final summaryLine = summary == null
        ? null
        : strings.exportSummary(
            formatByteSize(summary.sizeBytes ?? 0),
            summary.records ?? 0,
          );
    return [
      if (_biometricAvailable)
        _card(
          child: SwitchListTile.adaptive(
            key: const ValueKey<String>('settings-biometric-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(biometricTitle),
            subtitle: Text(
              '$biometricSubtitle\n'
              '${_biometricLock ? strings.biometricOn : strings.biometricOff}',
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            value: _biometricLock,
            onChanged: _biometricBusy ? null : _setBiometricLock,
          ),
        ),
      if (_biometricAvailable) const SizedBox(height: LifeOSTokens.spaceSm),
      const DevicesCard(),
      const SizedBox(height: LifeOSTokens.spaceSm),
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(
              key: const ValueKey<String>('settings-export'),
              icon: Icons.ios_share_outlined,
              title: strings.exportTitle,
              subtitle: summaryLine == null
                  ? strings.exportSubtitle
                  : '${strings.exportSubtitle}\n$summaryLine',
              onTap: _exportBusy ? null : _export,
              trailing: _exportBusy
                  ? const SizedBox(
                      width: LifeOSTokens.spaceTouchTarget,
                      child: LoadingShimmer(height: LifeOSTokens.spaceMd),
                    )
                  : Icon(Icons.chevron_right, color: secondary),
            ),
            if (_exportBusy)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: LifeOSTokens.spaceXs,
                ),
                child: Text(
                  strings.exporting,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: secondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _dataMemoryWidgets(SettingsStrings strings) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final count = _memoryCount;
    return [
      _card(
        child: _row(
          key: const ValueKey<String>('settings-memory-inspector'),
          icon: Icons.psychology_outlined,
          title: strings.memoryTitle,
          subtitle: count == null
              ? strings.memorySubtitle
              : '${strings.memorySubtitle}\n${strings.memoryCount(count)}',
          onTap: () => GoRouter.maybeOf(context)?.push(
            MemoryInspectorScreen.routePath,
          ),
          trailing: Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left
                : Icons.chevron_right,
            color: secondary,
          ),
        ),
      ),
    ];
  }

  List<Widget> _aboutWidgets(SettingsStrings strings) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return [
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: secondary),
                const SizedBox(width: LifeOSTokens.spaceSm),
                Expanded(
                  child: Text('LifeOS', style: theme.textTheme.titleMedium),
                ),
                Text(
                  strings.version(_appVersion),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.aboutBlurb,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _dangerZone(SettingsStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(strings.dangerZone),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _row(
                key: const ValueKey<String>('settings-delete'),
                icon: Icons.delete_outline,
                title: strings.deleteTitle,
                subtitle: strings.deleteSubtitle,
                destructive: true,
                onTap: _deleteBusy ? null : _confirmDelete,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  key: const ValueKey<String>('settings-delete-button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.brightness == Brightness.dark
                        ? LifeOSTokens.statusUrgent
                        : LifeOSTokens.textPrimaryLight,
                    side: BorderSide(
                      color: theme.brightness == Brightness.dark
                          ? LifeOSTokens.statusUrgent.withValues(alpha: 0.6)
                          : LifeOSTokens.surfacesBorderSubtleLight,
                    ),
                    minimumSize: const Size(0, LifeOSTokens.spaceTouchTarget),
                  ),
                  onPressed: _deleteBusy ? null : _confirmDelete,
                  child: Text(strings.deleteConfirm),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget? _errorBanner(SettingsStrings strings) {
    final error = _error;
    if (error == null) return null;
    final retry = error.onRetry;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceSm),
      child: LifeOsSurface(
        child: ErrorStateView(
          key: const ValueKey<String>('settings-error'),
          title: strings.errorTitle,
          message: error.message,
          retryLabel: retry != null ? strings.retry : strings.close,
          onRetry: retry ?? () => setState(() => _error = null),
        ),
      ),
    );
  }

  List<Widget> _sectionWidgets(
    SettingsSection section,
    SettingsStrings strings,
  ) {
    return switch (section) {
      SettingsSection.account => _accountWidgets(strings),
      SettingsSection.focusGrace => _focusGraceWidgets(strings),
      SettingsSection.appearance => _appearanceWidgets(strings),
      SettingsSection.connectors => _connectorWidgets(strings),
      SettingsSection.privacy => _privacyWidgets(strings),
      SettingsSection.dataMemory => _dataMemoryWidgets(strings),
      SettingsSection.about => _aboutWidgets(strings),
    };
  }

  String _sectionLabel(SettingsSection section, SettingsStrings strings) =>
      switch (section) {
        SettingsSection.account => strings.sectionAccount,
        SettingsSection.focusGrace => strings.sectionFocusGrace,
        SettingsSection.appearance => strings.sectionAppearance,
        SettingsSection.connectors => strings.sectionConnectors,
        SettingsSection.privacy => strings.sectionPrivacy,
        SettingsSection.dataMemory => strings.sectionDataMemory,
        SettingsSection.about => strings.sectionAbout,
      };

  IconData _sectionIcon(SettingsSection section) => switch (section) {
    SettingsSection.account => Icons.person_outline,
    SettingsSection.focusGrace => Icons.self_improvement_outlined,
    SettingsSection.appearance => Icons.palette_outlined,
    SettingsSection.connectors => Icons.hub_outlined,
    SettingsSection.privacy => Icons.shield_outlined,
    SettingsSection.dataMemory => Icons.storage_outlined,
    SettingsSection.about => Icons.info_outline,
  };

  Widget _sectionsScroll(SettingsStrings strings) {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_offline) ...[
            OfflineBanner(message: strings.offlineBanner),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (_errorBanner(strings) case final banner?) banner,
          if (_loading) ...[
            ..._accountWidgets(strings),
            const SizedBox(height: LifeOSTokens.spaceSm),
            const DevicesCard(),
            const SizedBox(height: LifeOSTokens.spaceSm),
            const LoadingShimmer(height: 88),
            const SizedBox(height: LifeOSTokens.spaceSm),
            const LoadingShimmer(height: 128),
            const SizedBox(height: LifeOSTokens.spaceSm),
            const LoadingShimmer(height: 96),
          ] else ...[
            for (final section in SettingsSection.values) ...[
              _sectionHeader(_sectionLabel(section, strings)),
              ..._sectionWidgets(section, strings),
              const SizedBox(height: LifeOSTokens.spaceXs),
            ],
            _dangerZone(strings),
            const SizedBox(height: LifeOSTokens.spaceLg),
          ],
        ],
      ),
    );
  }

  Widget _desktopBody(SettingsStrings strings) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 228,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? LifeOSTokens.surfacesSurfaceDark
                  : LifeOSTokens.surfacesSurfaceLight,
              border: BorderDirectional(
                end: BorderSide(
                  color: dark
                      ? LifeOSTokens.surfacesBorderSubtleDark
                      : LifeOSTokens.surfacesBorderSubtleLight,
                ),
              ),
            ),
            child: ListView(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: LifeOSTokens.spaceSm,
                horizontal: LifeOSTokens.spaceXs,
              ),
              children: [
                for (final section in SettingsSection.values)
                  _RailItem(
                    key: ValueKey<String>('settings-rail-${section.name}'),
                    icon: _sectionIcon(section),
                    label: _sectionLabel(section, strings),
                    selected: _section == section,
                    onTap: () => setState(() => _section = section),
                  ),
                const SizedBox(height: LifeOSTokens.spaceSm),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceSm,
                  ),
                  child: Text(
                    strings.version(_appVersion),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_offline) ...[
                      OfflineBanner(message: strings.offlineBanner),
                      const SizedBox(height: LifeOSTokens.spaceSm),
                    ],
                    if (_errorBanner(strings) case final banner?) banner,
                    Text(
                      _sectionLabel(_section, strings),
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                    if (_loading) ...[
                      const LoadingShimmer(height: 88),
                      const SizedBox(height: LifeOSTokens.spaceSm),
                      const LoadingShimmer(height: 128),
                    ] else ...[
                      ..._sectionWidgets(_section, strings),
                      if (_section == SettingsSection.account) ...[
                        const SizedBox(height: LifeOSTokens.spaceMd),
                        _dangerZone(strings),
                      ],
                      const SizedBox(height: LifeOSTokens.spaceLg),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = SettingsStrings.of(context);
    final caps = ref.watch(platformCapabilitiesProvider);
    final body = caps.isDesktop
        ? _desktopBody(strings)
        : _sectionsScroll(strings);
    final content = Scaffold(
      appBar: AppBar(title: Text(strings.title)),
      body: SafeArea(child: body),
    );
    if (!caps.isDesktop) return content;
    // Desktop keyboard shortcuts: Cmd/Ctrl + 1..7 switch rail categories.
    return CallbackShortcuts(
      bindings: {
        for (var i = 0; i < SettingsSection.values.length; i++)
          SingleActivator(
            LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
            meta: true,
          ): () =>
              setState(() => _section = SettingsSection.values[i]),
        for (var i = 0; i < SettingsSection.values.length; i++)
          SingleActivator(
            LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
            control: true,
          ): () =>
              setState(() => _section = SettingsSection.values[i]),
      },
      child: Focus(autofocus: true, child: content),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final foreground = selected
        ? (dark ? LifeOSTokens.textPrimaryDark : LifeOSTokens.textPrimaryLight)
        : secondary;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: 2,
        horizontal: 4,
      ),
      child: Material(
        color: selected
            ? LifeOSTokens.pillarHighlight.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              )
            : Colors.transparent,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 44,
              minWidth: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs,
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: foreground),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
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

class _ExportResultDialog extends StatefulWidget {
  const _ExportResultDialog({
    required this.strings,
    required this.file,
    required this.records,
    required this.delivery,
  });

  final SettingsStrings strings;
  final ExportFile file;
  final int records;
  final ExportDelivery delivery;

  @override
  State<_ExportResultDialog> createState() => _ExportResultDialogState();
}

class _ExportResultDialogState extends State<_ExportResultDialog> {
  bool _sharing = false;
  bool _failed = false;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _failed = false;
    });
    try {
      await widget.delivery.share(widget.file);
      if (mounted) setState(() => _sharing = false);
    } on Object {
      if (mounted) {
        setState(() {
          _sharing = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(strings.exportReadyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.exportSaved(widget.file.path)),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(strings.exportReadyBody(widget.records)),
          if (_failed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.shareFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.close),
        ),
        TextButton(
          key: const ValueKey<String>('settings-export-share'),
          onPressed: _sharing ? null : _share,
          child: Text(strings.share),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.strings, required this.onConfirm});

  final SettingsStrings strings;
  final Future<void> Function() onConfirm;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.onConfirm();
      if (mounted) Navigator.of(context).pop(true);
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(strings.deleteTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.deleteBody),
          if (_failed) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(
              strings.deleteFailed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? LifeOSTokens.statusUrgent
                    : LifeOSTokens.textPrimaryLight,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          key: const ValueKey<String>('settings-delete-cancel'),
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(strings.cancel),
        ),
        TextButton(
          key: const ValueKey<String>('settings-delete-confirm'),
          onPressed: _busy ? null : _confirm,
          child: _busy
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Text(strings.deleting),
                  ],
                )
              : Text(strings.deleteConfirm),
        ),
      ],
    );
  }
}
