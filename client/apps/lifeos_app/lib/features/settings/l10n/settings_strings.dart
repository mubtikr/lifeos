/// Feature-local bilingual copy for Settings, Devices and the Chapter 7
/// Arabic rewrite (T-W7-01 + T-P6-10).
///
/// Kept under `features/settings/` so the shared `lib/l10n/*.arb` files stay
/// untouched while every new surface ships complete English + Arabic copy
/// (Doc 01 §8-11, ux-writing-arabic: active voice, no raw codes, `تعذّر…`
/// error openers, shared `إلغاء` cancel, global glossary terms).
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Settings copy in both supported languages.
class SettingsStrings {
  const SettingsStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory SettingsStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return SettingsStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Wraps a file path/user value in a Unicode LTR isolate so bidi layouts
  /// (Arabic RTL) keep the Latin path readable (ux-writing-arabic).
  static String isolateLtr(String value) => '\u2066$value\u2069';

  // ---------------------------------------------------------------------------
  // Shell + sections
  // ---------------------------------------------------------------------------

  /// Screen title.
  String get title => _l10n.settingsCopy1;

  /// Rail/section: Account.
  String get sectionAccount => _l10n.settingsCopy2;

  /// Rail/section: Focus & Grace.
  String get sectionFocusGrace => _l10n.settingsCopy3;

  /// Rail/section: Appearance & Language.
  String get sectionAppearance => _l10n.settingsCopy4;

  /// Rail/section: Connectors.
  String get sectionConnectors => _l10n.settingsCopy5;

  /// Rail/section: Privacy & Security.
  String get sectionPrivacy => _l10n.settingsCopy6;

  /// Rail/section: Data & Memory.
  String get sectionDataMemory => _l10n.settingsCopy7;

  /// Rail/section: About.
  String get sectionAbout => _l10n.settingsCopy8;

  /// Destructive section label.
  String get dangerZone => _l10n.settingsCopy9;

  // ---------------------------------------------------------------------------
  // Account
  // ---------------------------------------------------------------------------

  /// Account email label when unknown.
  String get accountEmailUnknown => _l10n.settingsCopy10;

  /// Account identity caption.
  String signedInAs(String email) => _l10n.settingsCopy11(isolateLtr(email));

  /// Sign out row/button label.
  String get signOut => _l10n.settingsCopy12;

  /// Sign out confirmation title.
  String get signOutConfirmTitle => _l10n.settingsCopy13;

  /// Sign out confirmation body.
  String get signOutConfirmBody => _l10n.settingsCopy14;

  /// Sign out confirmation action.
  String get signOutConfirmAction => _l10n.settingsCopy15;

  /// Shared cancel label (never "Not now" as a cancel).
  String get cancel => _l10n.settingsCopy16;

  /// Sign out failure copy.
  String get signOutFailed => _l10n.settingsCopy17;

  /// Account summary subtitle.
  String get accountSummary => _l10n.settingsCopy18;

  // ---------------------------------------------------------------------------
  // Focus & Grace
  // ---------------------------------------------------------------------------

  /// Grace mode title.
  String get graceTitle => _l10n.settingsCopy19;

  /// Grace mode subtitle.
  String get graceSubtitle => _l10n.settingsCopy20;

  /// Grace enabled caption.
  String get graceOnCaption => _l10n.settingsCopy21;

  /// Grace disabled caption.
  String get graceOffCaption => _l10n.settingsCopy22;

  /// Grace turned on confirmation.
  String get graceEnabledSnack => _l10n.settingsCopy23;

  /// Grace turned off confirmation.
  String get graceDisabledSnack => _l10n.settingsCopy24;

  /// Grace update failed.
  String get graceFailed => _l10n.settingsCopy25;

  /// Undo action label (snackbar).
  String get undo => _l10n.settingsCopy26;

  /// Prayer auto-pause title.
  String get prayerAutoPauseTitle => _l10n.settingsCopy27;

  /// Prayer auto-pause subtitle.
  String get prayerAutoPauseSubtitle => _l10n.settingsCopy28;

  /// Prayer auto-pause enabled caption.
  String get prayerOn => _l10n.settingsCopy29;

  /// Prayer auto-pause disabled caption.
  String get prayerOff => _l10n.settingsCopy22;

  /// Prayer auto-pause update failed.
  String get prayerFailed => _l10n.settingsCopy30;

  /// Prayer location title.
  String get prayerLocationTitle => _l10n.settingsCopy31;

