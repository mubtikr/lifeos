/// Feature-local bilingual copy for sensory nodes, the privacy kill-switch
/// pill, post-meeting promise triage and the 3-line HUD brief (EN/AR).
library;

import 'package:api_client/api.dart';
import 'package:flutter/widgets.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';
import 'package:lifeos_ui/lifeos_ui.dart';

/// Exact sensory, privacy and promise-ledger copy.
class SensoryStrings {
  const SensoryStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory SensoryStrings.of(BuildContext context) => SensoryStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Direct construction for pure copy tests.
  const SensoryStrings.forLanguage({required this.isArabic});

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ----------------------------------------------------------------- Shared

  /// Shared retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Generic action failure copy.
  String get actionFailed => _t(
    'Couldn’t complete that step. Try again.',
    'تعذّر إكمال الخطوة. أعد المحاولة.',
  );

  // ------------------------------------------------------------------- Panel

  /// Panel title inside Connectors & Settings.
  String get title => _t('Sensory Nodes', 'عُقد الاستشعار');

  /// Panel subtitle.
  String get subtitle => _t(
    'Living-room mic, smart glasses and Mac capture — each node keeps zero '
        'raw audio.',
    'ميكروفون غرفة المعيشة والنظارة الذكية والتقاط Mac — كل عقدة تحفظ صفر '
        'صوت خام.',
  );

  /// Loading copy for the panel.
  String get loading =>
      _t('Loading sensory nodes…', 'جارٍ تحميل عُقد الاستشعار…');

  /// Error title when the dashboard fails.
  String get errorTitle =>
      _t('Couldn’t load sensory nodes', 'تعذّر تحميل عُقد الاستشعار');

  /// Error message when the dashboard fails.
  String get errorMessage => _t(
    'Check your connection and try again. Your privacy settings stay safe.',
    'تحقق من اتصالك ثم أعد المحاولة. إعدادات الخصوصية في أمان.',
  );

  /// Offline/cached banner copy.
  String get offlineBanner => _t(
    'You’re offline — showing the last sensory snapshot.',
    'أنت غير متصل — نعرض آخر لقطة من عُقد الاستشعار.',
  );

  /// Zero-raw-audio retention badge.
  String get retentionBadge => _t('Zero raw audio kept', 'لا نحفظ الصوت الخام');

  /// Empty state title.
  String get emptyTitle => _t('No sensory nodes yet', 'لا عُقد استشعار بعد');

  /// Empty state message.
  String get emptyMessage => _t(
    'Add a living-room mic, pair smart glasses, or enable Mac '
        'ScreenCaptureKit to capture meetings locally.',
    'أضف ميكروفون غرفة المعيشة أو اربط نظارة ذكية أو فعّل التقاط Mac '
        'لتسجيل الاجتماعات محلياً.',
  );

  /// Global pause banner.
  String get listeningPausedBanner => _t(
    'Listening is paused on every node.',
    'الاستماع متوقف مؤقتاً على كل العقد.',
  );

  /// Resume global listening action.
  String get resumeListeningAction => _t('Resume Listening', 'استأنف الاستماع');

  /// Resume snackbar.
  String get resumeListeningSnack => _t(
    'Listening resumed where sanctuary allows.',
    'استأنفت الاستماع حيث تسمح الحماية.',
  );

  /// Refresh tooltip.
  String get refreshTooltip =>
      _t('Refresh sensory nodes', 'حدّث عُقد الاستشعار');

  /// Living-room mic modality label.
  String get modalityMic => _t('Living-room mic', 'ميكروفون غرفة المعيشة');

  /// Smart glasses modality label.
  String get modalityGlasses => _t('Smart glasses', 'نظارة ذكية');

  /// Mac ScreenCaptureKit modality label.
  String get modalityMac => _t('Mac ScreenCaptureKit', 'التقاط شاشة Mac');

  /// Modality caption for an unknown wire value.
  String get modalityUnknown => _t('Sensor node', 'عقدة استشعار');

  /// Quick actions heading when nodes are missing.
  String get addNodeTitle => _t('Add a node', 'أضف عقدة');

  /// Add mic action.
  String get addMicAction =>
      _t('Add living-room mic', 'أضف ميكروفون غرفة المعيشة');

  /// Pair glasses action.
  String get pairGlassesAction => _t('Pair smart glasses', 'اربط نظارة ذكية');

