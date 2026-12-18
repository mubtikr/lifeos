/// Feature-local bilingual copy for the Horizon experience (EN/AR).
///
/// Kept inside `lib/features/horizon/` because the shared ARB files are owned
/// by other tasks (same convention as `war_room_strings.dart`). Arabic copy
/// follows SCREEN_RESEARCH Chapter 6 §2.6 and the `ux-writing-arabic` oracle:
/// active voice, verb+noun buttons, no calques, no passive "تم", and no
/// "فشل" (T-W6-01 / T-P6-09).
library;

import 'package:lifeos_app/features/horizon/l10n/horizon_formats.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Horizon copy in both supported languages.
class HorizonStrings {
  const HorizonStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory HorizonStrings.of(BuildContext context) =>
      HorizonStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ----------------------------------------------------------------- Header

  /// Screen title.
  String get title => _t('Horizon', 'الأفق');

  /// Date chip prefix on the header.
  String get todayLabel => _t('Today', 'اليوم');

  /// Refresh action label / tooltip.
  String get refresh => _t('Refresh', 'حدّث');

  /// Generic retry action label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Connector pill label when at least one calendar is connected.
  String get connectorConnected => _t('Connected', 'متصل');

  /// Connector pill label when no calendar is connected.
  String get connectorNotConnected => _t('Not connected', 'غير متصل');

  /// Connector pill label while the first load is still resolving status.
  String get connectorChecking => _t('Checking…', 'جارٍ التحقق…');

  /// Connector pill label when the Google token needs re-consent.
  String get connectorReconnect => _t('Reconnect', 'أعد الربط');

  /// Semantics hint on the tappable status pill.
  String get connectorPillHint => _t('Manage calendars', 'أدر التقاويم');

  /// Title of the calendar management sheet.
  String get calendarConnectionsTitle =>
      _t('Calendars & connections', 'التقاويم والاتصالات');

  // ------------------------------------------------------------- Empty face

  /// Empty face title (no calendar connected yet).
  String get emptyTitle =>
      _t('Start from today’s Horizon', 'ابدأ من أفق اليوم');

  /// Empty face guidance when Apple Calendar is not available on this host.
  String get emptyMessage => _t(
    'Connect Google Calendar to see your busy blocks, prayer anchors, and '
        'today’s Highlight on one timeline.',
    'اربط تقويم Google لعرض مواعيدك المشغولة ومرتكزات الصلاة وإنجاز اليوم '
        'في خط زمني واحد.',
  );

  /// Empty face guidance on iOS where Apple Calendar can also be allowed.
  String get emptyMessageWithApple => _t(
    'Connect Google Calendar or allow Apple Calendar to see your busy '
        'blocks, prayer anchors, and today’s Highlight on one timeline.',
    'اربط تقويم Google أو اسمح لتقويم Apple لعرض مواعيدك المشغولة ومرتكزات '
        'الصلاة وإنجاز اليوم في خط زمني واحد.',
  );

  /// Empty face primary CTA (must stay "Connect a calendar" in English).
  String get emptyConnectCta => _t('Connect a calendar', 'اربط تقويمًا');

  /// Connected-clear empty face title (calendar linked, zero blocks today).
  String get connectedClearTitle =>
      _t('Your day is clear', 'يومك خالٍ من المواعيد');

  /// Connected-clear empty face guidance.
  String get connectedClearMessage => _t(
    'No blocks are scheduled today. Your prayer anchors and Highlight still '
        'shape the day.',
    'لا مواعيد مجدولة اليوم. تبقى مرتكزات الصلاة وإنجاز اليوم أساس يومك.',
  );

  /// Secondary CTA on the connected-clear face.
  String get manageCalendarsCta => _t('Manage calendars', 'أدر التقاويم');

  // ---------------------------------------------------------- Error/Offline

  /// Error face title.
  String get errorTitle => _t('Horizon couldn’t load', 'تعذّر تحميل الأفق');