  /// Prayer location consent explanation.
  String get prayerLocationConsent => _l10n.settingsCopy32;

  /// Prayer location not chosen yet.
  String get prayerLocationUnset => _l10n.settingsCopy33;

  /// Prayer location choose action.
  String get chooseCity => _l10n.settingsCopy34;

  /// Prayer location change action.
  String get changeCity => _l10n.settingsCopy35;

  /// Prayer location dialog title.
  String get cityDialogTitle => _l10n.settingsCopy36;

  /// Prayer location save failure.
  String get locationFailed => _l10n.settingsCopy37;

  /// Location saved confirmation.
  String get locationSaved => _l10n.settingsCopy38;

  // ---------------------------------------------------------------------------
  // Appearance & Language (reuses the shared AppLocalizations labels)
  // ---------------------------------------------------------------------------

  /// Appearance section subtitle.
  String get appearanceSubtitle => _l10n.settingsCopy39;

  // ---------------------------------------------------------------------------
  // Connectors
  // ---------------------------------------------------------------------------

  /// Google Calendar connector name.
  String get connectorGoogleCalendar => _l10n.settingsCopy40;

  /// ClickUp connector name.
  String get connectorClickUp => 'ClickUp';

  /// Connector connected status.
  String get connectorConnected => _l10n.settingsCopy41;

  /// Connector disconnected status.
  String get connectorNotConnected => _l10n.settingsCopy42;

  /// Connector connect action.
  String get connect => _l10n.settingsCopy43;

  /// Connector reconnect action.
  String get reconnect => _l10n.settingsCopy44;

  /// Connector disconnect action.
  String get disconnect => _l10n.settingsCopy45;

  /// Connectors load failure.
  String get connectorsFailed => _l10n.settingsCopy46;

  /// Connector action failure.
  String get connectorActionFailed => _l10n.settingsCopy47;

  /// Connect dialog title.
  String connectDialogTitle(String name) => _l10n.settingsCopy48(name);

  /// Connect dialog instructions.
  String get connectDialogBody => _l10n.settingsCopy49;

  /// Copy link action.
  String get copyLink => _l10n.settingsCopy50;

  /// Link copied confirmation.
  String get linkCopied => _l10n.settingsCopy51;

  /// Connector unavailable on this server.
  String get connectorUnavailable => _l10n.settingsCopy52;

  /// ClickUp connect dialog title.
  String get clickupConnectTitle => _l10n.settingsClickupConnectTitle;

  /// ClickUp connect dialog intro + token instructions.
  String get clickupConnectIntro => _l10n.settingsClickupConnectIntro;

  /// ClickUp personal API token field label.
  String get clickupTokenLabel => _l10n.settingsClickupTokenLabel;

  /// ClickUp personal API token storage note.
  String get clickupTokenHelper => _l10n.settingsClickupTokenHelper;

  /// Validation when the token field is empty.
  String get clickupTokenRequired => _l10n.settingsClickupTokenRequired;

  /// Discover ClickUp workspaces action.
  String get clickupDiscoverCta => _l10n.settingsClickupDiscoverCta;

  /// ClickUp discovery failure copy.
  String get clickupDiscoverFailed => _l10n.settingsClickupDiscoverFailed;

  /// No ClickUp workspaces returned for the token.
  String get clickupNoTeams => _l10n.settingsClickupNoTeams;

  /// Step 2 title: choose what to sync.
  String get clickupSelectTitle => _l10n.settingsClickupSelectTitle;

  /// ClickUp workspace selector label.
  String get clickupTeamLabel => _l10n.settingsClickupTeamLabel;

  /// ClickUp lists selector label.
  String get clickupListsLabel => _l10n.settingsClickupListsLabel;

  /// Empty lists copy.
  String get clickupNoLists => _l10n.settingsClickupNoLists;

  /// Validation when no list is selected.
  String get clickupListsRequired => _l10n.settingsClickupListsRequired;

  /// Workspace tag question.
  String get clickupTagLabel => _l10n.settingsClickupTagLabel;

  /// Life pillar selector label.
  String get clickupPillarLabel => _l10n.settingsClickupPillarLabel;

  /// ClickUp connect failure copy.
  String get clickupConnectFailed => _l10n.settingsClickupConnectFailed;

  /// ClickUp connected confirmation.
  String get clickupConnectedSnack => _l10n.settingsClickupConnectedSnack;

