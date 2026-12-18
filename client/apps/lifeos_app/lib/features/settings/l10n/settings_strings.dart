/// Feature-local bilingual copy for Settings, Devices and the Chapter 7
/// Arabic rewrite (T-W7-01 + T-P6-10).
///
/// Kept under `features/settings/` so the shared `lib/l10n/*.arb` files stay
/// untouched while every new surface ships complete English + Arabic copy
/// (Doc 01 §8-11, ux-writing-arabic: active voice, no raw codes, `تعذّر…`
/// error openers, shared `إلغاء` cancel, global glossary terms).
library;

import 'package:material_ui/material_ui.dart';

/// Exact Settings copy in both supported languages.
class SettingsStrings {
  const SettingsStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory SettingsStrings.of(BuildContext context) =>
      SettingsStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Wraps a file path/user value in a Unicode LTR isolate so bidi layouts
  /// (Arabic RTL) keep the Latin path readable (ux-writing-arabic).
  static String isolateLtr(String value) => '\u2066$value\u2069';

  // ---------------------------------------------------------------------------
  // Shell + sections
  // ---------------------------------------------------------------------------

  /// Screen title.
  String get title => _t('Settings', 'الإعدادات');

  /// Rail/section: Account.
  String get sectionAccount => _t('Account', 'الحساب');

  /// Rail/section: Focus & Grace.
  String get sectionFocusGrace => _t('Focus & Grace', 'التركيز والتسامح');

  /// Rail/section: Appearance & Language.
  String get sectionAppearance => _t('Appearance & Language', 'المظهر واللغة');

  /// Rail/section: Connectors.
  String get sectionConnectors => _t('Connectors', 'التوصيلات');

  /// Rail/section: Privacy & Security.
  String get sectionPrivacy => _t('Privacy & Security', 'الخصوصية والأمان');

  /// Rail/section: Data & Memory.
  String get sectionDataMemory => _t('Data & Memory', 'البيانات والذاكرة');

  /// Rail/section: About.
  String get sectionAbout => _t('About', 'حول');

  /// Destructive section label.
  String get dangerZone => _t('Danger zone', 'منطقة الخطر');

  // ---------------------------------------------------------------------------
  // Account
  // ---------------------------------------------------------------------------

  /// Account email label when unknown.
  String get accountEmailUnknown => _t('Not available', 'غير متاح');

  /// Account identity caption.
  String signedInAs(String email) => _t(
    'Signed in as ${isolateLtr(email)}',
    'مسجّل الدخول باسم ${isolateLtr(email)}',
  );

  /// Sign out row/button label.
  String get signOut => _t('Sign out', 'تسجيل الخروج');

  /// Sign out confirmation title.
  String get signOutConfirmTitle =>
      _t('Sign out of LifeOS?', 'هل تريد تسجيل الخروج من LifeOS؟');

  /// Sign out confirmation body.
  String get signOutConfirmBody => _t(
    "You'll need to sign in again on this device. Your synced data stays "
        'safe in your account.',
    'ستحتاج إلى تسجيل الدخول مرة أخرى على هذا الجهاز. تبقى بياناتك المتزامنة '
        'محفوظة في حسابك.',
  );

  /// Sign out confirmation action.
  String get signOutConfirmAction => _t('Sign out', 'سجّل الخروج');

  /// Shared cancel label (never "Not now" as a cancel).
  String get cancel => _t('Cancel', 'إلغاء');

  /// Sign out failure copy.
  String get signOutFailed =>
      _t("Couldn't sign out. Try again.", 'تعذّر تسجيل الخروج. حاول مرة أخرى.');

  /// Account summary subtitle.
  String get accountSummary => _t(
    'Your identity, active devices and signed-in session.',
    'هويتك وأجهزتك النشطة وجلستك الحالية.',
  );

  // ---------------------------------------------------------------------------
  // Focus & Grace
  // ---------------------------------------------------------------------------

  /// Grace mode title.
  String get graceTitle => _t('Grace Mode', 'وضع التسامح');

  /// Grace mode subtitle.
  String get graceSubtitle => _t(
    'Soften focus limits and blocking for one day without losing your '
        'momentum.',
    'خفّف قيود التركيز والحجب ليوم واحد دون أن تفقد زخمك.',
  );

  /// Grace enabled caption.
  String get graceOnCaption => _t('On for today', 'مفعّل لهذا اليوم');