  /// Error face guidance (only shown when nothing is cached).
  String get errorMessage => _t(
    'We couldn’t load your Horizon just now. Check your connection and try '
        'again.',
    'تعذّر تحميل بيانات الأفق الآن. تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Offline banner prefix.
  String get offlineBanner => _t(
    'Offline — showing your last saved data',
    'غير متصل — نعرض آخر بيانات محفوظة',
  );

  /// Offline banner timestamp suffix.
  String offlineUpdatedAt(String time) =>
      _t('Updated $time', 'آخر تحديث $time');

  /// Semantics label for the loading skeleton.
  String get loadingSemantics => _t('Loading your Horizon', 'جارٍ تحميل أفقك');

  // -------------------------------------------------------------- Highlight

  /// Today's Highlight label.
  String get highlightTitle => _t('Today’s Highlight', 'إنجاز اليوم');

  /// Shown when today's Highlight is not locked yet.
  String get noHighlight =>
      _t('No Highlight locked yet.', 'لم تثبّت إنجاز اليوم بعد.');

  // ----------------------------------------------------------------- Prayer

  /// Prayer anchors card label.
  String get prayerAnchorsTitle => _t('Prayer anchors', 'مرتكزات الصلاة');

  /// Fajr anchor label.
  String get prayerFajr => _t('Fajr', 'الفجر');

  /// Dhuhr anchor label.
  String get prayerDhuhr => _t('Dhuhr', 'الظهر');

  /// Jumu'ah anchor label (Friday Dhuhr).
  String get prayerJumuah => _t('Jumu’ah', 'الجمعة');

  /// Asr anchor label.
  String get prayerAsr => _t('Asr', 'العصر');

  /// Maghrib anchor label.
  String get prayerMaghrib => _t('Maghrib', 'المغرب');

  /// Isha anchor label.
  String get prayerIsha => _t('Isha', 'العشاء');

  /// Sleep anchor label.
  String get prayerSleep => _t('Sleep', 'النوم');

  /// Shown when no city is configured for prayer times.
  String get prayerUnset => _t(
    'Choose your city to see prayer anchors.',
    'اختر مدينتك لعرض مرتكزات الصلاة.',
  );

  /// CTA that opens the city picker from the prayer card.
  String get chooseCityCta => _t('Choose city', 'اختر المدينة');

  /// Secondary action to change the city once configured.
  String get changeCityCta => _t('Change city', 'غيّر المدينة');

  /// Shown when prayer times failed to load.
  String get prayerError => _t(
    'Couldn’t load prayer times right now. Try again.',
    'تعذّر تحميل مواعيد الصلاة الآن. أعد المحاولة.',
  );

  /// Next anchor line, e.g. `Next · Asr 3:40 PM`.
  String nextPrayer(String name, String time) =>
      _t('Next · $name $time', 'التالي · $name $time');

  /// Time left before sleep, e.g. `3h 40m awake left`.
  String awakeLeft(String span) => _t('$span awake left', 'باقٍ $span');

  // --------------------------------------------------------------- Timeline

  /// Timeline card label.
  String get timelineTitle => _t('Today’s timeline', 'الخط الزمني لليوم');

  /// Timeline empty text when a calendar is connected.
  String get timelineEmptyConnected => _t(
    'Nothing is scheduled today. Add a block or enjoy the open space.',
    'لا شيء مجدول اليوم. أضف موعدًا أو استمتع بوقتك.',
  );

  /// Timeline empty text when no calendar is connected.
  String get timelineEmptyDisconnected => _t(
    'Nothing is scheduled yet. Connect a calendar to bring in your blocks.',
    'لا شيء مجدول بعد. اربط تقويمًا لإضافة مواعيدك.',
  );

  /// All-day strip label.
  String get allDay => _t('All day', 'طوال اليوم');

  /// Current-time divider label.
  String get nowLabel => _t('Now', 'الآن');

  /// Timeline kind label for LifeOS-owned blocks.
  String get eventOwned => _t('LifeOS block', 'فترة LifeOS');

  /// Timeline kind label for external calendar events.
  String get eventExternal => _t('External event', 'موعد خارجي');

  /// Timeline kind label for busy blocks.
  String get eventBusy => _t('Busy', 'مشغول');

  /// Timeline kind label for proposed blocks.
  String get eventProposal => _t('Proposed block', 'فترة مقترحة');

  /// Event detail sheet title.
  String get eventDetailsTitle => _t('Event details', 'تفاصيل الموعد');

  /// Event location label.
  String get locationLabel => _t('Location', 'المكان');

  /// Event notes label.
  String get notesLabel => _t('Notes', 'ملاحظات');

  /// Event time label.
  String get timeLabel => _t('Time', 'الوقت');

  /// Event kind label.
  String get eventKindLabel => _t('Type', 'النوع');

  /// Sheet close button (verb).
  String get closeSheet => _t('Close', 'أغلق');

  // ----------------------------------------------------------------- Queues

  /// Work queue title.
  String get workQueueTitle => _t('Work', 'العمل');

  /// Private queue title.
  String get privateQueueTitle => _t('Private', 'الخاص');

  /// Empty queue copy.
  String get queueEmpty => _t(
    'ClickUp tasks appear here after a workspace is connected.',
    'ستظهر مهام ClickUp هنا بعد ربط مساحة العمل.',
  );

  /// Toggle to hide completed tasks.
  String get hideDone => _t('Hide done', 'أخفِ المنجز');

  /// Toggle to show completed tasks again.
  String get showDone => _t('Show done', 'أظهر المنجز');

  /// Semantics label for a task's completion control.
  String completeTaskSemantics(String title) => _t(
    'Mark done: $title',
    'أنجز المهمة: $title',
  );

  /// Snackbar after a successful completion.
  String get taskCompleted => _t('Task marked done.', 'سجّلنا إنجاز المهمة.');

  /// Snackbar when completion could not reach the server.
  String get taskCompleteFailed => _t(
    'Couldn’t complete the task. Try again.',
    'تعذّر إكمال المهمة. أعد المحاولة.',
  );

  /// Focus action label on a task row.
  String get focusAction => _t('Log 25 min focus', 'سجّل تركيز ٢٥ دقيقة');

  /// Snackbar after focus time is logged.
  String get focusLogged => _t('Focus time logged.', 'سجّلنا وقت التركيز.');

  /// Snackbar when focus time could not be logged.
  String get focusFailed => _t(
    'Couldn’t log focus time. Try again.',
    'تعذّر تسجيل وقت التركيز. أعد المحاولة.',
  );

  /// Overdue due-date chip label.
  String get overdue => _t('Overdue', 'متأخرة');

  /// Due-date chip prefix.
  String due(String when) => _t('Due $when', 'تستحق $when');

  // -------------------------------------------------------------- Telemetry

  /// Screen time ledger card title.
  String get telemetryTitle => _t('Screen time ledger', 'سجل وقت الشاشة');

  /// Deep work row label.
  String get deepWork => _t('Deep work', 'عمل عميق');

  /// Maintenance work row label.
  String get workMaintenance => _t('Maintenance work', 'أعمال المتابعة');

  /// Drift row label.
  String get drift => _t('Drift', 'تشتت');

  /// Shown when no telemetry exists for today yet.
  String get noTelemetry => _t(
    'No tracked sessions yet today. Sessions you run in Today appear here.',
    'لم نسجّل أي جلسات اليوم بعد. تظهر هنا الجلسات التي تبدأها من «اليوم».',
  );

  /// Badge shown while a Laser/focus session is active.
  String get laserActive => _t('Focus session running', 'جلسة تركيز جارية');

  /// Focus score label in the screen time ledger.
  String get focusScoreLabel => _t('Focus score', 'درجة التركيز');

  // ------------------------------------------------------- Auto-Block Rules

  /// Level 2 Auto-Block Rules panel title.
  String get autoBlockTitle => _t('Auto-Block Rules', 'قواعد الحجب التلقائي');

  /// Consent explanation at the top of the Auto-Block Rules panel.
  String get autoBlockIntro => _t(
    'Choose which protected windows LifeOS may hold on your calendar for you. '
        'Everything else keeps asking for your approval first.',
    'اختر الفترات المحمية التي يحجزها LifeOS في تقويمك تلقائيًا بعد تفعيلها. '
        'وما عداها يبقى بانتظار موافقتك أولًا.',
  );

  /// `[LifeOS]` tag semantics note.
  String get autoBlockTagNote => _t(
    'Auto-blocked events carry the ${horizonLtrIsolate('[LifeOS]')} tag so you '
        'can tell them apart at a glance.',
    'تحمل الفترات المحجوبة تلقائيًا وسم ${horizonLtrIsolate('[LifeOS]')} '
        'لتميّزها بنظرة سريعة.',
  );

  /// Highlight lock rule title.
  String get ruleHighlightLockTitle => _t('Today’s Highlight', 'إنجاز اليوم');

  /// Highlight lock rule description.
  String get ruleHighlightLockBody => _t(
    'Hold your locked Highlight window so meetings don’t land on it.',
    'احجز فترة إنجاز اليوم المثبّت حتى لا تقع الاجتماعات عليها.',
  );

  /// Prayer buffer rule title.
  String get rulePrayerBufferTitle => _t('Prayer time buffers', 'هوامش الصلاة');

  /// Prayer buffer rule description.
  String get rulePrayerBufferBody => _t(
    'Keep a quiet buffer around each prayer anchor.',
    'احفظ هامشًا هادئًا حول كل صلاة.',
  );

  /// Wind-down protection rule title.
  String get ruleWindDownTitle =>
      _t('Wind-down protection', 'حماية وقت ما قبل النوم');

  /// Wind-down protection rule description.
  String get ruleWindDownBody => _t(
    'Keep the time before sleep free of new blocks.',
    'أبقِ الفترة قبل النوم خالية من المواعيد الجديدة.',
  );

  /// Buffer length label, e.g. `15 min buffer`.
  String bufferMinutes(int minutes) {
    final value = horizonDigits('$minutes', isArabic: isArabic);
    return _t('$value min buffer', 'هامش $value دقيقة');
  }

  /// Semantics label for the buffer decrement control.
  String get bufferDecrease =>
      _t('Reduce buffer by 5 minutes', 'قلّل الهامش ٥ دقائق');

  /// Semantics label for the buffer increment control.
  String get bufferIncrease =>
      _t('Add 5 minutes to buffer', 'زد الهامش ٥ دقائق');

  /// Shown when the auto-rules list could not be loaded.
  String get autoBlockLoadFailed => _t(
    'Couldn’t load Auto-Block Rules. Try again.',
    'تعذّر تحميل قواعد الحجب التلقائي. أعد المحاولة.',
  );

  /// Shown when saving a rule failed and the optimistic change was reverted.
  String get autoBlockSaveFailed => _t(
    'Couldn’t save this rule. Try again.',
    'تعذّر حفظ هذه القاعدة. أعد المحاولة.',
  );

  /// Honest state when the backend does not expose auto-rules yet.
  String get autoBlockUnavailable => _t(
    'Auto-Block Rules aren’t available on this server yet. Your calendar '
        'stays on propose-and-ask.',
    'قواعد الحجب التلقائي غير متاحة على هذا الخادم بعد. يبقى تقويمك على وضع '
        'الاقتراح والموافقة.',
  );

  // ----------------------------------------------------------- Connect sheet

  /// Google provider row title.
  String get googleTitle => _t('Google Calendar', 'تقويم Google');

  /// Google row guidance when disconnected.
  String get googleDisconnectedHint => _t(
    'Connect Google Calendar to see your events and busy blocks here.',
    'اربط تقويم Google لعرض أحداثك ومواعيدك المشغولة هنا.',
  );

  /// Primary Google connect button.
  String get connectGoogleCta =>
      _t('Connect Google Calendar', 'اربط تقويم Google');

  /// Button label while the consent URL is being fetched.
  String get openingGoogle => _t('Opening Google…', 'جارٍ فتح Google…');

  /// Guidance shown while the browser consent page is open.
  String get waitingForBrowser => _t(
    'Finish signing in in your browser, then return here.',
    'أكمل تسجيل الدخول في المتصفح ثم عُد إلى هنا.',
  );

  /// Cancel the in-flight connection attempt.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Manual status check while waiting for the browser.
  String get checkConnection => _t('Check connection', 'تحقق من الاتصال');

  /// Label while a status check is in flight.
  String get checkingConnection => _t('Checking…', 'جارٍ التحقق…');

  /// Connected account line.
  String connectedAs(String email) => _t(
    'Connected as ${horizonLtrIsolate(email)}',
    'متصل بالحساب ${horizonLtrIsolate(email)}',
  );

  /// Last sync line.
  String lastSync(String time) => _t('Last sync $time', 'آخر مزامنة $time');

  /// Shown when connected but never synced yet.
  String get noSyncYet => _t('Not synced yet', 'لم تتم المزامنة بعد');

  /// Guidance when the stored Google token expired.
  String get tokenExpiredMessage => _t(
    'Your Google connection expired. Reconnect to keep syncing.',
    'انتهت صلاحية ربط Google. أعد الربط لمتابعة المزامنة.',
  );

  /// Disconnect button on the connected Google row.
  String get disconnectCta =>
      _t('Disconnect Google Calendar', 'افصل تقويم Google');

  /// Disconnect confirmation dialog title.
  String get disconnectDialogTitle =>
      _t('Disconnect Google Calendar?', 'هل تريد فصل تقويم Google؟');

  /// Disconnect confirmation dialog body.
  String get disconnectDialogMessage => _t(
    'LifeOS stops syncing your Google events. Blocks LifeOS already wrote to '
        'Google Calendar stay there.',
    'سيتوقف LifeOS عن مزامنة أحداث Google. الفترات التي كتبها LifeOS في تقويم '
        'Google تبقى كما هي.',
  );

  /// Dialog action that keeps the connection.
  String get disconnectKeep => _t('Keep connected', 'أبقِ الاتصال');

  /// Dialog action confirming disconnect.
  String get disconnectConfirm => _t('Disconnect', 'افصل');

  /// Inline confirmation after disconnecting.
  String get disconnectedNotice =>
      _t('Google Calendar disconnected.', 'فصلنا تقويم Google.');

  /// Inline confirmation after the OAuth return reports connected.
  String get connectedNotice =>
      _t('Google Calendar connected.', 'أصبح تقويم Google متصلاً.');

  /// Shown when disconnect failed.
  String get disconnectFailed => _t(
    'Couldn’t disconnect Google Calendar. Try again.',
    'تعذّر فصل تقويم Google. أعد المحاولة.',
  );

  /// Apple provider row title.
  String get appleTitle => _t('Apple Calendar', 'تقويم Apple');

  /// Apple row guidance when access is not granted yet.
  String get appleDisconnectedHint => _t(
    'See your Apple Calendar busy blocks next to your day.',
    'اعرض مواعيد تقويم Apple المشغولة بجانب يومك.',
  );

  /// Apple permission button.
  String get appleAllowCta =>
      _t('Allow Apple Calendar access', 'اسمح بالوصول إلى تقويم Apple');

  /// Apple connected status line.
  String get appleConnected => _t(
    'Apple Calendar is connected.',
    'أصبح تقويم Apple متصلاً.',
  );

  /// Apple permission denied guidance.
  String get appleDenied => _t(
    'We couldn’t access Apple Calendar. Turn on access in Settings to sync '
        'your events.',
    'لم نتمكن من الوصول إلى تقويم Apple. فعّل الوصول من الإعدادات لمزامنة '
        'أحداثك.',
  );

  /// Button opening the OS app settings page.
  String get openSettingsCta => _t('Open Settings', 'افتح الإعدادات');

  /// Honest note on platforms where the EventKit host is not registered.
  String get appleUnavailable => _t(
    'Apple Calendar sync is available on iPhone only for now.',
    'مزامنة تقويم Apple متاحة على iPhone حاليًا.',
  );

  // ------------------------------------------------------------ Error copy

  /// Maps a structured connector error code to calm, actionable copy.
  String connectErrorFor(String code) => switch (code) {
    'access_denied' => _t(
      'You did not grant access. Connect again whenever you are ready.',
      'لم تمنح الوصول. أعد الربط متى شئت.',
    ),
    'invalid_state' => _t(
      'This connection request is no longer valid. Start again.',
      'طلب الربط هذا لم يعد صالحًا. ابدأ من جديد.',
    ),
    'state_expired' => _t(
      'The connection request expired. Start again.',
      'انتهت صلاحية طلب الربط. ابدأ من جديد.',
    ),
    'config_missing' => _t(
      'Google Calendar isn’t configured on this server yet. Contact support or '
          'try again later.',
      'لم يُفعّل تقويم Google على هذا الخادم بعد. تواصل مع الدعم أو أعد '
          'المحاولة لاحقًا.',
    ),
    'oauth_exchange_failed' => _t(
      'Google didn’t complete the sign-in. Try again.',
      'لم يكمل Google تسجيل الدخول. أعد المحاولة.',
    ),
    'network' => _t(
      'Check your connection, then try again.',
      'تحقق من اتصالك ثم أعد المحاولة.',
    ),
    'launch_failed' => _t(
      'Couldn’t open the browser. Try again.',
      'تعذّر فتح المتصفح. أعد المحاولة.',
    ),
    'disconnect_failed' => disconnectFailed,
    _ => _t(
      'Couldn’t connect Google Calendar. Try again.',
      'تعذّر ربط تقويم Google. أعد المحاولة.',
    ),
  };
}
