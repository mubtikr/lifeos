/// Feature-local bilingual copy for the Horizon experience (EN/AR).
///
/// Kept inside `lib/features/horizon/` because the shared ARB files are owned
/// by other tasks (same convention as `war_room_strings.dart`). Arabic copy
/// follows SCREEN_RESEARCH Chapter 6 §2.6 and the `ux-writing-arabic` oracle:
/// active voice, verb+noun buttons, no calques, no passive "تم", and no
/// "فشل" (T-W6-01 / T-P6-09).
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Horizon copy in both supported languages.
class HorizonStrings {
  const HorizonStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory HorizonStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return HorizonStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  // ----------------------------------------------------------------- Header

  /// Screen title.
  String get title => _l10n.horizonCopy1;

  /// Date chip prefix on the header.
  String get todayLabel => _l10n.horizonCopy2;

  /// Refresh action label / tooltip.
  String get refresh => _l10n.horizonCopy3;

  /// Generic retry action label.
  String get retry => _l10n.horizonCopy4;

  /// Connector pill label when at least one calendar is connected.
  String get connectorConnected => _l10n.horizonCopy5;

  /// Connector pill label when no calendar is connected.
  String get connectorNotConnected => _l10n.horizonCopy6;

  /// Connector pill label while the first load is still resolving status.
  String get connectorChecking => _l10n.horizonCopy7;

  /// Connector pill label when the Google token needs re-consent.
  String get connectorReconnect => _l10n.horizonCopy8;

  /// Semantics hint on the tappable status pill.
  String get connectorPillHint => _l10n.horizonCopy9;

  /// Title of the calendar management sheet.
  String get calendarConnectionsTitle => _l10n.horizonCopy10;

  // ------------------------------------------------------------- Empty face

  /// Empty face title (no calendar connected yet).
  String get emptyTitle => _l10n.horizonCopy11;

  /// Empty face guidance when Apple Calendar is not available on this host.
  String get emptyMessage => _l10n.horizonCopy12;

  /// Empty face guidance on iOS where Apple Calendar can also be allowed.
  String get emptyMessageWithApple => _l10n.horizonCopy13;

  /// Empty face primary CTA (must stay "Connect a calendar" in English).
  String get emptyConnectCta => _l10n.horizonCopy14;

  /// Connected-clear empty face title (calendar linked, zero blocks today).
  String get connectedClearTitle => _l10n.horizonCopy15;

  /// Connected-clear empty face guidance.
  String get connectedClearMessage => _l10n.horizonCopy16;

  /// Secondary CTA on the connected-clear face.
  String get manageCalendarsCta => _l10n.horizonCopy9;

  // ---------------------------------------------------------- Error/Offline

  /// Error face title.
  String get errorTitle => _l10n.horizonCopy17;

  /// Error face guidance (only shown when nothing is cached).
  String get errorMessage => _l10n.horizonCopy18;

  /// Offline banner prefix.
  String get offlineBanner => _l10n.horizonCopy19;

  /// Offline banner timestamp suffix.
  String offlineUpdatedAt(String time) => _l10n.horizonCopy20(time);

  /// Semantics label for the loading skeleton.
  String get loadingSemantics => _l10n.horizonCopy21;

  // -------------------------------------------------------------- Highlight

  /// Today's Highlight label.
  String get highlightTitle => _l10n.horizonCopy22;

  /// Shown when today's Highlight is not locked yet.
  String get noHighlight => _l10n.horizonCopy23;

  // ----------------------------------------------------------------- Prayer

  /// Prayer anchors card label.
  String get prayerAnchorsTitle => _l10n.horizonCopy24;

  /// Fajr anchor label.
  String get prayerFajr => _l10n.horizonCopy25;

  /// Dhuhr anchor label.
  String get prayerDhuhr => _l10n.horizonCopy26;

  /// Jumu'ah anchor label (Friday Dhuhr).
  String get prayerJumuah => _l10n.horizonCopy27;

  /// Asr anchor label.
  String get prayerAsr => _l10n.horizonCopy28;

  /// Maghrib anchor label.
  String get prayerMaghrib => _l10n.horizonCopy29;

  /// Isha anchor label.
  String get prayerIsha => _l10n.horizonCopy30;

  /// Sleep anchor label.
  String get prayerSleep => _l10n.horizonCopy31;

  /// Shown when no city is configured for prayer times.
  String get prayerUnset => _l10n.horizonCopy32;

  /// CTA that opens the city picker from the prayer card.
  String get chooseCityCta => _l10n.horizonCopy33;

  /// Secondary action to change the city once configured.
  String get changeCityCta => _l10n.horizonCopy34;

  /// Shown when prayer times failed to load.
  String get prayerError => _l10n.horizonCopy35;