  /// Grace disabled caption.
  String get graceOffCaption => _t('Off', 'متوقف');

  /// Grace turned on confirmation.
  String get graceEnabledSnack =>
      _t('Grace Mode is on for today.', 'وضع التسامح مفعّل لهذا اليوم.');

  /// Grace turned off confirmation.
  String get graceDisabledSnack =>
      _t('Grace Mode is off.', 'أوقفنا وضع التسامح.');

  /// Grace update failed.
  String get graceFailed => _t(
    "Couldn't update Grace Mode. Try again.",
    'تعذّر تحديث وضع التسامح. حاول مرة أخرى.',
  );

  /// Undo action label (snackbar).
  String get undo => _t('Undo', 'تراجع');

  /// Prayer auto-pause title.
  String get prayerAutoPauseTitle =>
      _t('Prayer Auto-Pause', 'الإيقاف التلقائي عند الصلاة');

  /// Prayer auto-pause subtitle.
  String get prayerAutoPauseSubtitle => _t(
    'Pause Laser Mode automatically when prayer time begins.',
    'أوقف وضع الليزر تلقائيًا عند دخول وقت الصلاة.',
  );

  /// Prayer auto-pause enabled caption.
  String get prayerOn => _t('On', 'مفعّل');

  /// Prayer auto-pause disabled caption.
  String get prayerOff => _t('Off', 'متوقف');

  /// Prayer auto-pause update failed.
  String get prayerFailed => _t(
    "Couldn't update Prayer Auto-Pause. Try again.",
    'تعذّر تحديث الإيقاف التلقائي عند الصلاة. حاول مرة أخرى.',
  );

  /// Prayer location title.
  String get prayerLocationTitle =>
      _t('Prayer times location', 'موقع مواقيت الصلاة');

  /// Prayer location consent explanation.
  String get prayerLocationConsent => _t(
    'LifeOS stores this location with your account only to compute prayer '
        'times and pause Laser Mode on time. You can change it anytime.',
    'يحفظ LifeOS هذا الموقع مع حسابك فقط لحساب مواقيت الصلاة وإيقاف وضع '
        'الليزر في وقتها. يمكنك تغييره في أي وقت.',
  );

  /// Prayer location not chosen yet.
  String get prayerLocationUnset =>
      _t('No location chosen yet', 'لم نحدّد الموقع بعد');

  /// Prayer location choose action.
  String get chooseCity => _t('Choose city', 'اختر مدينة');

  /// Prayer location change action.
  String get changeCity => _t('Change city', 'غيّر المدينة');

  /// Prayer location dialog title.
  String get cityDialogTitle => _t('Prayer location', 'موقع مواقيت الصلاة');

  /// Prayer location save failure.
  String get locationFailed => _t(
    "Couldn't save your prayer location. Try again.",
    'تعذّر حفظ موقع مواقيت الصلاة. حاول مرة أخرى.',
  );

  /// Location saved confirmation.
  String get locationSaved =>
      _t('Prayer location saved.', 'حفظنا موقع مواقيت الصلاة.');

  // ---------------------------------------------------------------------------
  // Appearance & Language (reuses the shared AppLocalizations labels)
  // ---------------------------------------------------------------------------

  /// Appearance section subtitle.
  String get appearanceSubtitle => _t(
    'Theme and language apply across the app and the Menu Bar popover.',
    'يُطبَّق المظهر واللغة على التطبيق وعلى نافذة شريط القوائم.',
  );

  // ---------------------------------------------------------------------------
  // Connectors
  // ---------------------------------------------------------------------------

  /// Google Calendar connector name.
  String get connectorGoogleCalendar => _t('Google Calendar', 'تقويم Google');

  /// ClickUp connector name.
  String get connectorClickUp => 'ClickUp';

  /// Connector connected status.
  String get connectorConnected => _t('Connected', 'متصل');

  /// Connector disconnected status.
  String get connectorNotConnected => _t('Not connected', 'غير متصل');

  /// Connector connect action.
  String get connect => _t('Connect', 'اربط');

  /// Connector reconnect action.
  String get reconnect => _t('Reconnect', 'أعد الربط');

  /// Connector disconnect action.
  String get disconnect => _t('Disconnect', 'افصل');

  /// Connectors load failure.
  String get connectorsFailed => _t(
    "Couldn't load connector status. Try again.",
    'تعذّر تحميل حالة التوصيلات. حاول مرة أخرى.',
  );