  /// Enable Mac capture action.
  String get enableMacAction =>
      _t('Enable Mac ScreenCaptureKit', 'فعّل التقاط شاشة Mac');

  /// Display name for a newly added mic.
  String get livingRoomMicName =>
      _t('Living Room Mic', 'ميكروفون غرفة المعيشة');

  /// Display name for newly paired glasses.
  String get smartGlassesName => _t('Smart Glasses', 'النظارة الذكية');

  /// Display name for the Mac capture node.
  String get macCaptureName => _t('Mac ScreenCaptureKit', 'التقاط شاشة Mac');

  /// Snackbar after adding the mic.
  String get micAddedSnack =>
      _t('Living-room mic added.', 'أضفت ميكروفون غرفة المعيشة.');

  /// Snackbar after pairing glasses.
  String get glassesPairedSnack =>
      _t('Smart glasses paired.', 'ربطت النظارة الذكية.');

  /// Snackbar after enabling Mac capture.
  String get macEnabledSnack =>
      _t('Mac ScreenCaptureKit enabled.', 'فعّلت التقاط شاشة Mac.');

  /// Modality caption helper.
  String modalityLabel(String modality) => switch (modality) {
    'mic' => modalityMic,
    'glasses' => modalityGlasses,
    'mac_screencapture' => modalityMac,
    _ => modalityUnknown,
  };

  // ------------------------------------------------------------- Device rows

  /// Listening status pill.
  String get statusListening => _t('Listening', 'يستمع');

  /// Sanctuary muted during prayer status pill.
  String get statusSanctuaryPrayer =>
      _t('Sanctuary Muted — Prayer', 'مكتوم للحماية — صلاة');

  /// Sanctuary muted during sleep hours status pill.
  String get statusSanctuarySleep =>
      _t('Sanctuary Muted — Sleep', 'مكتوم للحماية — نوم');

  /// Paused status pill.
  String get statusPaused => _t('Paused', 'متوقف مؤقتاً');

  /// Offline status pill.
  String get statusOffline => _t('Offline', 'غير متصل');

  /// Pause one device action.
  String get pauseDeviceAction => _t('Pause', 'أوقف مؤقتاً');

  /// Resume one device action.
  String get resumeDeviceAction => _t('Resume', 'استأنف');

  /// Snackbar after pausing one node.
  String get pauseDeviceSnack => _t('Node paused.', 'أوقفت العقدة مؤقتاً.');

  /// Snackbar after resuming one node.
  String get resumeDeviceSnack =>
      _t('Node listening again.', 'أعدت العقدة للاستماع.');

  /// Edit schedules action.
  String get editSchedulesAction => _t('Mute schedules', 'جداول الكتم');

  /// Empty schedules caption.
  String get noMuteSchedules => _t('No mute schedules yet', 'لا جداول كتم بعد');

  /// Mute schedule sheet title.
  String get muteSchedulesTitle => _t('Mute schedules', 'جداول الكتم');

  /// Mute schedule sheet helper.
  String get muteSchedulesHelper => _t(
    'Pause capture automatically during the windows you choose.',
    'أوقف الالتقاط تلقائياً خلال الأوقات التي تختارها.',
  );

  /// Add work hours preset.
  String get workHoursPreset => _t('Add work hours', 'أضف ساعات العمل');

  /// Add sleep hours preset.
  String get sleepHoursPreset => _t('Add sleep hours', 'أضف ساعات النوم');

  /// Save schedules action.
  String get saveSchedulesAction => _t('Save schedules', 'احفظ الجداول');

  /// Schedule saved snackbar.
  String get schedulesSavedSnack =>
      _t('Mute schedules saved.', 'حفظت جداول الكتم.');

  /// Remove schedule tooltip.
  String get removeScheduleTooltip => _t('Remove schedule', 'أزل الجدول');

  /// No schedules in the editor yet.
  String get schedulesEditorEmpty => _t(
    'No mute windows yet — add work or sleep hours below.',
    'لا نوافذ كتم بعد — أضف ساعات العمل أو النوم أدناه.',
  );

  /// Every-day day summary.
  String get everyDay => _t('Every day', 'كل يوم');

  /// Weekdays summary.
  String get weekdays => _t('Weekdays', 'أيام الأسبوع');

  /// Work preset label.
  String get workPresetLabel => _t('Work', 'العمل');

  /// Sleep preset label.
  String get sleepPresetLabel => _t('Sleep', 'النوم');