  /// Back action in the ClickUp connect dialog.
  String get clickupBack => _l10n.settingsClickupBack;

  /// Adds another connection of a provider.
  String get connectorAdd => _l10n.settingsConnectorAdd;

  /// Refreshes connector statuses from the server.
  String get connectorRefresh => _l10n.settingsConnectorRefresh;

  /// Syncs one ClickUp workspace now.
  String get connectorSyncNow => _l10n.settingsConnectorSyncNow;

  /// ClickUp workspace sync success copy.
  String get connectorSynced => _l10n.settingsConnectorSynced;

  /// ClickUp workspace sync failure copy.
  String get connectorSyncFailed => _l10n.settingsConnectorSyncFailed;

  /// Google OAuth waiting copy while the browser is open.
  String get googleConnectWaiting => _l10n.settingsGoogleConnectWaiting;

  /// Fallback copy when the browser could not launch.
  String get googleConnectLaunchFailed =>
      _l10n.settingsGoogleConnectLaunchFailed;

  /// Google Calendar connection success copy.
  String get googleConnectSuccess => _l10n.settingsGoogleConnectSuccess;

  /// ClickUp workspace tag chip: Work.
  String get clickupTagWork => _l10n.warRoomClickupWorkspaceTag;

  /// ClickUp workspace tag chip: Private.
  String get clickupTagPrivate => _l10n.warRoomClickupWorkspaceTag2;

  /// Disconnect confirmation title.
  String disconnectDialogTitle(String name) => _l10n.settingsCopy53(name);

  /// Disconnect confirmation body.
  String disconnectDialogBody(String name) => _l10n.settingsCopy54(name);

  /// Disconnected confirmation.
  String disconnectedSnack(String name) => _l10n.settingsCopy55(name);

  // ---------------------------------------------------------------------------
  // Privacy & Security
  // ---------------------------------------------------------------------------

  /// Generic biometric lock title (platform fallback).
  String get biometricTitle => _l10n.settingsCopy56;

  /// Face/Touch ID title (iOS).
  String get biometricIosTitle => _l10n.settingsCopy57;

  /// Fingerprint title (Android).
  String get biometricAndroidTitle => _l10n.settingsCopy58;

  /// Touch ID title (macOS/desktop).
  String get biometricMacTitle => _l10n.settingsCopy59;

  /// Generic biometric subtitle.
  String get biometricSubtitle => _l10n.settingsCopy60;

  /// Face/Touch ID subtitle.
  String get biometricIosSubtitle => _l10n.settingsCopy61;

  /// Fingerprint subtitle.
  String get biometricAndroidSubtitle => _l10n.settingsCopy62;

  /// Touch ID subtitle.
  String get biometricMacSubtitle => _l10n.settingsCopy63;

  /// Short biometric prompt reason.
  String get biometricPromptReason => _l10n.settingsCopy64;

  /// Biometric lock enabled caption.
  String get biometricOn => _l10n.settingsCopy29;

  /// Biometric lock disabled caption.
  String get biometricOff => _l10n.settingsCopy22;

  /// Biometric update failure.
  String get biometricFailed => _l10n.settingsCopy65;

  /// Devices section title.
  String get devicesTitle => _l10n.settingsCopy66;

  /// Devices section subtitle.
  String get devicesSubtitle => _l10n.settingsCopy67;

  /// Current device marker.
  String get deviceThisDevice => _l10n.settingsCopy68;

  /// Last seen line.
  String deviceLastSeen(String when) => _l10n.settingsCopy69(when);

  /// Rename device action.
  String get renameDevice => _l10n.settingsCopy70;

  /// Rename dialog title.
  String get renameDialogTitle => _l10n.settingsCopy71;

  /// Device name field label.
  String get deviceNameLabel => _l10n.settingsCopy72;

  /// Save action.
  String get save => _l10n.settingsCopy73;

  /// Rename empty validation.
  String get renameEmpty => _l10n.settingsCopy74;

  /// Rename failure.
  String get renameFailed => _l10n.settingsCopy75;

  /// Rename confirmation.
  String deviceRenamed(String name) => _l10n.settingsCopy76(name);

  /// Devices empty state.
  String get devicesEmpty => _l10n.settingsCopy77;

  /// Devices load error title.
  String get devicesErrorTitle => _l10n.settingsCopy78;

  /// Devices load error guidance.
  String get devicesErrorBody => _l10n.settingsCopy79;

  /// Device active status.
  String get deviceActive => _l10n.settingsCopy80;