  /// Connector action failure.
  String get connectorActionFailed => _t(
    "Couldn't start connecting. Try again.",
    'تعذّر بدء الربط. حاول مرة أخرى.',
  );

  /// Connect dialog title.
  String connectDialogTitle(String name) => _t('Connect $name', 'اربط $name');

  /// Connect dialog instructions.
  String get connectDialogBody => _t(
    'Open this secure link in your browser to finish connecting your account.',
    'افتح هذا الرابط الآمن في متصفحك لإكمال ربط حسابك.',
  );

  /// Copy link action.
  String get copyLink => _t('Copy link', 'انسخ الرابط');

  /// Link copied confirmation.
  String get linkCopied => _t('Link copied.', 'نسخنا الرابط.');

  /// Connector unavailable on this server.
  String get connectorUnavailable => _t(
    "This connector isn't available on your server yet.",
    'هذه التوصيلة غير متاحة على خادمك بعد.',
  );

  /// Disconnect confirmation title.
  String disconnectDialogTitle(String name) =>
      _t('Disconnect $name?', 'هل تريد فصل $name؟');

  /// Disconnect confirmation body.
  String disconnectDialogBody(String name) => _t(
    'LifeOS will stop syncing with $name until you reconnect it.',
    'سيتوقف LifeOS عن المزامنة مع $name حتى تعيد ربطه.',
  );

  /// Disconnected confirmation.
  String disconnectedSnack(String name) =>
      _t('$name disconnected.', 'فصلنا $name.');

  // ---------------------------------------------------------------------------
  // Privacy & Security
  // ---------------------------------------------------------------------------

  /// Generic biometric lock title (platform fallback).
  String get biometricTitle => _t('Biometric App Lock', 'قفل التطبيق بالبصمة');

  /// Face/Touch ID title (iOS).
  String get biometricIosTitle =>
      _t('Face ID / Touch ID App Lock', 'قفل التطبيق ببصمة الوجه أو الإصبع');

  /// Fingerprint title (Android).
  String get biometricAndroidTitle =>
      _t('Fingerprint App Lock', 'قفل التطبيق ببصمة الإصبع');

  /// Touch ID title (macOS/desktop).
  String get biometricMacTitle =>
      _t('Touch ID App Lock', 'قفل التطبيق ببصمة الإصبع');

  /// Generic biometric subtitle.
  String get biometricSubtitle => _t(
    'Ask for your biometrics before opening LifeOS on this device.',
    'اطلب التحقق ببصمتك لفتح LifeOS على هذا الجهاز.',
  );

  /// Face/Touch ID subtitle.
  String get biometricIosSubtitle => _t(
    'Ask for Face ID or Touch ID before opening LifeOS on this device.',
    'اطلب التحقق ببصمة الوجه أو الإصبع لفتح LifeOS على هذا الجهاز.',
  );

  /// Fingerprint subtitle.
  String get biometricAndroidSubtitle => _t(
    'Ask for your fingerprint before opening LifeOS on this device.',
    'اطلب التحقق ببصمة إصبعك لفتح LifeOS على هذا الجهاز.',
  );

  /// Touch ID subtitle.
  String get biometricMacSubtitle => _t(
    'Ask for Touch ID before opening LifeOS on this device.',
    'اطلب التحقق ببصمة إصبعك لفتح LifeOS على هذا الجهاز.',
  );

  /// Short biometric prompt reason.
  String get biometricPromptReason => _t(
    'Verify to lock LifeOS on this device.',
    'تحقّق لتفعيل قفل LifeOS على هذا الجهاز.',
  );

  /// Biometric lock enabled caption.
  String get biometricOn => _t('On', 'مفعّل');

  /// Biometric lock disabled caption.
  String get biometricOff => _t('Off', 'متوقف');

  /// Biometric update failure.
  String get biometricFailed => _t(
    "Couldn't update App Lock. Try again.",
    'تعذّر تحديث قفل التطبيق. حاول مرة أخرى.',
  );

  /// Devices section title.
  String get devicesTitle => _t('Devices', 'الأجهزة');

  /// Devices section subtitle.
  String get devicesSubtitle => _t(
    'Sign in on your phone or Mac. Sign out any device you no longer use.',
    'سجّل الدخول من هاتفك أو جهاز Mac، واخرج من أي جهاز لم تعد تستخدمه.',
  );

  /// Current device marker.
  String get deviceThisDevice => _t('This device', 'هذا الجهاز');