  /// Next anchor line, e.g. `Next · Asr 3:40 PM`.
  String nextPrayer(String name, String time) =>
      _l10n.horizonCopy36(name, time);

  /// Time left before sleep, e.g. `3h 40m awake left`.
  String awakeLeft(String span) => _l10n.horizonCopy37(span);

  // --------------------------------------------------------------- Timeline

  /// Timeline card label.
  String get timelineTitle => _l10n.horizonCopy38;

  /// Timeline empty text when a calendar is connected.
  String get timelineEmptyConnected => _l10n.horizonCopy39;

  /// Timeline empty text when no calendar is connected.
  String get timelineEmptyDisconnected => _l10n.horizonCopy40;

  /// All-day strip label.
  String get allDay => _l10n.horizonCopy41;

  /// Current-time divider label.
  String get nowLabel => _l10n.horizonCopy42;

  /// Timeline kind label for LifeOS-owned blocks.
  String get eventOwned => _l10n.horizonCopy43;

  /// Timeline kind label for external calendar events.
  String get eventExternal => _l10n.horizonCopy44;

  /// Timeline kind label for busy blocks.
  String get eventBusy => _l10n.horizonCopy45;

  /// Timeline kind label for proposed blocks.
  String get eventProposal => _l10n.horizonCopy46;

  /// Event detail sheet title.
  String get eventDetailsTitle => _l10n.horizonCopy47;

  /// Event location label.
  String get locationLabel => _l10n.horizonCopy48;

  /// Event notes label.
  String get notesLabel => _l10n.horizonCopy49;

  /// Event time label.
  String get timeLabel => _l10n.horizonCopy50;

  /// Event kind label.
  String get eventKindLabel => _l10n.horizonCopy51;

  /// Sheet close button (verb).
  String get closeSheet => _l10n.horizonCopy52;

  // ----------------------------------------------------------------- Queues

  /// Work queue title.
  String get workQueueTitle => _l10n.horizonCopy53;

  /// Private queue title.
  String get privateQueueTitle => _l10n.horizonCopy54;

  /// Empty queue copy.
  String get queueEmpty => _l10n.horizonCopy55;

  /// Toggle to hide completed tasks.
  String get hideDone => _l10n.horizonCopy56;

  /// Toggle to show completed tasks again.
  String get showDone => _l10n.horizonCopy57;

  /// Semantics label for a task's completion control.
  String completeTaskSemantics(String title) => _l10n.horizonCopy58(title);

  /// Snackbar after a successful completion.
  String get taskCompleted => _l10n.horizonCopy59;

  /// Snackbar when completion could not reach the server.
  String get taskCompleteFailed => _l10n.horizonCopy60;

  /// Focus action label on a task row.
  String get focusAction => _l10n.horizonCopy61;

  /// Snackbar after focus time is logged.
  String get focusLogged => _l10n.horizonCopy62;

  /// Snackbar when focus time could not be logged.
  String get focusFailed => _l10n.horizonCopy63;

  /// Overdue due-date chip label.
  String get overdue => _l10n.horizonCopy64;

  /// Due-date chip prefix.
  String due(String when) => _l10n.horizonCopy65(when);

  // -------------------------------------------------------------- Telemetry

  /// Screen time ledger card title.
  String get telemetryTitle => _l10n.horizonCopy66;

  /// Deep work row label.
  String get deepWork => _l10n.horizonCopy67;

  /// Maintenance work row label.
  String get workMaintenance => _l10n.horizonCopy68;

  /// Drift row label.
  String get drift => _l10n.horizonCopy69;

  /// Shown when no telemetry exists for today yet.
  String get noTelemetry => _l10n.horizonCopy70;

  /// Badge shown while a Laser/focus session is active.
  String get laserActive => _l10n.horizonCopy71;

  /// Focus score label in the screen time ledger.
  String get focusScoreLabel => _l10n.horizonCopy72;

  // ------------------------------------------------------- Auto-Block Rules

  /// Level 2 Auto-Block Rules panel title.
  String get autoBlockTitle => _l10n.horizonCopy73;

  /// Consent explanation at the top of the Auto-Block Rules panel.
  String get autoBlockIntro => _l10n.horizonCopy74;

  /// `[LifeOS]` tag semantics note.
  String get autoBlockTagNote =>
      _l10n.horizonCopy75(horizonLtrIsolate('[LifeOS]'));

  /// Highlight lock rule title.
  String get ruleHighlightLockTitle => _l10n.horizonCopy22;

  /// Highlight lock rule description.
  String get ruleHighlightLockBody => _l10n.horizonCopy76;

  /// Prayer buffer rule title.
  String get rulePrayerBufferTitle => _l10n.horizonCopy77;