  String _localizedPreset(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return '';
    if (value.toLowerCase() == 'work') return workPresetLabel;
    if (value.toLowerCase() == 'sleep') return sleepPresetLabel;
    return value;
  }

  String _dayName(int day) {
    const en = [
      'Sun',
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
    ];
    const ar = [
      'الأحد',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
    ];
    final names = isArabic ? ar : en;
    if (day < 0 || day >= names.length) return '$day';
    return names[day];
  }

  String _daysLabel(List<int> days) {
    if (days.isEmpty || days.toSet().length >= 7) return everyDay;
    final set = days.toSet();
    if (set.length == 5 && set.containsAll(const [1, 2, 3, 4, 5])) {
      return weekdays;
    }
    final sorted = set.toList()..sort();
    return sorted.map(_dayName).join(isArabic ? '، ' : ', ');
  }

  /// Formats a mute schedule as `Label · Days · HH:mm–HH:mm`.
  String scheduleSummary(MuteScheduleDto schedule) {
    final label = _localizedPreset(schedule.label);
    final days = _daysLabel(schedule.days);
    final start = formatSensoryMinute(schedule.startMinute);
    final end = formatSensoryMinute(schedule.endMinute);
    final range = bidiIsolateLtr('$start–$end');
    final core = '$days · $range';
    return label.isEmpty ? core : '$label · $core';
  }

  // ------------------------------------------------------- Privacy kill-switch

  /// Kill-switch pill title.
  String get killSwitchTitle =>
      _t('Ambient listening is on', 'الاستماع المحيطي مفعّل');

  /// Kill-switch pill subtitle.
  String get killSwitchSubtitle => _t(
    'Mic or glasses are streaming. Pause or forget the last 5 minutes anytime.',
    'الميكروفون أو النظارة يبثان الآن. أوقف الاستماع أو امحُ آخر 5 دقائق '
        'في أي وقت.',
  );

  /// 1-tap Pause Listening button.
  String get pauseListeningAction => _t('Pause Listening', 'أوقف الاستماع');

  /// 1-tap Forget Last 5 Min button.
  String get forgetFiveAction => _t('Forget Last 5 Min', 'انسَ آخر 5 دقائق');

  /// Snackbar after Pause Listening.
  String get listeningPausedSnack =>
      _t('Listening paused on every node.', 'أوقفت الاستماع على كل العقد.');

  /// Snackbar after Forget Last 5 Min with purge counts.
  String forgetSnack(PurgeCountsDto purge) {
    final events = purge.eventsWiped;
    final facts = purge.factsWiped;
    final transcripts = purge.transcriptsWiped;
    if (events == 0 && facts == 0 && transcripts == 0) {
      return _t(
        'Forget Last 5 Min done — nothing new to wipe.',
        'محوت آخر 5 دقائق — لا جديد يُمحى.',
      );
    }
    return _t(
      'Wiped the last 5 minutes: $events events, $facts facts, '
          '$transcripts transcripts.',
      'محوت آخر 5 دقائق: $events حدثاً، $facts حقيقة، $transcripts نصاً.',
    );
  }

  // ------------------------------------------------------------ Promise triage

  /// Triage card title.
  String get triageTitle => _t('Post-meeting promises', 'وعود ما بعد الاجتماع');

  /// Triage card subtitle.
  String get triageSubtitle => _t(
    'Approve what the room heard, then LifeOS files it in ClickUp and suggests '
        'a calendar block.',
    'وافق على ما سمعه الاجتماع، فيسجله LifeOS في ClickUp ويقترح موعداً '
        'في التقويم.',
  );

  /// Owed-by-me bucket label.
  String get owedByMe => _t('Owed by Me', 'عليّ أنا');

  /// Waiting-for bucket label.
  String get waitingFor => _t('Waiting For', 'بانتظار الآخرين');

  /// 1-tap approve action.
  String get approveAction => _t('Approve', 'وافق');

  /// Approved pill label.
  String get approvedTag => _t('Approved', 'موافَق عليه');

  /// Snackbar after approving a promise.
  String get approvedSnack => _t(
    'Approved — added to ClickUp with a calendar suggestion.',
    'وافقت — أضفته إلى ClickUp مع اقتراح في التقويم.',
  );

  /// Triage empty title.
  String get triageEmptyTitle =>
      _t('No promises waiting', 'لا وعود تنتظر الموافقة');