  /// Last seen line.
  String deviceLastSeen(String when) => _t('Last seen $when', 'آخر ظهور $when');

  /// Rename device action.
  String get renameDevice => _t('Rename', 'أعد التسمية');

  /// Rename dialog title.
  String get renameDialogTitle => _t('Rename device', 'إعادة تسمية الجهاز');

  /// Device name field label.
  String get deviceNameLabel => _t('Device name', 'اسم الجهاز');

  /// Save action.
  String get save => _t('Save', 'احفظ');

  /// Rename empty validation.
  String get renameEmpty => _t('Enter a device name.', 'أدخل اسمًا للجهاز.');

  /// Rename failure.
  String get renameFailed => _t(
    "Couldn't save the device name. Try again.",
    'تعذّر حفظ اسم الجهاز. حاول مرة أخرى.',
  );

  /// Rename confirmation.
  String deviceRenamed(String name) =>
      _t('Device renamed to $name.', 'أصبح اسم الجهاز $name.');

  /// Devices empty state.
  String get devicesEmpty => _t(
    'No devices paired yet. Pair a Mac to see it here.',
    'لا توجد أجهزة مقترنة بعد. اربط جهاز Mac ليظهر هنا.',
  );

  /// Devices load error title.
  String get devicesErrorTitle =>
      _t("We couldn't load your devices.", 'تعذّر تحميل أجهزة حسابك.');

  /// Devices load error guidance.
  String get devicesErrorBody => _t(
    'Check your connection and try again.',
    'تحقّق من اتصالك وحاول مرة أخرى.',
  );

  /// Device active status.
  String get deviceActive => _t('Active', 'نشط');

  /// Device revoked status.
  String get deviceRevoked => _t('Signed out', 'غير نشط (خرج من الحساب)');

  /// Revoke title.
  String get deviceRevokeTitle =>
      _t('Sign out this device?', 'هل تريد تسجيل الخروج من هذا الجهاز؟');

  /// Revoke action.
  String get deviceRevokeAction => _t('Sign out', 'سجّل الخروج');

  /// Revoke body.
  String deviceRevokeBody(String name) => _t(
    "We'll sign «$name» out of your LifeOS account right away.",
    'سنسجّل خروج «$name» من حسابك في LifeOS فورًا.',
  );

  /// Revoke success snack.
  String deviceRevokedSnack(String name) =>
      _t('$name signed out.', 'خرج $name من حسابك.');

  /// Revoke failure.
  String deviceRevokeFailed(String name) => _t(
    "Couldn't sign «$name» out. Try again.",
    'تعذّر تسجيل خروج «$name». حاول مرة أخرى.',
  );

  /// Platform label for a device.
  String devicePlatform(String platform) => switch (platform.toLowerCase()) {
    'macos' || 'mac' => _t('Mac', 'جهاز Mac'),
    'ios' || 'iphone' || 'ipad' => _t('iPhone / iPad', 'iPhone / iPad'),
    'android' => _t('Android device', 'جهاز Android'),
    'windows' => _t('Windows device', 'جهاز Windows'),
    _ => _t('Device', 'جهاز'),
  };

  // ---------------------------------------------------------------------------
  // Data & Memory
  // ---------------------------------------------------------------------------

  /// Export title.
  String get exportTitle => _t('Export your data', 'صدّر بياناتك');

  /// Export subtitle.
  String get exportSubtitle => _t(
    'Save a JSON copy of everything in your account.',
    'احفظ نسخة JSON من كل بيانات حسابك.',
  );

  /// Export summary line.
  String exportSummary(String size, int records) => _t(
    'About $size · $records records',
    'نحو $size · $records سجل',
  );

  /// Export in progress.
  String get exporting => _t('Preparing your export…', 'نجهّز نسختك…');

  /// Export result title.
  String get exportReadyTitle => _t('Your copy is ready', 'نسختك جاهزة');

  /// Export saved message with isolated path.
  String exportSaved(String path) => _t(
    'We saved a copy of your data to ${isolateLtr(path)}',
    'حفظنا نسخة بياناتك في ${isolateLtr(path)}',
  );

  /// Share action.
  String get share => _t('Share', 'مشاركة');

  /// Close action.
  String get close => _t('Close', 'إغلاق');

  /// Share failure.
  String get shareFailed => _t(
    "Couldn't open the share sheet. Try again.",
    'تعذّر فتح قائمة المشاركة. حاول مرة أخرى.',
  );

