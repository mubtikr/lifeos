import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/auth/local_auth_service.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/choice_row.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/l10n/focus_shield_strings.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/l10n/memory_inspector_strings.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/features/settings/presentation/widgets/devices_card.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_preferences.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

const _graceModeKey = 'settings.grace_mode';
const _biometricLockKey = 'settings.biometric_lock';

/// Settings shell (Doc 07 §6.5): Grace Mode, biometric app lock, data export
/// and the mandatory Delete Account & All Data flow (Apple 5.1.1(v)).
///
/// States (Doc 01 §8-3): Loading = shimmer rows while the encrypted cache
/// opens; Empty = the static shell is itself the empty state (no dataset);
/// Populated = toggles + rows; Offline = cached-mode banner; Error = calm
/// inline failure for export/delete with one-tap dismissal.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates the settings shell.
  const SettingsScreen({this.isOffline = false, super.key});

  /// True when the device has no network.
  final bool isOffline;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _grace = false;
  bool _loaded = false;
  bool _biometricAvailable = false;
  bool _biometricLock = false;
  bool _busy = false;
  bool _prayerBusy = false;
  String? _error;
  String? _prayerError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var grace = false;
    var lock = false;
    var available = false;
    try {
      // Bounded: a cache that cannot open (e.g. a platform Keychain that never
      // answers) must never leave Settings on its shimmer forever. The
      // appearance/language rows persist independently of the cache.
      final db = await ref
          .read(lifeOsDatabaseProvider.future)
          .timeout(const Duration(seconds: 2));
      grace = (await db.readPayload(_graceModeKey)) == 'true';
      lock = (await db.readPayload(_biometricLockKey)) == 'true';
      available = await ref.read(localAuthGateProvider).isBiometricAvailable();
    } on Object {
      // Safe defaults (everything off) keep the screen usable.
    }
    if (!mounted) return;
    setState(() {
      _grace = grace;
      _biometricLock = lock;
      _biometricAvailable = available;
      _loaded = true;
    });
  }

  Future<void> _setGrace(bool value) async {
    setState(() => _grace = value);
    final db = await ref.read(lifeOsDatabaseProvider.future);
    await db.writePayload(_graceModeKey, value.toString());
  }

  Future<void> _setBiometricLock(bool value) async {
    if (value) {
      // Only claim the lock after a successful biometric prompt.
      final l10n = AppLocalizations.of(context);
      final confirmed = await ref
          .read(localAuthGateProvider)
          .authenticate(l10n.settingsBiometricTitle);
      if (!mounted || !confirmed) return;
    }
    setState(() => _biometricLock = value);
    final db = await ref.read(lifeOsDatabaseProvider.future);
    await db.writePayload(_biometricLockKey, value.toString());
  }

  Future<void> _setPrayerAutoPause(
    bool value,
    FocusShieldStrings strings,
  ) async {
    if (_prayerBusy) return;
    final prefs =
        ref.read(prayerPreferencesProvider).value ?? const PrayerPreferences();
    if (value && !prefs.locationConsent) {
      final allowed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.prayerLocationConsentTitle),
          content: Text(strings.prayerLocationConsentBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.consentNotNow),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.consentAllow),
            ),
          ],
        ),
      );
      if (allowed != true || !mounted) return;
      await ref
          .read(prayerPreferencesProvider.notifier)
          .setLocationConsent(true);
    }
    setState(() {
      _prayerBusy = true;
      _prayerError = null;
    });
    final gateway = ref.read(laserSyncGatewayProvider);
    try {
      if (value) {
        await ref
            .read(prayerPreferencesProvider.notifier)
            .setAutoPauseEnabled(true);
        await gateway.setPrayerAutoPause(true);
        final horizon = ref.read(prayerHorizonProvider).value;
        if (horizon is PrayerHorizonPopulated) {
          final city = horizon.snapshot.city;
          await gateway.setPrayerAutoPauseLocation(
            latitude: city.latitude,
            longitude: city.longitude,
            utcOffsetSeconds: city.utcOffsetAt(DateTime.now().toUtc()),
          );
        }
      } else {
        await ref.read(prayerPreferencesProvider.notifier).disableAutoPause();
        await gateway.setPrayerAutoPause(false);
      }
    } on Object {
      if (mounted) {
        setState(() => _prayerError = strings.prayerSyncDeferred);
      }
    } finally {
      if (mounted) setState(() => _prayerBusy = false);
    }
  }

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await ref.read(accountGatewayProvider).exportAllData();
      final dir = await getApplicationDocumentsDirectory();
      // Windows forbids ':' in filenames — the ISO timestamp (with colons)
      // crashed the export on Windows builds (Doc 09 v3.8 platform rule).
      final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(
        ':',
        '-',
      );
      final file = File('${dir.path}/lifeos-export-$stamp.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(data),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).settingsExportDone(file.path),
          ),
        ),
      );
    } on Object {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).settingsExportError,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsDeleteTitle),
        content: Text(l10n.settingsDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.permissionNotNow),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(accountGatewayProvider).deleteAccount();
      final db = await ref.read(lifeOsDatabaseProvider.future);
      await db.clearAll();
      await ref.read(authSessionProvider).clear();
      await ref.read(authControllerProvider.notifier).signOut();
      if (mounted) context.go('/login');
    } on Object {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).settingsDeleteError,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _body(AppLocalizations l10n, ThemeData theme) {
    final appearance =
        ref.watch(appSettingsProvider).value ?? const AppSettingsState();
    final caps = ref.watch(platformCapabilitiesProvider);
    final shieldStrings = FocusShieldStrings.of(context);
    final shieldSupported = ref.watch(focusShieldSupportedProvider);
    final prayerPrefs =
        ref.watch(prayerPreferencesProvider).value ?? const PrayerPreferences();
    if (!_loaded) {
      return [
        const LoadingShimmer(
          height: LifeOSTokens.spaceXl + LifeOSTokens.spaceMd,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(
          height: LifeOSTokens.spaceXl + LifeOSTokens.spaceMd,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(
          height: LifeOSTokens.spaceXl * 2 + LifeOSTokens.spaceMd,
        ),
      ];
    }
    return [
      // Appearance + Language (AC 6): the same choice rows as the
      // introduction screen, applied and persisted the moment they are tapped.
      LifeOsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
              onSelected: (mode) =>
                  ref.read(appSettingsProvider.notifier).setThemeMode(mode),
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
              onSelected: (preference) => ref
                  .read(appSettingsProvider.notifier)
                  .setLocalePreference(preference),
            ),
          ],
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      LifeOsCard(
        child: Material(
          type: MaterialType.transparency,
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsGraceTitle),
            subtitle: Text(
              l10n.settingsGraceSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            value: _grace,
            onChanged: _setGrace,
          ),
        ),
      ),
      if (_biometricAvailable) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsCard(
          child: Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.settingsBiometricTitle),
              subtitle: Text(
                l10n.settingsBiometricSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
              value: _biometricLock,
              onChanged: _setBiometricLock,
            ),
          ),
        ),
      ],
      const SizedBox(height: LifeOSTokens.spaceSm),
      LifeOsCard(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              // T-W4-03: Focus Shield entry with platform-gated explanation.
              ListTile(
                key: const ValueKey<String>('settings-focus-shield'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.shield_outlined,
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
                title: Text(shieldStrings.settingsTitle),
                subtitle: Text(
                  shieldSupported
                      ? shieldStrings.settingsSubtitle
                      : shieldStrings.settingsSubtitleUnsupported,
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
                onTap: () => context.push(BypassFlowScreen.routePath),
              ),
              // T-W4-03: reopen/test the macOS drift banner from Settings.
              if (caps.isDesktop)
                ListTile(
                  key: const ValueKey<String>('settings-drift-banner'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.notifications_active_outlined,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  title: Text(shieldStrings.settingsDriftTitle),
                  subtitle: Text(shieldStrings.settingsDriftSubtitle),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DriftBannerScreen(preview: true),
                    ),
                  ),
                ),
              // T-W4-02: reachable prayer auto-pause toggle + explicit consent.
              SwitchListTile.adaptive(
                key: const ValueKey<String>('settings-prayer-auto-pause'),
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  Icons.mosque_outlined,
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
                title: Text(shieldStrings.prayerAutoPauseTitle),
                subtitle: Text(
                  shieldStrings.prayerAutoPauseSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
                value: prayerPrefs.autoPauseEnabled,
                onChanged: _prayerBusy
                    ? null
                    : (value) => _setPrayerAutoPause(value, shieldStrings),
              ),
              if (_prayerError != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: LifeOSTokens.spaceXs,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _prayerError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      LifeOsCard(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              // TASK-010 / Doc 09 v3.8: scanning a Mac QR is mobile-only.
              if (caps.canScanPairingQr)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.devices_outlined,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  title: Text(l10n.authPairDevice),
                  subtitle: Text(l10n.settingsPairSubtitle),
                  onTap: () => context.push('/pair'),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.download_outlined,
                  color: LifeOSTokens.pillarFinance,
                ),
                title: Text(l10n.settingsExportTitle),
                subtitle: Text(l10n.settingsExportSubtitle),
                trailing: _busy
                    ? const SizedBox(
                        width: LifeOSTokens.spaceTouchTarget,
                        child: LoadingShimmer(height: LifeOSTokens.spaceMd),
                      )
                    : null,
                onTap: _busy ? null : _export,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_outline,
                  // WCAG AA on both themes: the semantic status red only
                  // reaches 2.77:1 on Warm Paper, so the row uses the primary
                  // text token and conveys destruction via wording + the
                  // confirmation dialog, never colour alone.
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
                title: Text(l10n.settingsDeleteTitle),
                subtitle: Text(l10n.settingsDeleteSubtitle),
                onTap: _busy ? null : _confirmDelete,
              ),
              ListTile(
                key: const ValueKey<String>('settings-memory-inspector'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.psychology_outlined,
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
                title: Text(MemoryInspectorStrings.of(context).title),
                subtitle: Text(
                  MemoryInspectorStrings.of(context).settingsSubtitle,
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
                onTap: () => context.push(MemoryInspectorScreen.routePath),
              ),
            ],
          ),
        ),
      ),
      if (caps.canScanPairingQr) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        const DevicesCard(),
      ],
      if (_error != null) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        ErrorStateView(
          title: l10n.settingsErrorTitle,
          message: _error!,
          retryLabel: l10n.retry,
          onRetry: () => setState(() => _error = null),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDesktop = ref.watch(platformCapabilitiesProvider).isDesktop;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.isOffline) ...[
          OfflineBanner(message: l10n.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        ..._body(l10n, theme),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          // Desktop variant (Doc 09 v3.8/v3.9): a readable column, not a
          // stretched phone form across the whole desktop window.
          child: isDesktop
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: column,
                  ),
                )
              : column,
        ),
      ),
    );
  }
}