  /// Prayer buffer rule description.
  String get rulePrayerBufferBody => _l10n.horizonCopy78;

  /// Wind-down protection rule title.
  String get ruleWindDownTitle => _l10n.horizonCopy79;

  /// Wind-down protection rule description.
  String get ruleWindDownBody => _l10n.horizonCopy80;

  /// Buffer length label, e.g. `15 min buffer`.
  String bufferMinutes(int minutes) {
    final value = horizonDigits('$minutes', isArabic: isArabic);
    return _l10n.horizonCopy81(value);
  }

  /// Semantics label for the buffer decrement control.
  String get bufferDecrease => _l10n.horizonCopy82;

  /// Semantics label for the buffer increment control.
  String get bufferIncrease => _l10n.horizonCopy83;

  /// Shown when the auto-rules list could not be loaded.
  String get autoBlockLoadFailed => _l10n.horizonCopy84;

  /// Shown when saving a rule failed and the optimistic change was reverted.
  String get autoBlockSaveFailed => _l10n.horizonCopy85;

  /// Honest state when the backend does not expose auto-rules yet.
  String get autoBlockUnavailable => _l10n.horizonCopy86;

  // ----------------------------------------------------------- Connect sheet

  /// Google provider row title.
  String get googleTitle => _l10n.horizonCopy87;

  /// Google row guidance when disconnected.
  String get googleDisconnectedHint => _l10n.horizonCopy88;

  /// Primary Google connect button.
  String get connectGoogleCta => _l10n.horizonCopy89;

  /// Button label while the consent URL is being fetched.
  String get openingGoogle => _l10n.horizonCopy90;

  /// Guidance shown while the browser consent page is open.
  String get waitingForBrowser => _l10n.horizonCopy91;

  /// Cancel the in-flight connection attempt.
  String get cancel => _l10n.horizonCopy92;

  /// Manual status check while waiting for the browser.
  String get checkConnection => _l10n.horizonCopy93;

  /// Label while a status check is in flight.
  String get checkingConnection => _l10n.horizonCopy7;

  /// Connected account line.
  String connectedAs(String email) =>
      _l10n.horizonCopy94(horizonLtrIsolate(email));

  /// Last sync line.
  String lastSync(String time) => _l10n.horizonCopy95(time);

  /// Shown when connected but never synced yet.
  String get noSyncYet => _l10n.horizonCopy96;

  /// Guidance when the stored Google token expired.
  String get tokenExpiredMessage => _l10n.horizonCopy97;

  /// Disconnect button on the connected Google row.
  String get disconnectCta => _l10n.horizonCopy98;

  /// Disconnect confirmation dialog title.
  String get disconnectDialogTitle => _l10n.horizonCopy99;

  /// Disconnect confirmation dialog body.
  String get disconnectDialogMessage => _l10n.horizonCopy100;

  /// Dialog action that keeps the connection.
  String get disconnectKeep => _l10n.horizonCopy101;

  /// Dialog action confirming disconnect.
  String get disconnectConfirm => _l10n.horizonCopy102;

  /// Inline confirmation after disconnecting.
  String get disconnectedNotice => _l10n.horizonCopy103;

  /// Inline confirmation after the OAuth return reports connected.
  String get connectedNotice => _l10n.horizonCopy104;

  /// Shown when disconnect failed.
  String get disconnectFailed => _l10n.horizonCopy105;

  /// Apple provider row title.
  String get appleTitle => _l10n.horizonCopy106;

  /// Apple row guidance when access is not granted yet.
  String get appleDisconnectedHint => _l10n.horizonCopy107;

  /// Apple permission button.
  String get appleAllowCta => _l10n.horizonCopy108;

  /// Apple connected status line.
  String get appleConnected => _l10n.horizonCopy109;

  /// Apple permission denied guidance.
  String get appleDenied => _l10n.horizonCopy110;

  /// Button opening the OS app settings page.
  String get openSettingsCta => _l10n.horizonCopy111;

  /// Honest note on platforms where the EventKit host is not registered.
  String get appleUnavailable => _l10n.horizonCopy112;

  // ------------------------------------------------------------ Error copy

  /// Maps a structured connector error code to calm, actionable copy.
  String connectErrorFor(String code) => switch (code) {
    'access_denied' => _l10n.horizonCopy113,
    'invalid_state' => _l10n.horizonCopy114,
    'state_expired' => _l10n.horizonCopy115,
    'config_missing' => _l10n.horizonCopy116,
    'oauth_exchange_failed' => _l10n.horizonCopy117,
    'network' => _l10n.horizonCopy118,
    'launch_failed' => _l10n.horizonCopy119,
    'disconnect_failed' => disconnectFailed,
    _ => _l10n.horizonCopy120,
  };
}