  /// Export failure.
  String get exportFailed => _t(
    "We couldn't export your data. Try again.",
    'تعذّر تصدير بياناتك. حاول مرة أخرى.',
  );

  /// Export result dialog body with records count.
  String exportReadyBody(int records) => _t(
    'Your export includes $records records in one JSON file.',
    'تشمل نسختك $records سجلًا في ملف JSON واحد.',
  );

  /// Memory row title.
  String get memoryTitle => _t('Memory', 'الذاكرة');

  /// Memory row subtitle.
  String get memorySubtitle => _t(
    'Review what Laya remembers and pin, edit or delete it.',
    'راجع ما تتذكّره لايا وثبّته أو عدّله أو احذفه.',
  );

  /// Memory count caption.
  String memoryCount(int count) => _t('$count memories', '$count ذكرى');

  // ---------------------------------------------------------------------------
  // About
  // ---------------------------------------------------------------------------

  /// App version line.
  String version(String value) => _t('Version $value', 'الإصدار $value');

  /// About blurb.
  String get aboutBlurb => _t(
    'LifeOS keeps your day anchored to one meaningful Highlight.',
    'يبقي LifeOS يومك مرتكزًا على إنجاز واحد ذي معنى.',
  );

  // ---------------------------------------------------------------------------
  // Danger zone / delete
  // ---------------------------------------------------------------------------

  /// Delete account title.
  String get deleteTitle => _t('Delete account forever', 'حذف الحساب نهائياً؟');

  /// Delete account subtitle.
  String get deleteSubtitle => _t(
    'Permanently deletes your account and every record linked to it.',
    'يحذف حسابك وكل السجلات المرتبطة به نهائياً.',
  );

  /// Delete confirmation body.
  String get deleteBody => _t(
    "This permanently deletes your account and all of your data. It can't be "
        'undone.',
    'سيحذف هذا حسابك وكل بياناتك نهائياً، ولا يمكن التراجع.',
  );

  /// Delete confirmation action.
  String get deleteConfirm =>
      _t('Delete account forever', 'احذف الحساب نهائياً');

  /// Delete in progress.
  String get deleting => _t('Deleting…', 'جارٍ الحذف…');

  /// Delete failure.
  String get deleteFailed => _t(
    "We couldn't delete your account. Try again.",
    'تعذّر حذف حسابك. حاول مرة أخرى.',
  );

  // ---------------------------------------------------------------------------
  // Errors / states
  // ---------------------------------------------------------------------------

  /// Error title (rewrite table).
  String get errorTitle =>
      _t("We couldn't finish that action.", 'تعذّر إكمال الإجراء.');

  /// Retry action.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Offline banner copy.
  String get offlineBanner => _t(
    "You're offline — showing your saved settings. Changes sync when you "
        'reconnect.',
    'أنت غير متصل — نعرض إعداداتك المحفوظة، وستتزامن التغييرات عند عودة '
        'الاتصال.',
  );

  /// Generic load failure.
  String get loadFailed => _t(
    "We couldn't load your settings. Try again.",
    'تعذّر تحميل إعداداتك. حاول مرة أخرى.',
  );

  /// Maps known RFC 7807 server codes to calm localized copy; returns `null`
  /// for codes without dedicated copy so the caller can fall back to the
  /// server's `detail` or the generic message.
  String? serverCode(String? code) => switch (code) {
    'device_not_found' => _t(
      'That device no longer exists.',
      'هذا الجهاز لم يعد موجودًا.',
    ),
    'device_revoke_forbidden' => _t(
      "You can't sign out the device you're using right now.",
      'لا يمكنك تسجيل الخروج من الجهاز الذي تستخدمه الآن.',
    ),
    'device_name_invalid' => _t(
      'Enter a valid device name.',
      'أدخل اسمًا صالحًا للجهاز.',
    ),
    'grace_unavailable' => _t(
      "Grace Mode isn't available on your server yet.",
      'وضع التسامح غير متاح على خادمك بعد.',
    ),
    'connector_not_configured' => _t(
      "This connector isn't configured on your server yet.",
      'هذه التوصيلة غير مهيأة على خادمك بعد.',
    ),
    'export_in_progress' => _t(
      'An export is already being prepared. Try again in a moment.',
      'نجهّز نسخة تصدير بالفعل. حاول بعد لحظات.',
    ),
    _ => null,
  };
}