  /// Device revoked status.
  String get deviceRevoked => _l10n.settingsCopy81;

  /// Revoke title.
  String get deviceRevokeTitle => _l10n.settingsCopy82;

  /// Revoke action.
  String get deviceRevokeAction => _l10n.settingsCopy15;

  /// Revoke body.
  String deviceRevokeBody(String name) => _l10n.settingsCopy83(name);

  /// Revoke success snack.
  String deviceRevokedSnack(String name) => _l10n.settingsCopy84(name);

  /// Revoke failure.
  String deviceRevokeFailed(String name) => _l10n.settingsCopy85(name);

  /// Platform label for a device.
  String devicePlatform(String platform) => switch (platform.toLowerCase()) {
    'macos' || 'mac' => _l10n.settingsCopy86,
    'ios' || 'iphone' || 'ipad' => _l10n.settingsCopy87,
    'android' => _l10n.settingsCopy88,
    'windows' => _l10n.settingsCopy89,
    _ => _l10n.settingsCopy90,
  };

  // ---------------------------------------------------------------------------
  // Data & Memory
  // ---------------------------------------------------------------------------

  /// Export title.
  String get exportTitle => _l10n.settingsCopy91;

  /// Export subtitle.
  String get exportSubtitle => _l10n.settingsCopy92;

  /// Export summary line.
  String exportSummary(String size, int records) =>
      _l10n.settingsCopy93(size, (records).toString());

  /// Export in progress.
  String get exporting => _l10n.settingsCopy94;

  /// Export result title.
  String get exportReadyTitle => _l10n.settingsCopy95;

  /// Export saved message with isolated path.
  String exportSaved(String path) => _l10n.settingsCopy96(isolateLtr(path));

  /// Share action.
  String get share => _l10n.settingsCopy97;

  /// Close action.
  String get close => _l10n.settingsCopy98;

  /// Share failure.
  String get shareFailed => _l10n.settingsCopy99;

  /// Export failure.
  String get exportFailed => _l10n.settingsCopy100;

  /// Export result dialog body with records count.
  String exportReadyBody(int records) =>
      _l10n.settingsCopy101((records).toString());

  /// Memory row title.
  String get memoryTitle => _l10n.settingsCopy102;

  /// Memory row subtitle.
  String get memorySubtitle => _l10n.settingsCopy103;

  /// Memory count caption.
  String memoryCount(int count) => _l10n.settingsCopy104((count).toString());

  // ---------------------------------------------------------------------------
  // About
  // ---------------------------------------------------------------------------

  /// App version line.
  String version(String value) => _l10n.settingsCopy105(value);

  /// About blurb.
  String get aboutBlurb => _l10n.settingsCopy106;

  // ---------------------------------------------------------------------------
  // Danger zone / delete
  // ---------------------------------------------------------------------------

  /// Delete account title.
  String get deleteTitle => _l10n.settingsCopy107;

  /// Delete account subtitle.
  String get deleteSubtitle => _l10n.settingsCopy108;

  /// Delete confirmation body.
  String get deleteBody => _l10n.settingsCopy109;

  /// Delete confirmation action.
  String get deleteConfirm => _l10n.settingsCopy110;

  /// Delete in progress.
  String get deleting => _l10n.settingsCopy111;

  /// Delete failure.
  String get deleteFailed => _l10n.settingsCopy112;

  // ---------------------------------------------------------------------------
  // Errors / states
  // ---------------------------------------------------------------------------

  /// Error title (rewrite table).
  String get errorTitle => _l10n.settingsCopy113;

  /// Retry action.
  String get retry => _l10n.settingsCopy114;

  /// Offline banner copy.
  String get offlineBanner => _l10n.settingsCopy115;

  /// Generic load failure.
  String get loadFailed => _l10n.settingsCopy116;

  /// Maps known RFC 7807 server codes to calm localized copy; returns `null`
  /// for codes without dedicated copy so the caller can fall back to the
  /// server's `detail` or the generic message.
  String? serverCode(String? code) => switch (code) {
    'device_not_found' => _l10n.settingsCopy117,
    'device_revoke_forbidden' => _l10n.settingsCopy118,
    'device_name_invalid' => _l10n.settingsCopy119,
    'grace_unavailable' => _l10n.settingsCopy120,
    'connector_not_configured' => _l10n.settingsCopy121,
    'export_in_progress' => _l10n.settingsCopy122,
    _ => null,
  };
}
