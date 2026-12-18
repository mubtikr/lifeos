// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'LifeOS';

  @override
  String get todayGreeting => 'صباح الخير';

  @override
  String get todayHighlight => 'إنجاز اليوم';

  @override
  String get highlightTitle => 'أكمل مسار تسجيل الدخول';

  @override
  String get enterLaserMode => 'ابدأ وضع التركيز';

  @override
  String get nextUp => 'التالي';

  @override
  String get nothingScheduled => 'لا شيء مجدول بعد — يومك خالٍ.';

  @override
  String get planDay => 'خطّط ليومك';

  @override
  String get errorTitle => 'حدث خطأ ما.';

  @override
  String get errorMessage => 'تعذّر تحميل هذه الشاشة. حاول مرة أخرى.';

  @override
  String get retry => 'أعد المحاولة';

  @override
  String get offlineBanner => 'غير متصل — تُعرض البيانات المحفوظة';

  @override
  String get showPassword => 'أظهر كلمة المرور';

  @override
  String get hidePassword => 'أخفِ كلمة المرور';

  @override
  String get introTitle => 'أهلاً بك في LifeOS';

  @override
  String get introValueProp => 'اجعل كل يوم واضحاً وهادئاً ويخصّك وحدك.';

  @override
  String get introGetStarted => 'ابدأ الآن';

  @override
  String get appearanceTitle => 'المظهر';

  @override
  String get appearanceSystem => 'النظام';

  @override
  String get appearanceLight => 'فاتح';

  @override
  String get appearanceDark => 'داكن';

  @override
  String get languageTitle => 'اللغة';

  @override
  String get languageSystem => 'النظام';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get authTitle => 'أهلاً بعودتك';

  @override
  String get authSignUpTitle => 'أنشئ حسابك';

  @override
  String get authSignInSubtitle => 'سجّل الدخول إلى يومك الهادئ.';

  @override
  String get authSignUpSubtitle => 'أنشئ حسابك على LifeOS.';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authLogIn => 'سجّل الدخول';

  @override
  String get authSignUp => 'أنشئ حساباً';

  @override
  String get authHaveAccount => 'لديّ حساب بالفعل';

  @override
  String get authNeedAccount => 'ليس لديك حساب؟ أنشئ حساباً';

  @override
  String get authForgotPassword => 'هل نسيت كلمة المرور؟';

  @override
  String get authPairDevice => 'ربط جهاز Mac';

  @override
  String get authEmailInvalid => 'أدخل بريداً إلكترونياً صالحاً.';

  @override
  String get authPasswordShort => 'استخدم من 8 إلى 128 حرفاً.';

  @override
  String get authWrongCredentials =>
      'بيانات الدخول غير صحيحة. تحقق من البريد وكلمة المرور ثم أعد المحاولة.';

  @override
  String get authEmailTaken =>
      'هذا البريد مسجّل بالفعل. سجّل الدخول بدلاً من ذلك.';

  @override
  String get authInvalidCode =>
      'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزاً جديداً.';

  @override
  String get authRateLimited =>
      'محاولات كثيرة خلال وقت قصير. انتظر قليلاً ثم أعد المحاولة.';

  @override
  String get authNetwork =>
      'يبدو أنك غير متصل. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.';

  @override
  String get authErrorTitle => 'تعذّر تسجيل الدخول.';

  @override
  String get authSignUpErrorTitle => 'تعذّر إنشاء الحساب.';

  @override
  String get authSignUpInvalid =>
      'تحقق من البريد وكلمة المرور ثم أعد المحاولة.';

  @override
  String get resetTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetSubtitle => 'سنرسل إليك رمزاً من 6 أرقام عبر البريد.';

  @override
  String get resetCodeSent =>
      'أدخل الرمز المكوّن من 6 أرقام الذي أرسلناه، ثم اختر كلمة مرور جديدة.';

  @override
  String get resetCode => 'رمز من 6 أرقام';

  @override
  String get resetNewPassword => 'كلمة المرور الجديدة';

  @override
  String get resetCodeInvalid => 'أدخل 6 أرقام بالضبط.';

  @override
  String get resetSendCode => 'أرسل الرمز';

  @override
  String get resetSubmit => 'احفظ كلمة المرور الجديدة';

  @override
  String get pairingTitle => 'ربط جهاز Mac';

  @override
  String get pairingErrorTitle => 'تعذّر بدء الربط.';

  @override
  String pairingExpiresIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'تنتهي الصلاحية خلال $seconds ثانية',
      many: 'تنتهي الصلاحية خلال $seconds ثانية',
      few: 'تنتهي الصلاحية خلال $seconds ثوانٍ',
      two: 'تنتهي الصلاحية خلال ثانيتين',
      one: 'تنتهي الصلاحية خلال ثانية واحدة',
      zero: 'تنتهي الصلاحية خلال 0 ثانية',
    );
    return '$_temp0';
  }

  @override
  String get permissionEnable => 'فعّل';

  @override
  String get permissionNotNow => 'ليس الآن';

  @override
  String get permissionOpenSettings => 'افتح الإعدادات';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsGraceTitle => 'وضع الراحة والتعافي';

  @override
  String get settingsGraceSubtitle => 'خفّف القيود ليوم واحد دون أن تفقد زخمك.';

  @override
  String get settingsBiometricTitle => 'قفل التطبيق بـ Face ID / Touch ID';

  @override
  String get settingsBiometricSubtitle =>
      'اطلب البصمة لفتح LifeOS على هذا الجهاز.';

  @override
  String get settingsExportTitle => 'تصدير كل البيانات';

  @override
  String get settingsExportSubtitle => 'نزّل نسخة JSON لكل ما في حسابك.';

  @override
  String settingsExportDone(String path) {
    return 'تم حفظ التصدير في $path';
  }

  @override
  String get settingsExportError => 'تعذّر تصدير بياناتك. أعد المحاولة.';

  @override
  String get settingsDeleteTitle => 'حذف الحساب';

  @override
  String get settingsDeleteSubtitle => 'يحذف حسابك وكل بياناته نهائياً.';

  @override
  String get settingsDeleteBody =>
      'سيُحذف حسابك وكل بياناتك نهائياً، ولا يمكن التراجع عن هذا الإجراء.';

  @override
  String get settingsDeleteConfirm => 'احذف نهائياً';

  @override
  String get settingsDeleteError => 'تعذّر حذف حسابك. أعد المحاولة.';

  @override
  String get settingsErrorTitle => 'حدث خطأ ما.';

  @override
  String get settingsPairSubtitle =>
      'امسح رمز QR الظاهر على جهاز Mac لتسجيل الدخول عليه.';

  @override
  String get macSignInTitle => 'سجّل الدخول من هاتفك';

  @override
  String get macSignInSubtitle =>
      'افتح LifeOS على هاتفك، اضغط على «ربط جهاز Mac»، ثم امسح هذا الرمز.';

  @override
  String get macSignInNewCode => 'رمز جديد';

  @override
  String get macSignInOffline =>
      'لا يوجد اتصال. يتجدد الرمز تلقائيًا عند عودة الاتصال.';

  @override
  String get macSignInErrorTitle => 'تعذّر بدء الربط.';

  @override
  String get macSignInErrorMessage => 'تحقق من اتصالك ثم حاول مرة أخرى.';

  @override
  String macSignInConnected(String deviceName) {
    return 'تم الاتصال بـ $deviceName';
  }

  @override
  String get scannerHint => 'وجّه هاتفك نحو رمز QR الظاهر على جهاز Mac.';

  @override
  String get scannerStarting => 'جارٍ تشغيل الكاميرا…';

  @override
  String get scannerPermissionTitle => 'نحتاج إلى إذن الكاميرا';

  @override
  String get scannerPermissionMessage =>
      'يحتاج LifeOS إلى الكاميرا لمسح رمز الربط.';

  @override
  String get scannerInvalidTitle =>
      'انتهت صلاحية هذا الرمز أو تم استخدامه من قبل.';

  @override
  String get scannerInvalidMessage => 'اطلب من جهاز Mac عرض رمز جديد.';

  @override
  String get scannerWrongServerTitle => 'هذا الرمز يخص خادم LifeOS آخر.';

  @override
  String get scannerWrongServerMessage =>
      'تأكد من أن الجهازين يستخدمان الخادم نفسه ثم حاول مرة أخرى.';

  @override
  String get scannerOffline => 'أنت غير متصل. المسح يحتاج إلى اتصال بالإنترنت.';

  @override
  String get confirmPairingTitle => 'تسجيل الدخول على هذا الجهاز؟';

  @override
  String confirmPairingBody(String deviceName) {
    return 'سيتم تسجيل الدخول لجهاز «$deviceName» إلى حسابك في LifeOS.';
  }

  @override
  String confirmPairingAccount(String email) {
    return 'الحساب: $email';
  }

  @override
  String get confirmPairingWarning =>
      'أكّد فقط إذا كان هذا هو جهاز Mac الموجود أمامك.';

  @override
  String get confirmPairingConfirm => 'تسجيل الدخول';

  @override
  String get confirmPairingCancel => 'إلغاء';

  @override
  String get pairingConnectedTitle => 'تم ربط جهاز Mac';

  @override
  String pairingConnectedBody(String deviceName) {
    return 'تم تسجيل الدخول لجهاز $deviceName إلى حسابك في LifeOS.';
  }

  @override
  String get pairingFailedMessage => 'فشل الربط. ربما انتهت صلاحية الرمز.';

  @override
  String get devicesTitle => 'الأجهزة';

  @override
  String get devicesEmptyMessage =>
      'لا توجد أجهزة بعد. اربط جهاز Mac ليظهر هنا.';

  @override
  String get devicesErrorTitle => 'تعذّر تحميل أجهزتك.';

  @override
  String get devicesRevoked => 'تم تسجيل الخروج';

  @override
  String get devicesActive => 'نشط';

  @override
  String get devicesRevokeAction => 'تسجيل الخروج';

  @override
  String get devicesRevokeTitle => 'تسجيل الخروج من هذا الجهاز؟';

  @override
  String devicesRevokeBody(String deviceName) {
    return 'سيتم تسجيل خروج «$deviceName» من حسابك في LifeOS فورًا.';
  }

  @override
  String devicesRevokedSnack(String deviceName) {
    return 'تم تسجيل خروج $deviceName.';
  }

  @override
  String get devicesRevokeFailed =>
      'تعذّر تسجيل خروج ذلك الجهاز. حاول مرة أخرى.';

  @override
  String get devicePlatformMac => 'جهاز Mac';

  @override
  String get devicePlatformIos => 'هاتف iPhone / iPad';

  @override
  String get devicePlatformAndroid => 'هاتف Android';

  @override
  String get onboardingEmptyTitle => 'لنبدأ الحفر.';

  @override
  String get onboardingEmptyMessage =>
      'ثلاث مراحل هادئة: ما تخشى أن تفقده، واقعك، ثم موسمك. يمكنك التوقف في أي لحظة — إجاباتك تبقى على هذا الجهاز.';

  @override
  String get onboardingBegin => 'ابدأ المرحلة الأولى';

  @override
  String onboardingProgress(int stage) {
    return 'المرحلة $stage من 3';
  }

  @override
  String get onboardingStage1Title => 'الرهان والهوية';

  @override
  String get onboardingStage1Subtitle =>
      'ابدأ بالثلاثاء الذي ترفض أن تعيشه، ثم الثلاثاء العادي الذي تريده.';

  @override
  String get onboardingAntiVisionLabel => 'الرؤية المضادة: الثلاثاء غير المعاش';

  @override
  String get onboardingAntiVisionHint =>
      'بعد خمس سنوات، إن لم يتغير شيء — كيف سيبدو ذلك الثلاثاء؟';

  @override
  String get onboardingVisionTitle => 'رؤيتك لثلاث سنوات، ركيزة ركيزة';

  @override
  String get onboardingVisionHint => 'صِف ثلاثاءً عادياً في كل ركيزة.';

  @override
  String get onboardingStatementsTitle => 'عبارات الهوية';

  @override
  String get onboardingStatementHint =>
      'أنا مهندس يُسلّم كوداً مُتحققاً قبل أن يستهلك التغذية';

  @override
  String get onboardingAddStatement => 'أضف عبارة أخرى';

  @override
  String get onboardingRemove => 'إزالة';

  @override
  String get onboardingContinue => 'متابعة';

  @override
  String get onboardingStage2Title => 'تدقيق الواقع';

  @override
  String get onboardingStage2Subtitle =>
      'أسبوعك بصدق. هذا ما يجعل الخطة قابلة للفوز.';

  @override
  String get onboardingSleepHours => 'النوم (ساعات/أسبوع)';

  @override
  String get onboardingJobHours => 'العمل الثابت (ساعات/أسبوع)';

  @override
  String get onboardingCommuteHours => 'الانتقال (ساعات/أسبوع)';

  @override
  String get onboardingBaselineHours => 'أساسيات الجسد (ساعات/أسبوع)';

  @override
  String get onboardingNonNegotiableHours => 'ساعات ثابتة لا تُساوم (أسبوعياً)';

  @override
  String get onboardingHealthBaseline => 'الحالة الصحية الأساسية';

  @override
  String get onboardingHealthBaselineHint => 'أمراض، إصابات، ملاحظات الطاقة';

  @override
  String get onboardingFixedJobSchedule => 'جدول العمل الثابت';

  @override
  String get onboardingFixedJobScheduleHint => 'مثال: الأحد–الخميس 09:00–18:00';

  @override
  String get onboardingNonNegotiablesTitle => 'ما لا يُساوم عليه';

  @override
  String get onboardingNonNegotiablesHint =>
      'الفجر في جماعة، غداء الجمعة العائلي…';

  @override
  String get onboardingChronotypeTitle => 'متى يكون عمقك الذهني في أوجه؟';

  @override
  String get onboardingChronotypePostFajr => 'بعد الفجر / الصباح';

  @override
  String get onboardingChronotypeMidMorning => 'آخر الصباح / الظهيرة';

  @override
  String get onboardingChronotypeEvening => 'المساء، بعد العشاء';

  @override
  String get onboardingFloorsTitle => 'الحد الأدنى الأسبوعي لكل ركيزة';

  @override
  String get onboardingFloorsHint => 'الحد الذي تحتاجه كل ركيزة كي لا تتراجع.';

  @override
  String get onboardingPillarDeen => 'الدين';

  @override
  String get onboardingPillarBusiness => 'العمل والمهمة';

  @override
  String get onboardingPillarCareer => 'المسار والدخل';

  @override
  String get onboardingPillarHealth => 'الصحة والطاقة';

  @override
  String get onboardingPillarFinance => 'المال';

  @override
  String get onboardingPillarFamily => 'الأسرة وصلة الرحم';

  @override
  String get onboardingPillarGrowth => 'المعرفة والنمو';

  @override
  String get onboardingHoursSuffix => 'س';

  @override
  String get onboardingSaveReality => 'احفظ واقعي';

  @override
  String get onboardingStage3Title => 'الموسم النشط';

  @override
  String get onboardingStage3Subtitle =>
      'موسم واحد مهيمن، من معركة إلى ثلاث، وبحد أقصى عادتان صغيرتان.';

  @override
  String get onboardingSeasonLabel => 'سمِّ هذا الموسم';

  @override
  String get onboardingSeasonHint => 'مثال: موسم تأمين رأس المال';

  @override
  String get onboardingBossFightsTitle => 'المعاركات الكبرى (1–3)';

  @override
  String get onboardingBossFightTitle => 'النتيجة';

  @override
  String get onboardingBossFightPillar => 'الركيزة';

  @override
  String get onboardingAddBossFight => 'أضف معركة';

  @override
  String get onboardingStarterHabitsTitle => 'عادات بداية صغيرة';

  @override
  String get onboardingStarterHabitTitle => 'العادة';

  @override
  String get onboardingAddStarterHabit => 'أضف عادة بداية';

  @override
  String get onboardingCapacityCap =>
      'سقف القدرة: عادتان كحد أقصى، لتبقى أسابيعك الأولى قابلة للفوز.';

  @override
  String get onboardingFinish => 'ادخل موسمي';

  @override
  String get onboardingDeficitTitle => 'أسبوعك محمّل بأكثر من طاقته.';

  @override
  String onboardingDeficit(String requested, String available, String deficit) {
    return 'ركائزك تطلب $requested ساعة، لكن أسبوعك المدقق يحمل $available ساعة حرة — بفارق $deficit ساعة. اخفض حداً، أو أعد تدقيق واقعك.';
  }

  @override
  String get onboardingNetwork =>
      'يبدو أنك غير متصل. إجاباتك محفوظة على هذا الجهاز؛ أعد المحاولة عند الاتصال.';

  @override
  String get onboardingServerRejected =>
      'تعذّر على الخادم حفظ هذه المرحلة. تحقق من الحقول ثم أعد المحاولة.';

  @override
  String get onboardingSubmitError => 'تعذّر حفظ هذه المرحلة. أعد المحاولة.';

  @override
  String get onboardingCompleteFailed =>
      'تم حفظ موسمك، لكن تعذّر تأكيد الإكمال. أعد المحاولة للإنهاء.';

  @override
  String get onboardingCompleteRetry => 'أعد المحاولة';

  @override
  String get onboardingFieldRequired => 'هذا الحقل مطلوب.';

  @override
  String get onboardingHoursInvalid => 'أدخل الساعات كرقم، مثال 6.5.';

  @override
  String get onboardingSeasonRequired => 'سمِّ الموسم للمتابعة.';

  @override
  String get onboardingFightTitleRequired => 'أعطِ النتيجة عنواناً.';

  @override
  String get onboardingOffline =>
      'محفوظ على هذا الجهاز. سيُزامن عند عودتك للاتصال.';

  @override
  String get onboardingErrorTitle => 'قاطعنا شيء ما.';

  @override
  String get onboardingLoadError => 'تعذّر فتح مسودتك. أعد المحاولة.';

  @override
  String get onboardingStage1Incomplete =>
      'املأ الرؤية المضادة، والركائز السبع، وعبارة هوية واحدة.';

  @override
  String get onboardingHabitCapReached => 'عادتان هو الحد الأقصى.';

  @override
  String get onboardingFightCapReached => 'ثلاث معارك هو الحد الأقصى.';

  @override
  String get horizonTitle => 'الأفق الزمني';

  @override
  String get horizonEmptyTitle => 'أضئ أفقك.';

  @override
  String get horizonEmptyMessage =>
      'اختر مدينتك مرة واحدة — تُحسب أوقات الصلاة بعدها على هذا الجهاز بالكامل، حتى دون اتصال.';

  @override
  String get horizonChooseCity => 'اختر المدينة';

  @override
  String get horizonCityPickerTitle => 'مدينتك';

  @override
  String get horizonOfflineBanner => 'يُحسب على هذا الجهاز. لا حاجة للاتصال.';

  @override
  String get horizonErrorTitle => 'تعذّر حساب أوقات الصلاة.';

  @override
  String get horizonErrorPolar =>
      'لا تصل الشمس اليوم إلى زاوية الشفق المطلوبة هنا.';

  @override
  String get horizonErrorGeneric => 'تعذّر إكمال الحساب.';

  @override
  String get horizonChangeCity => 'تغيير المدينة';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerJumuah => 'الجمعة';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get prayerSleep => 'النوم';

  @override
  String get youAreHere => 'أنت هنا';

  @override
  String get ramadanSchedule => 'جدول رمضان';

  @override
  String awakeLeft(String time) {
    return '$time حتى النوم';
  }

  @override
  String get tabToday => 'اليوم';

  @override
  String get tabHorizon => 'الأفق';

  @override
  String get tabPulse => 'النبض';

  @override
  String get tabFutureSelf => 'ذاتك المستقبلية';

  @override
  String get tabReservedMessage =>
      'هذه المساحة محفوظة — تصل وحدتها في مهمة لاحقة.';

  @override
  String get heroEmptyMessage =>
      'يومك مفتوح. اختر شيئًا واحدًا يستحق ٦٠–٩٠ دقيقة.';

  @override
  String get heroPlanToday => 'خطّط ليومك';

  @override
  String get heroProgressLabel => 'نافذة الإنجاز';

  @override
  String get triageBannerTitle => 'قيد المراجعة';

  @override
  String get pillsTitle => 'عادات صغيرة ومراسٍ';

  @override
  String get todayOfflineNote =>
      'تُعرض بياناتك المحفوظة. ستتزامن عند عودة الاتصال.';

  @override
  String get todayErrorMessage => 'تعذّر تحميل يومك. حاول مرة أخرى.';

  @override
  String get quickCaptureTitle => 'التقاط سريع';

  @override
  String get quickCaptureMemory => 'أضف لحظة ذكرى';

  @override
  String get quickCaptureExpense => 'سجّل مصروفًا';

  @override
  String get quickCaptureLaser => 'ابدأ جلسة تركيز';

  @override
  String get quickCaptureVoice => 'ملاحظة صوتية';

  @override
  String get quickCaptureComingSoon => 'يصل مع وحدته';

  @override
  String get ritualMorningTitle => 'إنجاز الصباح';

  @override
  String get ritualHighlightQuestion => 'ما إنجاز اليوم؟';

  @override
  String get ritualHighlightHint => 'شيء واحد، ٦٠–٩٠ دقيقة.';

  @override
  String get ritualCategoryUrgency => 'إلحاح';

  @override
  String get ritualCategoryUrgencyDetail => 'دين عالي الأثر لا ينتظر';

  @override
  String get ritualCategorySatisfaction => 'رضا';

  @override
  String get ritualCategorySatisfactionDetail => 'عمل رسالي يتراكم أثره';

  @override
  String get ritualCategoryJoy => 'فرح';

  @override
  String get ritualCategoryJoyDetail => 'راحة وناس ولعب';

  @override
  String get ritualContinue => 'متابعة';

  @override
  String get ritualBack => 'رجوع';

  @override
  String get ritualSlotTitle => 'اختر نافذتك';

  @override
  String get ritualSlotSubtitle => '٦٠–٩٠ دقيقة بين مراسي الصلاة';

  @override
  String get ritualSlotEmpty =>
      'مواقيت الصلاة غير جاهزة بعد — يمكنك الإغلاق دون نافذة.';

  @override
  String get ritualConfirmTitle => 'أغلقه الآن';

  @override
  String get ritualLockCta => 'أغلق إنجاز اليوم';

  @override
  String get ritualLockedTitle => 'تم إغلاق إنجاز اليوم.';

  @override
  String get ritualOfflineNote =>
      'حُفظ على هذا الجهاز. سيُغلق عند عودة الاتصال.';

  @override
  String get ritualErrorNote => 'تعذّر الإغلاق الآن. حاول مرة أخرى.';

  @override
  String get eveningTitle => 'أغلق اليوم';

  @override
  String get eveningOutcomeQuestion => 'هل تحقّق إنجاز اليوم؟';

  @override
  String get eveningOutcomeYes => 'نعم';

  @override
  String get eveningOutcomePartial => 'جزئيًا';

  @override
  String get eveningOutcomeNo => 'لا';

  @override
  String get eveningBlockersTitle => 'ما الذي أعاقك؟';

  @override
  String get blockerLowEnergy => 'طاقة منخفضة';

  @override
  String get blockerUnplannedWork => 'عمل غير مخطط';

  @override
  String get blockerDistraction => 'تشتّت';

  @override
  String get eveningFeelingsTitle => 'كيف كان الشعور؟';

  @override
  String get eveningEnergy => 'الطاقة';

  @override
  String get eveningFocus => 'التركيز';

  @override
  String get eveningMemoryTitle => 'ما الشيء الواحد الذي تريد تذكّره اليوم؟';

  @override
  String get eveningMemoryHint => 'جملة واحدة تكفي.';

  @override
  String get eveningPhotoAdd => 'أضف صورة (اختياري)';

  @override
  String get eveningPhotoRemove => 'أزل الصورة';

  @override
  String get eveningPhotoFailed => 'لم تُرفع الصورة — حُفظت ذكراك بدونها.';

  @override
  String get eveningCloseCta => 'أغلق اليوم';

  @override
  String get eveningDoneTitle => 'أُغلق اليوم.';

  @override
  String get eveningDoneMessage => 'انضمت ذكراك إلى شريط هذا الأسبوع.';

  @override
  String get eveningConflictNote =>
      'حُدّث هذا اليوم على جهاز آخر. تُعرض أحدث نسخة.';

  @override
  String get eveningOfflineNote =>
      'حُفظ على هذا الجهاز. سيتزامن عند عودة الاتصال.';

  @override
  String get eveningErrorNote => 'تعذّر إغلاق اليوم. حاول مرة أخرى.';

  @override
  String get filmstripTitle => 'هذا الأسبوع في الذكريات';

  @override
  String get filmstripEmptyMessage =>
      'لا ذكريات بعد. أغلق كل يوم بجملة واحدة — تتجمّع هنا.';

  @override
  String get filmstripOffline => 'تُعرض أسبوعك المحفوظ.';

  @override
  String get filmstripErrorTitle => 'لم يُحمّل الأسبوع.';

  @override
  String get filmstripErrorMessage => 'حاول مرة أخرى بعد قليل.';

  @override
  String get minuteShort => 'دقيقة';

  @override
  String get macSignInExpired =>
      'انتهت صلاحية هذا الرمز. اضغط على «رمز جديد» لعرض رمز آخر.';

  @override
  String get pairingDone => 'تم';

  @override
  String get horizonTabEmptyTitle => 'أفقك فارغ';

  @override
  String get horizonTabEmptyMessage =>
      'اربط تقويم Google أو اسمح بالوصول إلى التقويم لعرض المواعيد المشغولة ومراسل الصلاة ومهمة اليوم على خط زمني واحد.';

  @override
  String get horizonConnectCta => 'اربط تقويمًا';

  @override
  String get horizonConnectTitle => 'اربط تقويمًا';

  @override
  String get horizonGoogleConnect => 'اربط تقويم Google';

  @override
  String get horizonGoogleConnected => 'تم ربط تقويم Google';

  @override
  String get horizonGoogleNotConnected => 'تقويم Google غير مربوط';

  @override
  String get horizonGoogleConnectFailed =>
      'تعذّر بدء الربط مع Google. حاول مرة أخرى.';

  @override
  String get horizonAppleAllow => 'السماح لتقويم Apple';

  @override
  String get horizonAppleAllowed => 'تم السماح لتقويم Apple';

  @override
  String get horizonAppleUnavailable => 'تقويم Apple متاح على iPhone وMac.';

  @override
  String get horizonAppleDenied =>
      'الوصول إلى التقويم مرفوض. اسمح به من الإعدادات لمزامنة الأحداث.';

  @override
  String get horizonTabErrorTitle => 'تعذّر فتح الأفق';

  @override
  String get horizonTabErrorMessage =>
      'تعذّر الوصول إلى تقويماتك الآن. خطتك المحفوظة بأمان.';

  @override
  String get horizonTimelineTitle => 'خط اليوم الزمني';

  @override
  String get horizonTimelineEmpty => 'لا توجد كتل على الخط الزمني بعد.';

  @override
  String get horizonPrayerAnchors => 'مراسل الصلاة';

  @override
  String get horizonHighlightTitle => 'مهمة اليوم';

  @override
  String get horizonNoHighlight => 'لم تُقفل مهمة اليوم بعد.';

  @override
  String get horizonBusyBlocks => 'المواعيد المشغولة';

  @override
  String get horizonNoBusy => 'لا مواعيد مشغولة في هذه الفترة.';

  @override
  String get horizonWorkQueue => 'العمل';

  @override
  String get horizonPrivateQueue => 'الخاص';

  @override
  String get horizonQueueEmpty => 'لا توجد مهام ClickUp في هذا الطابور.';

  @override
  String get horizonClose => 'إغلاق';

  @override
  String get horizonBusyBlock => 'مشغول';

  @override
  String get horizonOwnedEvent => 'كتلة LifeOS';

  @override
  String get horizonExternalEvent => 'خارجي';

  @override
  String get horizonConnectedPill => 'متزامن';

  @override
  String get horizonNotConnectedPill => 'غير متصل';

  @override
  String get horizonPrayerUnset =>
      'اختر مدينتك في «اليوم» لإضافة مراسل الصلاة.';

  @override
  String get pulseHubTitle => 'وحدات الحياة';

  @override
  String get pulseHubSubtitle => 'كل وحداتك في مكان واحد.';

  @override
  String get pulseFinanceTitle => 'المال';

  @override
  String get pulseFinanceSubtitle => 'المحافظ والدخل والمصروفات والمراجعة';

  @override
  String get pulseHealthTitle => 'الصحة والعادات';

  @override
  String get pulseHealthSubtitle => 'العادات والجاهزية والتحاليل';

  @override
  String get pulseDeenTitle => 'الدين وصلة الرحم';

  @override
  String get pulseDeenSubtitle => 'الصلاة والأذكار والتواصل الأسري';

  @override
  String get pulseKnowledgeTitle => 'مكتبة المعرفة';

  @override
  String get pulseKnowledgeSubtitle => 'الكتب المملوكة والاشتراكات والبحث';

  @override
  String get pulseWarRoomTitle => 'غرفة الاستراتيجية';

  @override
  String get pulseWarRoomSubtitle => 'المراجعة الأسبوعية وشجرة الأهداف والمشرف';

  @override
  String get pulseBack => 'عودة';

  @override
  String get menubarTitle => 'التركيز';

  @override
  String get menubarEmptyTitle => 'خطّط إنجاز اليوم';

  @override
  String get menubarEmptyMessage =>
      'اختر مهمة واحدة تستغرق 60–90 دقيقة ترتكز عليها يومك.';

  @override
  String get menubarEmptyCta => 'خطّط إنجاز اليوم';

  @override
  String get menubarHighlightLabel => 'إنجاز اليوم';

  @override
  String menubarLaserActive(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'وضع الليزر · $minutes دقيقة',
      many: 'وضع الليزر · $minutes دقيقة',
      few: 'وضع الليزر · $minutes دقائق',
      two: 'وضع الليزر · دقيقتان',
      one: 'وضع الليزر · دقيقة واحدة',
      zero: 'وضع الليزر · 0 دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get menubarLaserIdle => 'وضع الليزر متوقف';

  @override
  String get menubarStartLaser => 'ابدأ وضع الليزر';

  @override
  String get menubarPauseLaser => 'أوقف الليزر مؤقتًا';

  @override
  String get menubarBreakdownTitle => 'تركيز اليوم';

  @override
  String get menubarDeepWork => 'عمل عميق';

  @override
  String get menubarWorkMaintenance => 'صيانة العمل';

  @override
  String get menubarDrift => 'تشتّت';

  @override
  String menubarMinutes(int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value دقيقة',
      many: '$value دقيقة',
      few: '$value دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '0 دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get menubarQuickCaptureTitle => 'إضافة سريعة';

  @override
  String get menubarHotkeyHintSemantics =>
      'اختصار الالتقاط السريع: Command Shift Space';

  @override
  String get menubarCaptureExpense => 'مصروف';

  @override
  String get menubarCaptureTask => 'مهمة';

  @override
  String get menubarCaptureIdea => 'فكرة';

  @override
  String get menubarCaptureBookQuote => 'اقتباس كتاب';

  @override
  String get menubarComingSoon => 'يتوفّر مع إطلاق وحدته';

  @override
  String get menubarBlockerTitle => 'حاجب المشتّتات';

  @override
  String get menubarBlockerReason => 'يتوفّر مع حماية macOS';

  @override
  String menubarOfflinePending(int pending) {
    String _temp0 = intl.Intl.pluralLogic(
      pending,
      locale: localeName,
      other: 'غير متصل — نحفظ الجلسات محليًا، $pending جلسة بانتظار المزامنة',
      many: 'غير متصل — نحفظ الجلسات محليًا، $pending جلسة بانتظار المزامنة',
      few: 'غير متصل — نحفظ الجلسات محليًا، $pending جلسات بانتظار المزامنة',
      two: 'غير متصل — نحفظ الجلسات محليًا، جلستان بانتظار المزامنة',
      one: 'غير متصل — نحفظ الجلسات محليًا، جلسة واحدة بانتظار المزامنة',
      zero: 'غير متصل — نحفظ الجلسات محليًا، لا جلسات بانتظار المزامنة',
    );
    return '$_temp0';
  }

  @override
  String get menubarOfflineBody => 'تتزامن الجلسات تلقائيًا عند عودة الشبكة.';

  @override
  String get menubarErrorTitle => 'تعذّر التحميل';

  @override
  String get menubarErrorMessage => 'تعذّر تحميل تفصيل تركيزك.';

  @override
  String get menubarRetry => 'أعد المحاولة';

  @override
  String get menubarRefreshingNote => 'يتحدّث كل دقيقة';

  @override
  String get supervisorSheetTitle => 'مقترحات الجدولة';

  @override
  String supervisorProposalPosition(int index, int total) {
    return '$index من $total';
  }

  @override
  String get supervisorApproveAndAdd => 'موافقة وإضافة إلى التقويم';

  @override
  String get supervisorShiftTime => 'تغيير الوقت';

  @override
  String get supervisorApprove => 'موافقة';

  @override
  String get supervisorShiftShort => 'نقل';

  @override
  String get supervisorDismiss => 'تجاهل';

  @override
  String get supervisorClose => 'إغلاق';

  @override
  String get supervisorActionFailed => 'تعذّر تنفيذ الإجراء. حاول مرة أخرى.';

  @override
  String get supervisorLoadingCaption => 'جارٍ تحميل مقترحات الجدولة…';

  @override
  String get supervisorEmptyTitle => 'لا توجد مقترحات جدولة الآن';

  @override
  String get supervisorEmptyMessage =>
      'يقترح المشرف أوقاتًا عندما تحتاج أعمالك إلى فترة مناسبة — لا شيء ينتظر منك.';

  @override
  String get supervisorRebalanceCta => 'أعد ترتيب يومي';

  @override
  String get supervisorRebalanceQuick => 'أعد ترتيب اليوم بنقرة واحدة';

  @override
  String get supervisorRebalancePlanTitle => 'خطة إعادة ترتيب اليوم';

  @override
  String get supervisorRebalanceNone => 'لا حاجة لإعادة ترتيب — يومك يتّسع.';

  @override
  String get supervisorRebalanceTriggeredDefault =>
      'تعارض أو طاقة منخفضة حرّك فترات اليوم.';

  @override
  String get supervisorRebalanceShiftHint =>
      'وافق على الفترة المنقولة لإضافتها إلى تقويمك.';

  @override
  String get supervisorRebalanceFailed =>
      'تعذّر تشغيل إعادة الترتيب الآن. حاول مرة أخرى.';

  @override
  String get supervisorBackToProposals => 'عودة إلى المقترحات';

  @override
  String get supervisorOfflineBanner =>
      'نعرض المقترحات المحفوظة — أنت غير متصل';

  @override
  String get supervisorErrorTitle => 'تعذّر تحميل المقترحات';

  @override
  String get supervisorErrorMessage =>
      'تعذّر تحميل مقترحات جدولتك. تقويمك لم يتغيّر — حاول مرة أخرى.';

  @override
  String get supervisorRetry => 'أعد المحاولة';

  @override
  String supervisorSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقترح جدولة للمراجعة',
      many: '$count مقترح جدولة للمراجعة',
      few: '$count مقترحات جدولة للمراجعة',
      two: 'مقترحا جدولة للمراجعة',
      one: 'مقترح جدولة واحد للمراجعة',
      zero: '0 مقترح جدولة للمراجعة',
    );
    return '$_temp0';
  }

  @override
  String get supervisorReviewInToday => 'راجع في اليوم';

  @override
  String get supervisorQueueTitle => 'قائمة جدولة المشرف';

  @override
  String get supervisorQueueEmpty => 'القائمة فارغة — المشرف هادئ.';

  @override
  String get supervisorCanvasProposedLabel => 'الفترات المقترحة';

  @override
  String get supervisorCanvasApprovedSemantics => 'أُضيفت إلى التقويم';

  @override
  String get supervisorCanvasPendingSemantics => 'بانتظار الموافقة';

  @override
  String get supervisorRationaleDeepCreative =>
      'اختيرت في نافذة تركيز عميق — أوضح طاقة لديك في اليوم.';

  @override
  String get supervisorRationaleOperationalWork =>
      'اختيرت في نافذة عمل ثابتة للمهام التشغيلية السريعة.';

  @override
  String get supervisorRationaleLightAdmin =>
      'اختيرت في نافذة إدارية خفيفة لا تحتاج تركيزًا كبيرًا.';

  @override
  String get supervisorRationalePhysicalErrand =>
      'اختيرت في فجوة عصرية منخفضة الطاقة — مثالية للمشاوير.';

  @override
  String get supervisorRationaleSocialRelational =>
      'اختيرت في نافذة مسائية تناسب العائلة والتواصل.';

  @override
  String get supervisorRationaleFallback =>
      'مقترحة في أول فجوة تركيز متاحة لك.';

  @override
  String durationHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ساعة',
      many: '$hours ساعة',
      few: '$hours ساعات',
      two: 'ساعتان',
      one: 'ساعة واحدة',
      zero: '0 ساعة',
    );
    return '$_temp0';
  }

  @override
  String durationMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '0 دقيقة',
    );
    return '$_temp0';
  }

  @override
  String durationJoin(String first, String second) {
    return '$first و$second';
  }

  @override
  String relativeDate(String kind, String date) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'today': 'اليوم',
        'yesterday': 'أمس',
        'tomorrow': 'غدًا',
        'other': '$date',
      },
    );
    return '$_temp0';
  }

  @override
  String listJoinLast(String head, String last) {
    return '$head و$last';
  }

  @override
  String get serverErrorGeneric => 'تعذّر إكمال الطلب. حاول مرة أخرى.';

  @override
  String get serverErrorInvalidRequest =>
      'تحقّق من البيانات التي أدخلتها ثم حاول مرة أخرى.';

  @override
  String get menubarWindowTitle => 'LifeOS — التركيز';

  @override
  String get driftBannerWindowTitle => 'LifeOS — حاجب التشتّت';

  @override
  String get firstRunErrorBody =>
      'سنستخدم الإعدادات الافتراضية الآن، ويمكنك تغييرها لاحقًا في أي وقت.';

  @override
  String get pairIntentHint =>
      'سجّل الدخول أولًا، ثم امسح الرمز الظاهر على جهاز Mac.';

  @override
  String get busySignIn => 'جارٍ تسجيل الدخول…';

  @override
  String get busySignUp => 'جارٍ إنشاء الحساب…';

  @override
  String get authGenericError => 'تعذّر إكمال الطلب. أعد المحاولة.';

  @override
  String get resetResend => 'أعد إرسال الرمز';

  @override
  String resetResendIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'إعادة الإرسال خلال $seconds ثانية',
      many: 'إعادة الإرسال خلال $seconds ثانية',
      few: 'إعادة الإرسال خلال $seconds ثوانٍ',
      two: 'إعادة الإرسال خلال ثانيتين',
      one: 'إعادة الإرسال خلال ثانية واحدة',
      zero: 'إعادة الإرسال خلال 0 ثانية',
    );
    return '$_temp0';
  }

  @override
  String get resetChangeEmail => 'تغيير';

  @override
  String get resetBusySending => 'جارٍ إرسال الرمز…';

  @override
  String get resetBusySaving => 'جارٍ الحفظ…';

  @override
  String get resetSuccess => 'تغيّرت كلمة المرور. سجّل الدخول بكلمتك الجديدة.';

  @override
  String get scannerRetryAnother => 'امسح رمزًا آخر';

  @override
  String get pairingFailedTitle => 'تعذّر ربط هذا الجهاز.';

  @override
  String get macSignInHelp =>
      'لا يوجد هاتف قريب؟ سجّل الدخول من أي هاتف ببريدك، ثم اختر «ربط جهاز Mac».';

  @override
  String get macSignInQrLabel => 'رمز الربط QR';

  @override
  String get macSignInExpiredPlaceholder => 'انتهت صلاحية رمز QR';

  @override
  String get confirmPairingBusy => 'جارٍ تسجيل الدخول…';

  @override
  String onboardingStepOf(int step, int total) {
    return 'الخطوة $step من $total';
  }

  @override
  String get onboardingBack => 'السابق';

  @override
  String get onboardingStage1Step1Title => 'الثلاثاء الذي ترفض أن تعيشه';

  @override
  String get onboardingStage1Step1Hint =>
      'بعد خمس سنوات، إن لم يتغيّر شيء — تخيّل ثلاثاءً عاديًا.';

  @override
  String get onboardingStage1Step2Title => 'الثلاثاء الذي تريده بعد ثلاث سنوات';

  @override
  String get onboardingStage1Step2Hint =>
      'سطر صادق لكل محور من المحاور السبعة.';

  @override
  String get onboardingStage1Step3Title => 'من الذي تصير إليه؟';

  @override
  String get onboardingStage1Step3Hint => 'اكتب عبارة هوية واحدة بصيغة الحاضر.';

  @override
  String get onboardingStage2Step1Title => 'إلى أين تذهب ساعات أسبوعك؟';

  @override
  String get onboardingStage2Step1Hint => 'متوسطك الأسبوعي بصدق، بالساعات.';

  @override
  String get onboardingStage2Step2Title => 'جسدك ومحطاتك الثابتة';

  @override
  String get onboardingStage2Step2Hint =>
      'ما يحتاجه جسدك، وما لا يساوم عليه أسبوعك.';

  @override
  String get onboardingStage2Step3Title => 'متى يكون ذهنك في أوج صفائه؟';

  @override
  String get onboardingStage2Step3Hint => 'اختر النافذة التي تحمي أعمق عملك.';

  @override
  String get onboardingStage2Step4Title => 'الحد الأدنى الذي يحتاجه كل محور';

  @override
  String get onboardingStage2Step4Hint =>
      'حدّد الحد الأسبوعي الأدنى كي لا يتراجع أي محور بصمت.';

  @override
  String get onboardingStage3Step1Title => 'أي موسم تدخل الآن؟';

  @override
  String get onboardingStage3Step1Hint =>
      'كلمة واحدة أو عبارة قصيرة تلخّص الفصل القادم.';

  @override
  String get onboardingStage3Step2Title => 'معاركك الكبرى: من واحدة إلى ثلاث';

  @override
  String get onboardingStage3Step2Hint =>
      'نتائج خلال شهر تجعل هذا الموسم فوزًا.';

  @override
  String get onboardingStage3Step3Title => 'أولى عاداتك الصغيرة';

  @override
  String get onboardingStage3Step3Hint =>
      'عادتان كحد أقصى، لتبقى الأسابيع الأولى ممكنة.';

  @override
  String get pulseShortcutsTitle => 'إعداد الاختصارات';

  @override
  String get pulseShortcutsSubtitle => 'اختصارات Apple وأتمتة التقويم';

  @override
  String pulseNextPrayerStatus(String prayer, String clock) {
    return 'الصلاة القادمة: $prayer · $clock';
  }

  @override
  String pulsePendingProposals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اقتراح بانتظار قرارك',
      many: '$count اقتراحًا بانتظار قرارك',
      few: '$count اقتراحات بانتظار قرارك',
      two: 'اقتراحان بانتظار قرارك',
      one: 'اقتراح واحد بانتظار قرارك',
      zero: 'لا اقتراحات بانتظار قرارك',
    );
    return '$_temp0';
  }

  @override
  String get pulseStatusLabel => 'الحالة';

  @override
  String get pulseMoreTitle => 'المزيد';

  @override
  String get pulseMoreSettings => 'الإعدادات';

  @override
  String get pulseMoreSettingsSubtitle => 'المظهر واللغة والحساب والبيانات';

  @override
  String get pulseMoreMemory => 'ذاكرة الذكاء';

  @override
  String get pulseMoreMemorySubtitle => 'الحقائق التي يتذكّرها LifeOS عنك';

  @override
  String get pulseMoreDevices => 'الأجهزة والربط';

  @override
  String get pulseMoreDevicesScanSubtitle => 'اربط جهاز Mac بمسح رمز';

  @override
  String get pulseMoreDevicesManageSubtitle =>
      'إدارة الأجهزة المرتبطة من الإعدادات';

  @override
  String get pulseMoreShortcutsSubtitle => 'Siri والاختصارات وأتمتة التقويم';

  @override
  String get pulseMoreGrace => 'فترة التعافي';

  @override
  String get pulseMoreGraceSubtitle => 'أدِر فترة التعافي من الإعدادات';

  @override
  String get pulseMoreHelp => 'المساعدة وحول التطبيق';

  @override
  String get pulseMoreHelpSubtitle => 'معلومات التطبيق والإصدار والدعم';

  @override
  String get pulseAboutBody => 'مساحة يومية هادئة لأهدافك وصحتك ودينك ومعرفتك.';

  @override
  String get pulseAboutLegalese => 'الخصوصية أساس التصميم، وبياناتك تبقى ملكك.';

  @override
  String get pulseClose => 'إغلاق';

  @override
  String get todayHomeGreetingMorning => 'صباح الخير';

  @override
  String get todayHomeGreetingAfternoon => 'مساء الخير';

  @override
  String get todayHomeGreetingEvening => 'مساء الخير';

  @override
  String get todayHomeHeroLabel => 'إنجاز اليوم';

  @override
  String get todayHomeHeroEmptyMessage =>
      'يومك مفتوح. اختر إنجازًا واحدًا يستحق 60–90 دقيقة.';

  @override
  String get todayHomeHeroPlanToday => 'خطّط ليومك';

  @override
  String get todayHomeEnterLaserMode => 'ابدأ التركيز';

  @override
  String get todayHomeHeroProgressLabel => 'وقت إنجاز اليوم';

  @override
  String get todayHomeCategoryUrgency => 'إلحاح';

  @override
  String get todayHomeCategoryJoy => 'فرح';

  @override
  String get todayHomeCategorySatisfaction => 'رضا';

  @override
  String get todayHomeCloseDay => 'اختم اليوم';

  @override
  String get todayHomeNextUp => 'التالي';

  @override
  String get todayHomeNothingScheduled => 'لا مواعيد بعد — يومك خالٍ.';

  @override
  String get todayHomeTriageBannerTitle => 'بحاجة إلى مراجعتك';

  @override
  String get todayHomeTriageOpenAll => 'راجع الكل';

  @override
  String get todayHomePillsTitle => 'عادات صغيرة ومحطات يومية';

  @override
  String todayHomePrayerAnchor(String prayer, String clock) {
    return '$prayer في $clock';
  }

  @override
  String get todayHomeOfflineNote =>
      'لا يوجد اتصال — نعرض بياناتك المحفوظة، وسنحدّثها عند عودة الاتصال.';

  @override
  String get todayHomeErrorTitle => 'تعذّر تحميل يومك.';

  @override
  String get todayHomeErrorMessage => 'تحقّق من اتصالك ثم أعد المحاولة.';

  @override
  String get todayHomeRetry => 'أعد المحاولة';

  @override
  String get todayHomeSettings => 'الإعدادات';

  @override
  String get todayHomeQuickCaptureTitle => 'إضافة سريعة';

  @override
  String get todayHomeQuickCaptureMemory => 'أضف ذكرى اليوم';

  @override
  String get todayHomeQuickCaptureExpense => 'سجّل مصروفًا';

  @override
  String get todayHomeQuickCaptureLaser => 'ابدأ جلسة تركيز';

  @override
  String get todayHomeQuickCaptureVoice => 'سجّل ملاحظة صوتية';

  @override
  String get todayHomeQuickCaptureComingSoon => 'قريبًا';

  @override
  String get todayHomePrayerFajr => 'الفجر';

  @override
  String get todayHomePrayerDhuhr => 'الظهر';

  @override
  String get todayHomePrayerAsr => 'العصر';

  @override
  String get todayHomePrayerMaghrib => 'المغرب';

  @override
  String get todayHomePrayerIsha => 'العشاء';

  @override
  String get supervisorAlternativeSlots => 'أوقات بديلة';

  @override
  String get supervisorConflictNotice => 'تتعارض هذه الفترة مع موعد آخر.';

  @override
  String get supervisorNoCalendarNotice => 'لم يُربط تقويم قابل للكتابة بعد.';

  @override
  String get supervisorConnectCalendar => 'اربط تقويمًا';

  @override
  String get supervisorShiftedToNextSlot => 'نُقل إلى أفضل فترة تالية.';

  @override
  String get supervisorChangeReverted => 'أُعيد المقترح إلى مكانه.';

  @override
  String get supervisorActionInFlight => 'جارٍ تحديث المقترح…';

  @override
  String get warRoomTitle => 'غرفة الاستراتيجية';

  @override
  String get warRoomGroupReview => 'المراجعة';

  @override
  String get warRoomGroupWork => 'العمل';

  @override
  String get warRoomGroupModules => 'الوحدات';

  @override
  String get warRoomGroupSystem => 'النظام';

  @override
  String get warRoomToday => 'اليوم';

  @override
  String get warRoomWeeklyWarRoom => 'غرفة الاستراتيجية الأسبوعية';

  @override
  String get warRoomMemoryTimeline => 'الخط الزمني للملاحظات';

  @override
  String get warRoomClickupWorkspaces => 'مساحات عمل ClickUp';

  @override
  String get warRoomFinanceLedger => 'السجل المالي';

  @override
  String get warRoomHealthHabits => 'الصحة والعادات';

  @override
  String get warRoomKnowledgeLibrary => 'مكتبة المعرفة';

  @override
  String get warRoomConnectorsSettings => 'التكاملات والإعدادات';

  @override
  String get warRoomGraceMode => 'وضع التسامح';

  @override
  String get warRoomMemoryInspector => 'مستكشف الذاكرة';

  @override
  String get warRoomExportData => 'تصدير البيانات';

  @override
  String get warRoomDeleteAccount => 'حذف الحساب';

  @override
  String get warRoomExportDeleteAccount => 'تصدير البيانات / حذف الحساب';

  @override
  String get warRoomCollapseRail => 'طيّ التنقل';

  @override
  String get warRoomExpandRail => 'توسيع التنقل';

  @override
  String get warRoomCollapseInspector => 'طيّ لوحة المساعد';

  @override
  String get warRoomExpandInspector => 'توسيع لوحة المساعد';

  @override
  String get warRoomCollapseCanvas => 'طيّ مساحة العمل';

  @override
  String get warRoomExpandCanvas => 'توسيع مساحة العمل';

  @override
  String get warRoomPaletteTrigger => 'الأوامر ⌘K';

  @override
  String get warRoomPaletteTrigger2 => 'الأوامر ⌃K';

  @override
  String get warRoomPaletteHint => 'اضغط ⌘K للأوامر';

  @override
  String get warRoomPaletteHint2 => 'اضغط ⌃K للأوامر';

  @override
  String get warRoomPaletteTitle => 'لوحة الأوامر';

  @override
  String get warRoomPaletteSearchHint => 'انتقل إلى قسم أو إجراء…';

  @override
  String get warRoomPaletteEmpty => 'لا توجد نتائج مطابقة. جرّب كلمة أخرى.';

  @override
  String get warRoomPaletteSections => 'الأقسام';

  @override
  String get warRoomPaletteActions => 'الإجراءات';

  @override
  String get warRoomPaletteSettings => 'الإعدادات';

  @override
  String get warRoomPaletteRecent => 'الأخيرة';

  @override
  String get warRoomActionToday => 'افتح خط اليوم';

  @override
  String get warRoomActionWeekly => 'افتح غرفة الاستراتيجية الأسبوعية';

  @override
  String get warRoomActionMemory => 'افتح الخط الزمني للملاحظات';

  @override
  String get warRoomActionClickup => 'افتح مساحات عمل ClickUp';

  @override
  String get warRoomActionFinance => 'افتح السجل المالي';

  @override
  String get warRoomActionHealth => 'افتح الصحة والعادات';

  @override
  String get warRoomActionKnowledge => 'افتح مكتبة المعرفة';

  @override
  String get warRoomActionSettings => 'افتح التكاملات والإعدادات';

  @override
  String get warRoomActionMemoryInspector => 'افتح مستكشف الذاكرة';

  @override
  String get warRoomActionDayView => 'الانتقال إلى عرض اليوم';

  @override
  String get warRoomActionWeekView => 'الانتقال إلى عرض الأسبوع';

  @override
  String get warRoomActionRefresh => 'تحديث بيانات غرفة الاستراتيجية';

  @override
  String get warRoomActionRunReview => 'ابدأ المراجعة الأسبوعية';

  @override
  String get warRoomActionRefreshBriefing => 'حدّث ملخص اليوم';

  @override
  String get warRoomActionToggleInspector => 'إظهار/طيّ لوحة المساعد';

  @override
  String get warRoomActionToggleRail => 'إظهار/طيّ شريط التنقل';

  @override
  String get warRoomActionToggleCanvas => 'إظهار/طيّ مساحة العمل';

  @override
  String get warRoomActionOpenProposals => 'مراجعة مقترحات الجدولة';

  @override
  String get warRoomActionOpenReview => 'افتح المراجعة الأسبوعية';

  @override
  String get warRoomDetailDayGrid => 'الفعلي مقابل المخطّط، ساعة بساعة';

  @override
  String get warRoomDetailWeekChart => 'أعمدة قياسات السبعة أيام بالدقائق';

  @override
  String get warRoomDetailRefresh => 'أعد تحميل أحدث لقطة للوحة';

  @override
  String get warRoomDetailRunReview => 'أنشئ المراجعة الأسبوعية';

  @override
  String get warRoomDetailRefreshBriefing => 'أعد توليد ملخص اليوم';

  @override
  String get warRoomDetailOpenProposals =>
      'وافق أو انقل أو تجاهل الفترات المقترحة';

  @override
  String get warRoomDetailOpenReview => 'أحدث مراجعة أسبوعية وبطاقات الرؤى';

  @override
  String get warRoomDetailToggleInspector => 'طيّ أو توسيع المساعد في الجانب';

  @override
  String get warRoomDetailToggleRail => 'طيّ أو توسيع شريط التنقل';

  @override
  String get warRoomDetailToggleCanvas => 'طيّ أو توسيع مساحة العمل';

  @override
  String get warRoomActualHeading => 'الفعلي · قياسات جهاز Mac';

  @override
  String get warRoomActualHeading2 => 'الفعلي · قياسات الجهاز';

  @override
  String get warRoomPlannedHeading => 'المخطّط · المرتكزات';

  @override
  String get warRoomDayView => 'اليوم';

  @override
  String get warRoomWeekView => 'الأسبوع';

  @override
  String get warRoomLegendActual => 'الفعلي';

  @override
  String get warRoomLegendPlanned => 'المخطّط';

  @override
  String get warRoomLegendHighlight => 'إنجاز اليوم';

  @override
  String get warRoomLegendPrayers => 'الصلاة';

  @override
  String get warRoomLegendProposals => 'المقترحات';

  @override
  String get warRoomLegendNow => 'الآن';

  @override
  String get warRoomPrayersLabel => 'مواقيت الصلاة';

  @override
  String get warRoomDeepWorkLabel => 'عمل عميق';

  @override
  String get warRoomWorkMaintenanceLabel => 'أعمال المتابعة';

  @override
  String get warRoomDriftLabel => 'تشتت';

  @override
  String get warRoomOtherLabel => 'أخرى';

  @override
  String get warRoomCalendarLayerLabel => 'التقويم';

  @override
  String get warRoomLaserActive => 'وضع الليزر نشط';

  @override
  String get warRoomLaserIdle => 'وضع الليزر غير نشط';

  @override
  String get warRoomAllDayLabel => 'طوال اليوم';

  @override
  String get warRoomProposedMarkerLabel => 'مقترح';

  @override
  String get warRoomApprovedMarkerLabel => 'أُضيف إلى التقويم';

  @override
  String get warRoomDismissedMarkerLabel => 'مُتجاهل';

  @override
  String get warRoomNothingPlannedForDay =>
      'لم تسجّل إنجازاً أو صلاةً لهذا اليوم.';

  @override
  String get warRoomNoTelemetryForDay => 'لم تستلم قياسات جهاز Mac لهذا اليوم.';

  @override
  String get warRoomNoActualBlocksForDay => 'لم تُسجّل فترات فعلية لهذا اليوم.';

  @override
  String get warRoomNoPlannedAnchorsForDay => 'لا شيء مخطّط لهذا اليوم.';

  @override
  String warRoomTotalActualLabel(String arg1) {
    return 'الفعلي: $arg1';
  }

  @override
  String warRoomTotalFocusedLabel(String arg1) {
    return 'التركيز: $arg1';
  }

  @override
  String get warRoomWeekDelta => 'مثل الأسبوع الماضي';

  @override
  String warRoomWeekDelta2(String arg1) {
    return '+$arg1 عن الأسبوع الماضي';
  }

  @override
  String warRoomWeekDelta3(String arg1) {
    return '−$arg1 عن الأسبوع الماضي';
  }

  @override
  String warRoomHighlightWindowSemantics(String arg1, String arg2) {
    return 'إنجاز اليوم $arg1، $arg2';
  }

  @override
  String warRoomActualBlockSemantics(String arg1, String arg2, String arg3) {
    return 'فترة فعلية $arg1، $arg2، $arg3';
  }

  @override
  String warRoomPrayerAnchorSemantics(String arg1, String arg2, String arg3) {
    return '$arg1، $arg2، $arg3';
  }

  @override
  String warRoomTimelineEntrySemantics(String arg1, String arg2) {
    return '$arg1، $arg2';
  }

  @override
  String warRoomWeekBarTooltip(
    String arg1,
    String arg2,
    String arg3,
    String arg4,
  ) {
    return '$arg1 · تركيز $arg2 · متابعة $arg3 · تشتت $arg4';
  }

  @override
  String get warRoomEmptyTitle => 'تبدأ غرفة الاستراتيجية مع أول إنجاز مثبّت.';

  @override
  String get warRoomEmptyMessage =>
      'ثبّت إنجاز اليوم ثم تابع وقتك الفعلي إلى جانب مرتكزاتك المخططة.';

  @override
  String get warRoomEmptyCta => 'ثبّت إنجاز اليوم';

  @override
  String get warRoomMemoryEmptyTitle => 'ستظهر ملاحظاتك هنا';

  @override
  String get warRoomMemoryEmptyMessage =>
      'الحقائق التي تؤكدها والكتب التي تضيفها ستظهر في هذا الخط الزمني.';

  @override
  String get warRoomClickupEmptyTitle => 'لم تُربط مساحة ClickUp بعد';

  @override
  String get warRoomClickupEmptyMessage =>
      'اربط مساحة عمل ClickUp لعرض مهامها هنا.';

  @override
  String get warRoomClickupConnectCta => 'اربط ClickUp';

  @override
  String get warRoomErrorTitle => 'تعذّر تحميل غرفة الاستراتيجية';

  @override
  String get warRoomErrorMessage => 'أعد المحاولة — بياناتك محفوظة بأمان.';

  @override
  String get warRoomRetry => 'أعد المحاولة';

  @override
  String get warRoomOfflineBanner => 'غير متصل — نعرض آخر بيانات محفوظة.';

  @override
  String warRoomOfflineBannerWithSync(String arg1) {
    return 'غير متصل — نعرض آخر بيانات محفوظة. آخر مزامنة $arg1.';
  }

  @override
  String get warRoomRefresh => 'تحديث';

  @override
  String warRoomLastSynced(String arg1) {
    return 'آخر مزامنة $arg1';
  }

  @override
  String get warRoomSyncing => 'جارٍ التحديث…';

  @override
  String get warRoomMinWidthTitle =>
      'وسّع النافذة إلى 1024 بكسل أو أكثر لفتح غرفة الاستراتيجية.';

  @override
  String get warRoomMinWidthSubcopy =>
      'غرفة الاستراتيجية مصمّمة لشاشة الحاسوب.';

  @override
  String get warRoomDesktopRequiredTitle => 'غرفة الاستراتيجية على الحاسوب';

  @override
  String get warRoomDesktopRequiredMessage =>
      'افتح غرفة الاستراتيجية من تطبيق الحاسوب لتجربة المكتب الكاملة.';

  @override
  String get warRoomBackToPulse => 'العودة إلى النبض';

  @override
  String get warRoomInspectorTitle => 'مساعد السياق الذكي';

  @override
  String get warRoomInspectorTabAssistant => 'المساعد';

  @override
  String get warRoomInspectorTabReview => 'المراجعة';

  @override
  String get warRoomPriorityTitle => 'توزيع وقت اليوم';

  @override
  String get warRoomLinkedNotesTitle => 'كتب وملاحظات مرتبطة';

  @override
  String get warRoomOpenLibrary => 'افتح المكتبة';

  @override
  String warRoomMoreNotes(String arg1) {
    return '+$arg1 أخرى';
  }

  @override
  String get warRoomReviewStudioTitle => 'المراجعة الأسبوعية';

  @override
  String get warRoomBriefingLabel => 'ملخص اليوم';

  @override
  String get warRoomNoBriefing => 'لم نُعدّ ملخص اليوم بعد.';

  @override
  String get warRoomRefreshBriefing => 'حدّث الملخص';

  @override
  String get warRoomBriefingCached => 'ملخص محفوظ';

  @override
  String get warRoomBriefingRefreshFailed =>
      'تعذّر تحديث الملخص. حاول مرة أخرى.';

  @override
  String get warRoomNoLinkedNotes => 'لا توجد ملاحظات مرتبطة بعد.';

  @override
  String get warRoomNoReview =>
      'لم تبدأ مراجعتك الأسبوعية بعد — ابدأ أول مراجعة.';

  @override
  String get warRoomRunningReview => 'جارٍ إعداد المراجعة الأسبوعية…';

  @override
  String get warRoomReviewFailed =>
      'تعذّر إعداد المراجعة الأسبوعية الآن. أعد المحاولة بعد قليل.';

  @override
  String get warRoomReviewDeferredTitle => 'المراجعة الأسبوعية مؤجلة مؤقتًا';

  @override
  String get warRoomReviewDeferredMessage =>
      'الحصة مشغولة الآن. نحفظ مكانك — أعد المحاولة بعد قليل.';

  @override
  String warRoomReviewDeferredMessage2(String arg1) {
    return 'الحصة مشغولة الآن. أعد المحاولة خلال $arg1 تقريبًا.';
  }

  @override
  String warRoomQuotaUsed(String arg1) {
    return 'استُخدم $arg1% من حصة هذه الفترة';
  }

  @override
  String get warRoomRetryReview => 'أعد المحاولة';

  @override
  String warRoomReviewWeek(String arg1) {
    return 'أسبوع $arg1';
  }

  @override
  String warRoomGeneratedAt(String arg1) {
    return 'أُنشئ $arg1';
  }

  @override
  String get warRoomInspectorEmptyTitle => 'مساعد السياق بانتظار بياناتك';

  @override
  String get warRoomInspectorEmptyMessage =>
      'سيظهر هنا ملخص اليوم والملاحظات المرتبطة والمراجعة الأسبوعية.';

  @override
  String get warRoomPrayerName => 'الفجر';

  @override
  String get warRoomPrayerName2 => 'الظهر';

  @override
  String get warRoomPrayerName3 => 'العصر';

  @override
  String get warRoomPrayerName4 => 'المغرب';

  @override
  String get warRoomPrayerName5 => 'العشاء';

  @override
  String get warRoomPrayerStatus => 'تمّت';

  @override
  String get warRoomPrayerStatus2 => 'جماعة';

  @override
  String get warRoomPrayerStatus3 => 'متأخرة';

  @override
  String get warRoomPrayerStatus4 => 'لم تُسجّل';

  @override
  String get warRoomPrayerStatus5 => 'لم يحن بعد';

  @override
  String get warRoomPrayerStatus6 => 'في وقتها';

  @override
  String get warRoomFocusClassLabel => 'عمل عميق';

  @override
  String get warRoomFocusClassLabel2 => 'أعمال المتابعة';

  @override
  String get warRoomFocusClassLabel3 => 'أعمال إدارية خفيفة';

  @override
  String get warRoomFocusClassLabel4 => 'مشاوير';

  @override
  String get warRoomFocusClassLabel5 => 'تواصل';

  @override
  String get warRoomClickupWorkspaceTag => 'العمل';

  @override
  String get warRoomClickupWorkspaceTag2 => 'المشروع الخاص';

  @override
  String get warRoomClickupWorkspaceTag3 => 'مساحة عمل';

  @override
  String get warRoomClickupStatus => 'مفتوحة';

  @override
  String get warRoomClickupStatus2 => 'قيد التنفيذ';

  @override
  String get warRoomClickupStatus3 => 'مكتملة';

  @override
  String get warRoomClickupStatus4 => 'مغلقة';

  @override
  String get warRoomClickupStatus5 => 'قيد المتابعة';

  @override
  String get warRoomClickupGroupPrivate => 'الخاص';

  @override
  String warRoomClickupDue(String arg1) {
    return 'مستحقة $arg1';
  }

  @override
  String get warRoomClickupComplete => 'إكمال';

  @override
  String get warRoomClickupFocus => 'بدء التركيز';

  @override
  String get warRoomClickupPriority => 'أولوية عالية';

  @override
  String get warRoomClickupPriority2 => 'أولوية متوسطة';

  @override
  String get warRoomClickupPriority3 => 'أولوية منخفضة';

  @override
  String get warRoomLinkedNoteTypeToken => 'كتاب';

  @override
  String get warRoomLinkedNoteTypeToken2 => 'دورة';

  @override
  String get warRoomLinkedNoteTypeToken3 => 'ملاحظة';

  @override
  String get warRoomLinkedNoteTypeToken4 => 'حقيقة';

  @override
  String get warRoomLinkedNoteTypeToken5 => 'معرفة';

  @override
  String get warRoomLinkedNoteTypeToken6 => 'ذاكرة';

  @override
  String get warRoomLinkedNoteTypeToken7 => 'مالية';

  @override
  String get warRoomLinkedNoteTypeToken8 => 'صحة';

  @override
  String get warRoomLinkedNoteTypeToken9 => 'مهنة';

  @override
  String get warRoomLinkedNoteTypeToken10 => 'مشروع';

  @override
  String get warRoomLinkedNoteTypeToken11 => 'روحاني';

  @override
  String get warRoomLinkedNoteTypeToken12 => 'علاقات';

  @override
  String get warRoomReviewCardKind => 'بطاقة النتائج الأسبوعية';

  @override
  String get warRoomReviewCardKind2 => 'مقترح جدولة';

  @override
  String get warRoomReviewCardKind3 => 'موافقة تكامل';

  @override
  String get warRoomReviewCardKind4 => 'جدوى الاستحواذ';

  @override
  String get warRoomReviewCardKind5 => 'بطاقة رؤى';

  @override
  String get warRoomProposalSourceLabel => 'المالية';

  @override
  String get warRoomProposalSourceLabel2 => 'الصحة';

  @override
  String get warRoomProposalSourceLabel3 => 'المهنة';

  @override
  String get warRoomProposalSourceLabel4 => 'المشروع';

  @override
  String get warRoomProposalSourceLabel5 => 'المعرفة';

  @override
  String get warRoomProposalSourceLabel6 => 'الروحاني';

  @override
  String get warRoomProposalSourceLabel7 => 'العلاقات';

  @override
  String get warRoomProposalSourceLabel8 => 'الجدولة';
}