  /// Triage empty message.
  String get triageEmptyMessage => _t(
    'Meeting promises and follow-ups will appear here for 1-tap approval.',
    'ستظهر وعود الاجتماعات والمتابعات هنا للموافقة بلمسة واحدة.',
  );

  /// Triage loading copy.
  String get triageLoading =>
      _t('Loading meeting promises…', 'جارٍ تحميل وعود الاجتماعات…');

  /// Triage error title.
  String get triageErrorTitle =>
      _t('Couldn’t load meeting promises', 'تعذّر تحميل وعود الاجتماعات');

  /// Triage error message.
  String get triageErrorMessage => _t(
    'Check your connection and try again. Your approved promises stay safe.',
    'تحقق من اتصالك ثم أعد المحاولة. الوعود التي وافقت عليها في أمان.',
  );

  /// Count caption for a triage bucket.
  String promiseCount(int count) =>
      isArabic ? '$count وعد' : '$count ${count == 1 ? 'promise' : 'promises'}';

  // ------------------------------------------------------------ HUD 3-line

  /// HUD brief sheet title.
  String get hudTitle => _t('Pre-meeting brief', 'موجز ما قبل الاجتماع');

  /// HUD eyebrow caption.
  String get hudEyebrow => _t('3-line brief', 'موجز في 3 أسطر');

  /// Line 1 label.
  String get hudLinePersonRole => _t('Person & role', 'الشخص والدور');

  /// Line 2 label.
  String get hudLineLastConversation => _t('Last conversation', 'آخر حديث');

  /// Line 3 label.
  String get hudLineOpenPromises => _t('Open promises', 'الوعود المفتوحة');

  /// Fallback for line 2 when no conversation was logged.
  String get hudNoConversation =>
      _t('No recent conversation yet', 'لا حديث حديث بعد');

  /// Fallback for line 3 when no promises are open.
  String get hudNoPromises => _t('No open promises', 'لا وعود مفتوحة');

  /// Owed-by-me prefix for line 3.
  String hudYouOwe(String items) => _t('You owe: $items', 'عليك: $items');

  /// Waiting-for prefix for line 3.
  String hudWaitingFor(String items) =>
      _t('Waiting for: $items', 'بانتظار: $items');

  /// Last-contact caption for line 2.
  String hudLastContact(String date) =>
      _t('Last contacted $date', 'آخر تواصل $date');

  /// HUD loading copy.
  String get hudLoading =>
      _t('Loading pre-meeting brief…', 'جارٍ تحميل موجز ما قبل الاجتماع…');

  /// HUD error title.
  String get hudErrorTitle =>
      _t('Couldn’t load the brief', 'تعذّر تحميل الموجز');

  /// HUD error message.
  String get hudErrorMessage => _t(
    'Check your connection and try again before your meeting starts.',
    'تحقق من اتصالك ثم أعد المحاولة قبل بدء الاجتماع.',
  );

  /// HUD offline state copy.
  String get hudOffline => _t(
    'You’re offline — the brief will load when you reconnect.',
    'أنت غير متصل — سيُحمّل الموجز عند عودة الاتصال.',
  );

  /// HUD empty title.
  String get hudEmptyTitle => _t('Nothing to brief yet', 'لا شيء للموجز بعد');

  /// HUD empty message.
  String get hudEmptyMessage => _t(
    'Log a conversation or promise with this person and it will show up here '
        'in three lines.',
    'سجّل حديثاً أو وعداً مع هذا الشخص وسيظهر هنا في ثلاثة أسطر.',
  );

  /// Household role label.
  String get roleHousehold => _t('Household', 'المنزل');

  /// Close family role label.
  String get roleCloseKin => _t('Close family', 'العائلة القريبة');

  /// Extended family role label.
  String get roleExtendedKin => _t('Extended family', 'العائلة الممتدة');

  /// Mentor role label.
  String get roleMentor => _t('Mentor', 'مرشد');

  /// Professional contact role label.
  String get roleProfessional => _t('Professional contact', 'تواصل مهني');

  /// Localizes a backend role key, falling back to the server label.
  String roleLabel(String? role, String fallback) => switch (role) {
    'household' => roleHousehold,
    'close_kin' => roleCloseKin,
    'extended_kin' => roleExtendedKin,
    'mentors' => roleMentor,
    _ when fallback.trim().isNotEmpty => fallback,
    _ => roleProfessional,
  };
}
