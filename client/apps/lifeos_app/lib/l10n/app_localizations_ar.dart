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
  String get menubarHotkeyHintSemantics => 'اختصار الالتقاط السريع: ⌘⇧Space';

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

  @override
  String get financeCopy1 => 'المال';

  @override
  String get financeCopy2 => 'أعد المحاولة';

  @override
  String get financeCopy3 => 'إلغاء';

  @override
  String get financeCopy4 => 'حفظ';

  @override
  String get financeCopy5 => 'جارٍ الحفظ…';

  @override
  String get financeCopy6 => 'إغلاق';

  @override
  String get financeCopy7 => 'تراجع';

  @override
  String get financeCopy8 => 'تعديل';

  @override
  String get financeCopy9 => 'حذف';

  @override
  String get financeCopy10 => 'جارٍ تحميل أموالك…';

  @override
  String get financeCopy11 =>
      'تُعرض بيانات محفوظة على جهازك — ستتحدّث عند عودة الاتصال';

  @override
  String get financeCopy12 => 'بحاجة إلى تصنيف';

  @override
  String get financeCopy13 => 'غير محددة';

  @override
  String get financeCopy14 => 'المبلغ';

  @override
  String get financeCopy15 => 'المحفظة';

  @override
  String get financeCopy16 => 'احتياجات أساسية';

  @override
  String get financeCopy17 => 'استثمار في العمل';

  @override
  String get financeCopy18 => 'تطوير ذاتي';

  @override
  String get financeCopy19 => 'صدقة وعائلة';

  @override
  String get financeCopy20 => 'ترفيه ورغبات';

  @override
  String get financeCopy21 => 'تحويل بين حساباتك';

  @override
  String get financeCopy22 => 'دَين / مستحقات';

  @override
  String get financeCopy23 => 'أضف أول محفظة';

  @override
  String get financeCopy24 =>
      'أضف أول محفظة لتتابع رصيدك وإنفاقك في مكان واحد.';

  @override
  String get financeCopy25 => 'أضف محفظة';

  @override
  String get financeCopy26 => 'تعذر تحميل أموالك';

  @override
  String get financeCopy27 => 'تحقق من اتصالك ثم أعد المحاولة.';

  @override
  String get financeCopy28 => 'المحافظ';

  @override
  String get financeCopy29 => 'إجمالي الرصيد';

  @override
  String get financeCopy30 => 'كل عملة تظهر منفصلة.';

  @override
  String get financeCopy31 => 'أضف عملية';

  @override
  String get financeCopy32 => 'أضف دخلًا';

  @override
  String get financeCopy33 => 'تحويل';

  @override
  String get financeCopy34 => 'تحديث';

  @override
  String get financeCopy35 => 'تصنيف العمليات';

  @override
  String get financeCopy36 => 'خيارات أكثر';

  @override
  String get financeCopy37 => 'إعداد اختصارات iOS';

  @override
  String get financeCopy38 => 'راجع الآن';

  @override
  String get financeCopy39 => 'فئات الإنفاق';

  @override
  String financeCopy40(String parts) {
    return 'الإنفاق حسب الفئة: $parts';
  }

  @override
  String get financeCopy41 => 'لا إنفاق مسجل في هذه الفترة بعد.';

  @override
  String get financeCopy42 => 'هذا الشهر ومدة تغطية المصاريف';

  @override
  String get financeCopy43 => 'الدخل';

  @override
  String get financeCopy44 => 'الإنفاق';

  @override
  String get financeCopy45 => 'الصافي';

  @override
  String get financeCopy46 => 'هذا الشهر';

  @override
  String get financeCopy47 => 'مدة تغطية المصاريف';

  @override
  String get financeCopy48 =>
      'كم تكفي أرصدتك السائلة لتغطية المصروفات الأساسية بالوتيرة الشهرية الحالية.';

  @override
  String get financeCopy49 =>
      'أضف بعض المصروفات الأساسية لنحسب لك مدة تغطية أموالك.';

  @override
  String get financeCopy50 => 'الفواتير والاشتراكات المتكررة';

  @override
  String get financeCopy51 =>
      'لا توجد فواتير مستحقة خلال الأيام الثلاثة القادمة';

  @override
  String get financeCopy52 => 'متأخرة';

  @override
  String get financeCopy53 => 'علّمها مدفوعة';

  @override
  String get financeCopy54 => 'أجّل يومًا';

  @override
  String get financeCopy55 => 'أضف فاتورة';

  @override
  String get financeCopy56 => 'أسبوعيًا';

  @override
  String get financeCopy57 => 'شهريًا';

  @override
  String get financeCopy58 => 'مخصص';

  @override
  String get financeCopy59 => 'الاسم';

  @override
  String get financeCopy60 => 'تاريخ الاستحقاق القادم';

  @override
  String get financeCopy61 => 'التنبيه قبل (ساعات)';

  @override
  String get financeCopy62 => 'النوع';

  @override
  String get financeCopy63 => 'فاتورة';

  @override
  String get financeCopy64 => 'التكرار';

  @override
  String get financeCopy65 => 'دخل';

  @override
  String get financeCopy66 => 'المحفظة (اختياري)';

  @override
  String get financeCopy67 => 'حفظ الفاتورة';

  @override
  String get financeCopy68 => 'تعذر حفظ الفاتورة. حاول مجددًا.';

  @override
  String get financeCopy69 => 'هل تريد حذف هذه الفاتورة؟';

  @override
  String get financeCopy70 =>
      'ستتوقف التنبيهات القادمة وتبقى العمليات السابقة في سجلك.';

  @override
  String get financeCopy71 => 'علّمت الفاتورة مدفوعة';

  @override
  String get financeCopy72 => 'أدخل اسمًا';

  @override
  String get financeCopy73 => 'أدخل عدد ساعات بين 1 و168';

  @override
  String get financeCopy74 => 'حفظت الفاتورة';

  @override
  String get financeCopy75 => 'حذفت الفاتورة';

  @override
  String get financeCopy76 => 'أجّلت الفاتورة يومًا';

  @override
  String get financeCopy77 => 'تعذر تحديث الفاتورة. حاول مجددًا.';

  @override
  String get financeCopy78 => 'ابحث عن تاجر أو طرف أو ملاحظة…';

  @override
  String get financeCopy79 => 'مسح البحث';

  @override
  String get financeCopy80 => 'لا توجد عمليات مطابقة';

  @override
  String get financeCopy81 => 'جرّب اسمًا آخر أو امسح البحث.';

  @override
  String get financeCopy82 => 'نبحث في العمليات المحفوظة على جهازك';

  @override
  String get financeCopy83 => 'الكل';

  @override
  String get financeCopy84 => 'آخر 30 يومًا';

  @override
  String get financeCopy85 => 'أي تاريخ';

  @override
  String get financeCopy86 => 'مسح الفلاتر';

  @override
  String get financeCopy87 => 'عرض المزيد';

  @override
  String get financeCopy88 => 'جارٍ تحميل المزيد…';

  @override
  String get financeCopy89 => 'العمليات';

  @override
  String get financeCopy90 => 'لا عمليات بعد';

  @override
  String get financeCopy91 => 'أضف مصروفًا أو اربط تنبيهات الرسائل لتظهر هنا.';

  @override
  String get financeCopy92 => 'اليوم';

  @override
  String get financeCopy93 => 'أمس';

  @override
  String get financeCopy94 => 'السجل';

  @override
  String get financeCopy95 => 'التحليلات';

  @override
  String get financeCopy96 => 'الفواتير';

  @override
  String get financeCopy97 => 'كل المحافظ';

  @override
  String get financeCopy98 => 'تفاصيل العملية';

  @override
  String get financeCopy99 => 'تعديل العملية';

  @override
  String get financeCopy100 => 'هل تريد حذف هذه العملية؟';

  @override
  String get financeCopy101 =>
      'سيُعدّل رصيد المحفظة. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get financeCopy102 => 'حدّثت العملية';

  @override
  String get financeCopy103 => 'حذفت العملية';

  @override
  String get financeCopy104 => 'تعذر حذف العملية. حاول مجددًا.';

  @override
  String get financeCopy105 => 'تعذر تحديث العملية. حاول مجددًا.';

  @override
  String get financeCopy106 => 'المصدر';

  @override
  String get financeCopy107 => 'رسالة نصية';

  @override
  String get financeCopy108 => 'إدخال يدوي';

  @override
  String get financeCopy109 => 'إضافة سريعة';

  @override
  String get financeCopy110 => 'غير محددة';

  @override
  String get financeCopy111 => 'الرسالة الأصلية';

  @override
  String get financeCopy112 => 'عرض الرسالة الأصلية';

  @override
  String get financeCopy113 => 'إخفاء الرسالة الأصلية';

  @override
  String financeCopy114(String percent) {
    return 'ثقة التحليل $percent٪';
  }

  @override
  String get financeCopy115 => 'التاريخ';

  @override
  String get financeCopy116 => 'التاجر';

  @override
  String get financeCopy117 => 'الطرف';

  @override
  String get financeCopy118 => 'اختر التاريخ';

  @override
  String get financeCopy119 => 'إضافة عملية سريعة';

  @override
  String get financeCopy120 => 'مثال: 50 تاكسي كاش';

  @override
  String get financeCopy121 => 'أضف المصروف';

  @override
  String get financeCopy122 => 'حفظ العملية';

  @override
  String get financeCopy123 => 'تعذر حفظ العملية. حاول مجددًا.';

  @override
  String get financeCopy124 => 'أو اكتبه بكلماتك';

  @override
  String get financeCopy125 => 'مصروف';

  @override
  String get financeCopy126 => 'أدخل المبلغ';

  @override
  String get financeCopy127 => 'أدخل مبلغًا صحيحًا مثل 120.50';

  @override
  String get financeCopy128 => 'يجب ألا يكون المبلغ سالبًا';

  @override
  String get financeCopy129 => 'يجب أن يكون المبلغ أكبر من صفر';

  @override
  String get financeCopy130 => 'اختر محفظة';

  @override
  String get financeCopy131 => 'اختر محفظتين مختلفتين';

  @override
  String get financeCopy132 => 'اختر محفظتين بالعملة نفسها';

  @override
  String get financeCopy133 => 'أضف محفظة أولًا لتسجيل العمليات.';

  @override
  String get financeCopy134 => 'مع من كانت العملية؟';

  @override
  String get financeCopy135 => 'ملاحظة اختيارية';

  @override
  String get financeCopy136 => 'ملاحظة (اختياري)';

  @override
  String get financeCopy137 => 'من محفظة';

  @override
  String get financeCopy138 => 'إلى محفظة';

  @override
  String get financeCopy139 => 'هذه المحفظة بعملة مختلفة.';

  @override
  String get financeCopy140 => 'تعذر تحديد المحفظة لهذه العملية.';

  @override
  String get financeCopy141 => 'تحقق من الحقول وحاول مجددًا.';

  @override
  String get financeCopy142 => 'لم نعد نجد هذا العنصر.';

  @override
  String get financeCopy143 => 'تعذر الحفظ. حاول مجددًا.';

  @override
  String get financeCopy144 =>
      'سبق أن أرسلت هذا الطلب. حدّث الصفحة وحاول مجددًا.';

  @override
  String get financeCopy145 => 'تعذر تحليل الرسالة. تحقق من النص وحاول مجددًا.';

  @override
  String get financeCopy146 => 'تمت إضافة المصروف';

  @override
  String get financeCopy147 => 'تمت إضافة الدخل';

  @override
  String get financeCopy148 => 'سجّلت التحويل';

  @override
  String get financeCopy149 => 'تعذر التراجع. حاول مجددًا.';

  @override
  String get financeCopy150 => 'محفظة جديدة';

  @override
  String get financeCopy151 => 'تعديل المحفظة';

  @override
  String get financeCopy152 => 'تعديل الرصيد';

  @override
  String get financeCopy153 => 'اسم المحفظة';

  @override
  String get financeCopy154 => 'أدخل اسم المحفظة';

  @override
  String get financeCopy155 => 'اجعل الاسم أقل من 80 حرفًا';

  @override
  String get financeCopy156 => 'نوع المحفظة';

  @override
  String get financeCopy157 => 'العملة';

  @override
  String get financeCopy158 => 'الرصيد الافتتاحي (اختياري)';

  @override
  String get financeCopy159 => 'أدخل مبلغًا صحيحًا مثل 2500 أو 2500.50';

  @override
  String get financeCopy160 => 'لا يمكن أن يكون الرصيد الافتتاحي سالبًا';

  @override
  String get financeCopy161 => 'الرصيد الفعلي';

  @override
  String get financeCopy162 => 'أدخل الرصيد الموجود فعليًا';

  @override
  String get financeCopy163 => 'ملاحظة التسوية (اختياري)';

  @override
  String get financeCopy164 => 'نضيف قيد تسوية ليطابق سجلك الواقع.';

  @override
  String get financeCopy165 => 'حفظ الرصيد';

  @override
  String get financeCopy166 => 'حدّثت الرصيد';

  @override
  String get financeCopy167 => 'حذف المحفظة';

  @override
  String get financeCopy168 => 'هل تريد حذف هذه المحفظة؟';

  @override
  String get financeCopy169 =>
      'تبقى العمليات في السجل لكن المحفظة تختفي من قائمتك.';

  @override
  String get financeCopy170 => 'هذه المحفظة عليها عمليات، لذلك لا يمكن حذفها.';

  @override
  String get financeCopy171 =>
      'لا يمكن تغيير العملة بعد وجود عمليات على المحفظة.';

  @override
  String get financeCopy172 => 'نقدية';

  @override
  String get financeCopy173 => 'حساب بنكي';

  @override
  String get financeCopy174 => 'محفظة إلكترونية';

  @override
  String get financeCopy175 => 'بطاقة ائتمان';

  @override
  String get financeCopy176 => 'استثمارات';

  @override
  String get financeCopy177 => 'أعمال';

  @override
  String get financeCopy178 =>
      'لم نتمكن من إضافة المحفظة. تحقق من الاسم ثم حاول مرة أخرى.';

  @override
  String get financeCopy179 => 'لم نتمكن من حفظ المحفظة. حاول مرة أخرى.';

  @override
  String get financeCopy180 => 'حذفت المحفظة';

  @override
  String financeCopy181(String current, String total) {
    return '$current من $total';
  }

  @override
  String get financeCopy182 => 'لا توجد عمليات بانتظار التصنيف';

  @override
  String get financeCopy183 => 'عندما تحتاج عملية إلى اختيار فئة ستظهر هنا.';

  @override
  String get financeCopy184 => 'افتح قسم المال';

  @override
  String get financeCopy185 => 'تعذر تحميل العملية';

  @override
  String get financeCopy186 =>
      'تُعرض عمليات محفوظة على جهازك — سنرسل تصنيفاتك عند عودة الاتصال';

  @override
  String get financeCopy187 => 'تقترح لايا';

  @override
  String get financeCopy188 => 'فئة الإنفاق';

  @override
  String get financeCopy189 => 'التاجر / الطرف';

  @override
  String get financeCopy190 => 'تأكيد';

  @override
  String get financeCopy191 => 'تخطي';

  @override
  String get financeCopy192 => 'اختر فئة لتصنيف العملية';

  @override
  String get financeCopy193 => 'شراء اندفاعي؟ خذ لحظة قبل التأكيد';

  @override
  String get financeCopy194 => 'أكّدت التصنيف';

  @override
  String get financeCopy195 =>
      'حفظت العملية على جهازك — سنرسلها عند عودة الاتصال';

  @override
  String get financeCopy196 => 'تعذر حفظ الفئة. حاول مجددًا.';

  @override
  String get financeCopy197 => 'أنجزت كل شيء';

  @override
  String get financeCopy198 => 'حسب الفئة';

  @override
  String get financeCopy199 => 'العودة إلى المال';

  @override
  String get financeCopy200 =>
      '1–5 لاختيار الفئة · زر الإدخال للتأكيد · مفتاح التخطي · مفتاح التراجع';

  @override
  String get financeCopy201 => 'تاجر غير معروف';

  @override
  String get financeCopy202 => 'إعداد التسجيل التلقائي عبر اختصارات iOS';

  @override
  String get financeCopy203 =>
      'اربط رسائل بنكك وتنبيهات إنستاباي وفودافون كاش بخطوات بسيطة.';

  @override
  String get financeCopy204 => 'الدفع عبر Apple';

  @override
  String get financeCopy205 => 'بنك مصر';

  @override
  String get financeCopy206 => 'بنك CIB';

  @override
  String get financeCopy207 => 'البنك الأهلي المصري';

  @override
  String get financeCopy208 => 'بنك الأهلي';

  @override
  String get financeCopy209 => 'إنستاباي';

  @override
  String get financeCopy210 => 'فودافون كاش';

  @override
  String get financeCopy211 => 'أتمتة شخصية للمدفوعات اللاتلامسية (NFC)';

  @override
  String get financeCopy212 => 'رسائل البنك النصية';

  @override
  String get financeCopy213 => 'رسائل البطاقة والحساب';

  @override
  String get financeCopy214 => 'إشعارات التحويلات';

  @override
  String get financeCopy215 => 'إشعارات محفظة فودافون كاش';

  @override
  String get financeCopy216 => 'العودة إلى المصادر';

  @override
  String get financeCopy217 => 'العودة إلى الأتمتة';

  @override
  String get financeCopy218 => 'الأتمتة';

  @override
  String get financeCopy219 => 'المعاينة';

  @override
  String financeCopy220(String step, String total, String label) {
    return 'الخطوة $step من $total: $label';
  }

  @override
  String get financeCopy221 => 'اختر المصدر';

  @override
  String get financeCopy222 => 'جارٍ تحميل تفاصيل القوالب…';

  @override
  String get financeCopy223 => 'تعذر تحديث تفاصيل القوالب';

  @override
  String get financeCopy224 =>
      'تُعرض تفاصيل القوالب المضمّنة. تحقق من اتصالك ثم أعد المحاولة.';

  @override
  String get financeCopy225 => 'خطوات الأتمتة الشخصية';

  @override
  String get financeCopy226 =>
      'افتح تطبيق الاختصارات ← تبويب الأتمتة ← أتمتة جديدة ← NFC.';

  @override
  String get financeCopy227 =>
      'اختر «التشغيل الفوري» وأوقف «السؤال قبل التشغيل».';

  @override
  String get financeCopy228 =>
      'أضف إجراء «تسجيل عملية المحفظة» (يسجّل عملية المحفظة).';

  @override
  String get financeCopy229 =>
      'ارجع إلى هنا واضغط «تحليل الرسالة» لمعاينة النتيجة.';

  @override
  String get financeCopy230 =>
      'افتح تطبيق الاختصارات ← تبويب الأتمتة ← أتمتة جديدة ← «عند استلام رسالة».';

  @override
  String get financeCopy231 =>
      'اضبط عامل التصفية على معرّف المرسل الخاص بهذه الجهة (يظهر في بطاقة المصدر).';

  @override
  String get financeCopy232 =>
      'أضف إجراء «تسجيل رسالة البنك» (يسجّل رسالة البنك) ثم اربط حقل «نص الرسالة» بنص الرسالة الواردة.';

  @override
  String get financeCopy233 => 'معرّفات المرسل';

  @override
  String get financeCopy234 =>
      'استخدمها في عامل تصفية المرسل ضمن أتمتة الرسائل.';

  @override
  String get financeCopy235 => 'كلمات الرسالة المفتاحية';

  @override
  String get financeCopy236 =>
      'لا يحتاج Apple إلى قالب. أنشئ أتمتة NFC ثم أضف إجراء تسجيل عملية المحفظة.';

  @override
  String get financeCopy237 => 'قالب الاختصار';

  @override
  String get financeCopy238 =>
      'القالب ملف إعدادات JSON يحتوي معرّفات مرسل هذه الجهة وكلماتها المفتاحية. شاركه إلى الملفات ليبقى مع ملاحظاتك أثناء إنشاء الأتمتة.';

  @override
  String get financeCopy239 => 'مشاركة القالب';

  @override
  String get financeCopy240 => 'جارٍ فتح قائمة المشاركة…';

  @override
  String financeCopy241(String name) {
    return 'فُتحت خيارات المشاركة لملف ⁨$name⁩';
  }

  @override
  String get financeCopy242 =>
      'تعذر فتح قائمة المشاركة على هذا الجهاز. جرّب مرة أخرى بعد تحديث التطبيق.';

  @override
  String get financeCopy243 => 'إعادة محاولة المشاركة';

  @override
  String get financeCopy244 => 'المتابعة إلى المعاينة';

  @override
  String get financeCopy245 => 'قبل أن تبدأ';

  @override
  String get financeCopy246 => 'iPhone عليه تطبيق الاختصارات';

  @override
  String get financeCopy247 =>
      'تنبيهات الرسائل النصية مفعّلة من البنك أو المحفظة';

  @override
  String get financeCopy248 => 'بضع دقائق لإنشاء أتمتة واحدة لكل مصدر';

  @override
  String get financeCopy249 => 'التسجيل التلقائي متاح على iPhone';

  @override
  String get financeCopy250 =>
      'يعتمد التسجيل التلقائي لرسائل البنك والمحافظ على اختصارات iOS، وهي متاحة على iPhone فقط. على هذا الجهاز، يمكنك إضافة المصروفات يدويًا من شاشة المال.';

  @override
  String get financeCopy251 => 'ما المتاح على هذا الجهاز';

  @override
  String get financeCopy252 =>
      'سجّل المصروفات والتحويلات يدويًا من شاشة المال، وستتزامن مع كل أجهزتك.';

  @override
  String get financeCopy253 => 'التسجيل التلقائي';

  @override
  String get financeCopy254 => 'فعّل التسجيل التلقائي عبر اختصارات iOS';

  @override
  String get financeCopy255 => 'متاح على iPhone — اضغط لمعرفة البديل';

  @override
  String get financeCopy256 => 'معاينة محلل الرسائل';

  @override
  String get financeCopy257 =>
      'الصق رسالة من البنك أو إنستاباي أو فودافون كاش (بالعربية أو الإنجليزية).';

  @override
  String get financeCopy258 => 'معاينة فقط — لا نضيف شيئًا إلى سجل عملياتك.';

  @override
  String get financeCopy259 => 'رسالة البنك أو المحفظة';

  @override
  String get financeCopy260 => 'مثال: خصمت بطاقتك 450 جنيهًا لدى مقهى الزمالك';

  @override
  String get financeCopy261 => 'تحليل الرسالة';

  @override
  String get financeCopy262 => 'جارٍ تحليل الرسالة…';

  @override
  String get financeCopy263 => 'أضف رسالة أولًا';

  @override
  String get financeCopy264 =>
      'الصق رسالة من البنك أو المحفظة ثم اضغط «تحليل الرسالة».';

  @override
  String get financeCopy265 => 'الجهة';

  @override
  String get financeCopy266 => 'الجهة المصرفية';

  @override
  String get financeCopy267 => 'المحفظة المتوقعة';

  @override
  String get financeCopy268 => 'غير محددة';

  @override
  String get financeCopy269 => 'التصنيف المتوقع';

  @override
  String get financeCopy270 => 'بحاجة إلى تصنيف';

  @override
  String get financeCopy271 => 'تعذر تحليل هذه الرسالة';

  @override
  String get financeCopy272 =>
      'تأكد أن الرسالة تحتوي على مبلغ وعملة وكلمة مثل «خصم» أو «تحويل»، ثم حاول مرة أخرى.';

  @override
  String get financeCopy273 => 'تعذر تحليل الرسالة الآن';

  @override
  String get financeCopy274 =>
      'لا يوجد اتصال بالإنترنت — حاول مرة أخرى عند عودة الاتصال.';

  @override
  String get futureSelfCopy1 => 'مستقبلك';

  @override
  String get futureSelfCopy2 => 'اسأل مرشدك';

  @override
  String get futureSelfCopy3 => 'بوصلتك';

  @override
  String get futureSelfCopy4 => 'الرؤية';

  @override
  String get futureSelfCopy5 => 'ما ترفض أن تصير إليه';

  @override
  String get futureSelfCopy6 => 'لم تكتب رؤيتك بعد — جملة واحدة تكفي.';

  @override
  String get futureSelfCopy7 => 'لم تحدد ما ترفض أن تصير إليه بعد.';

  @override
  String get futureSelfCopy8 => 'عبارات الهوية';

  @override
  String get futureSelfCopy9 => 'لم تضف عبارات هوية بعد.';

  @override
  String get futureSelfCopy10 => 'الموسم النشط';

  @override
  String get futureSelfCopy11 => 'تعديل';

  @override
  String get futureSelfCopy12 => 'شجرة الأهداف';

  @override
  String get futureSelfCopy13 =>
      'أضف هدفك الأول — ما المعركة الكبرى التي تعمل عليها هذا الموسم؟';

  @override
  String get futureSelfCopy14 => 'أضف هدفك الأول';

  @override
  String get futureSelfCopy15 => 'مرشدك';

  @override
  String get futureSelfCopy16 =>
      'اسأل مدرّبك عن أسبوعك، أو ابدأ بأحد الاقتراحات.';

  @override
  String get futureSelfCopy17 => 'اكتب رسالتك لمدرّبك…';

  @override
  String get futureSelfCopy18 => 'أرسل';

  @override
  String get futureSelfCopy19 => 'إيقاف';

  @override
  String get futureSelfCopy20 => 'أعد الصياغة';

  @override
  String get futureSelfCopy21 => 'حمّل الرسائل الأقدم';

  @override
  String get futureSelfCopy22 => 'المحادثات';

  @override
  String get futureSelfCopy23 => 'سجل المحادثات';

  @override
  String get futureSelfCopy24 => 'محادثة جديدة';

  @override
  String get futureSelfCopy25 => 'محادثة بلا عنوان';

  @override
  String get futureSelfCopy26 => 'لا محادثات محفوظة بعد.';

  @override
  String get futureSelfCopy27 => 'احذف المحادثة';

  @override
  String get futureSelfCopy28 => 'إغلاق';

  @override
  String get futureSelfCopy29 => 'يرد مرشدك الآن…';

  @override
  String get futureSelfCopy30 => 'يفكّر مرشدك الآن…';

  @override
  String get futureSelfCopy31 => 'أوقفت الرد. يمكنك إعادة توليده.';

  @override
  String futureSelfCopy32(String season) {
    return 'السياق · الموسم النشط: $season';
  }

  @override
  String get futureSelfCopy33 => 'المحادثة محفوظة';

  @override
  String get futureSelfCopy34 => 'جارٍ تحميل مستقبلك…';

  @override
  String get futureSelfCopy35 => 'مستقبلك يبدأ بجملة واحدة.';

  @override
  String get futureSelfCopy36 =>
      'اكتب رؤيتك وما ترفض أن تصير إليه، وستجمع أهدافك هنا.';

  @override
  String get futureSelfCopy37 => 'اكتب بوصلتك';

  @override
  String get futureSelfCopy38 => 'تحديث';

  @override
  String get futureSelfCopy39 =>
      'أنت غير متصل — نعرض بياناتك المحفوظة ونحاول الاتصال.';

  @override
  String get futureSelfCopy40 => 'تعذّر تحميل مستقبلك';

  @override
  String get futureSelfCopy41 =>
      'تعذّر تحميل بياناتك. تحقّق من اتصالك ثم أعد المحاولة.';

  @override
  String get futureSelfCopy42 =>
      'أنت غير متصل. تحقّق من اتصالك ثم أعد المحاولة.';

  @override
  String get futureSelfCopy43 =>
      'الخدمة غير متاحة مؤقتًا. أعد المحاولة بعد قليل.';

  @override
  String get futureSelfCopy44 => 'تعذّر الإرسال';

  @override
  String get futureSelfCopy45 => 'أنت غير متصل. أعد الاتصال ثم أرسل رسالتك.';

  @override
  String get futureSelfCopy46 =>
      'خدمة المرشد غير متاحة مؤقتًا. أعد المحاولة بعد قليل.';

  @override
  String get futureSelfCopy47 => 'تعذّر إرسال رسالتك. راجعها ثم أعد المحاولة.';

  @override
  String get futureSelfCopy48 =>
      'لم تعد هذه المحادثة متاحة. ابدأ محادثة جديدة.';

  @override
  String get futureSelfCopy49 =>
      'عذرًا، لم نتمكن من إرسال رسالتك. أعد المحاولة.';

  @override
  String get futureSelfCopy50 => 'وصلت إلى حد المرشد اليومي.';

  @override
  String futureSelfCopy51(String time) {
    return 'أعد المحاولة عند $time.';
  }

  @override
  String get futureSelfCopy52 => 'أعد المحاولة';

  @override
  String get futureSelfCopy53 => 'هل يستحق الشراء؟';

  @override
  String get futureSelfCopy54 => 'استكشف في المعرفة';

  @override
  String get futureSelfCopy55 => 'مجاني';

  @override
  String get futureSelfCopy56 => 'أفضل خيار مدفوع القيمة';

  @override
  String get futureSelfCopy57 => 'أثر الشراء على ميزانيتك';

  @override
  String get futureSelfCopy58 => 'مراجعة أسبوعك';

  @override
  String futureSelfCopy59(String dateLabel) {
    return 'أسبوع $dateLabel';
  }

  @override
  String get futureSelfCopy60 => 'اسأل عن هذه المراجعة';

  @override
  String get futureSelfCopy61 => 'مقترح من المشرف';

  @override
  String get futureSelfCopy62 => 'لن يُضاف شيء إلى تقويمك قبل موافقتك.';

  @override
  String get futureSelfCopy63 => 'تمت الموافقة';

  @override
  String get futureSelfCopy64 => 'تجاهلت';

  @override
  String get futureSelfCopy65 => 'غيّرت الوقت';

  @override
  String get futureSelfCopy66 => 'انتهت الصلاحية';

  @override
  String get futureSelfCopy67 => 'بانتظار موافقتك';

  @override
  String get futureSelfCopy68 => 'طلب موافقة على أداة MCP';

  @override
  String get futureSelfCopy69 => 'للقراءة فقط';

  @override
  String get futureSelfCopy70 => 'الخادم';

  @override
  String get futureSelfCopy71 => 'الأداة';

  @override
  String get futureSelfCopy72 => 'المدخلات (JSON)';

  @override
  String get futureSelfCopy73 =>
      'سينفّذ هذا الإجراء كتابةً في الخارج — راجع التفاصيل ثم وافق أو ارفض.';

  @override
  String get futureSelfCopy74 => 'أداة للقراءة فقط — لا تُجري أي تغييرات.';

  @override
  String get futureSelfCopy75 => 'تمت الموافقة.';

  @override
  String get futureSelfCopy76 => 'رفضت الطلب. لم أنفّذ شيئًا.';

  @override
  String get futureSelfCopy77 =>
      'انتهت صلاحية هذا الطلب. اطلبه من مرشدك مرة أخرى.';

  @override
  String get futureSelfCopy78 => 'تأكيد';

  @override
  String get futureSelfCopy79 => 'رفض';

  @override
  String get futureSelfCopy80 => 'تعذّر تنفيذ الإجراء. أعد المحاولة.';

  @override
  String get futureSelfCopy81 => 'شغّل مراجعة الأسبوع';

  @override
  String get futureSelfCopy82 => 'نجهّز مراجعة أسبوعك…';

  @override
  String get futureSelfCopy83 => 'مراجعة أسبوعك جاهزة.';

  @override
  String get futureSelfCopy84 => 'مراجعة أسبوعك في الانتظار.';

  @override
  String futureSelfCopy85(String percent) {
    return 'حصة المرشد ممتلئة الآن (استُخدم $percent٪).';
  }

  @override
  String get futureSelfCopy86 =>
      'تعذّر تشغيل مراجعة الأسبوع الآن. أعد المحاولة.';

  @override
  String futureSelfCopy87(String remaining, String limit) {
    return 'حصة المرشد · بقي $remaining من $limit اليوم';
  }

  @override
  String futureSelfCopy88(String percent) {
    return 'حصة المرشد · استُخدم $percent٪ اليوم';
  }

  @override
  String futureSelfCopy89(String time) {
    return 'يتجدد عند $time';
  }

  @override
  String get futureSelfCopy90 => 'عدّل بوصلتك';

  @override
  String get futureSelfCopy91 => 'عدّل شجرة الأهداف';

  @override
  String get futureSelfCopy92 => 'ما الذي ترفض أن تصير إليه؟';

  @override
  String futureSelfCopy93(String pillarLabel) {
    return 'الرؤية · $pillarLabel';
  }

  @override
  String get futureSelfCopy94 => 'سطر لكل عبارة — «أنا …»';

  @override
  String get futureSelfCopy95 => 'مثال: موسم إطلاق العمل';

  @override
  String get futureSelfCopy96 => 'احفظ';

  @override
  String get futureSelfCopy97 => 'جارٍ الحفظ…';

  @override
  String get futureSelfCopy98 => 'إلغاء';

  @override
  String get futureSelfCopy99 =>
      'أضف رؤية أو ما ترفض أن تصير إليه أو عبارة هوية واحدة على الأقل.';

  @override
  String get futureSelfCopy100 => 'أضف من معركة كبرى إلى ثلاث معارك.';

  @override
  String get futureSelfCopy101 => 'اكتب عنوانًا لكل هدف.';

  @override
  String get futureSelfCopy102 => 'المعركة الكبرى';

  @override
  String get futureSelfCopy103 => 'الرافعة اليومية';

  @override
  String get futureSelfCopy104 => 'أضف معركة كبرى';

  @override
  String get futureSelfCopy105 => 'أضف رافعة يومية';

  @override
  String get futureSelfCopy106 => 'احذف';

  @override
  String get futureSelfCopy107 => 'عنوان الهدف';

  @override
  String get futureSelfCopy108 => 'تدعم';

  @override
  String get futureSelfCopy109 => 'أنت غير متصل. أعد الاتصال ثم احفظ.';

  @override
  String get futureSelfCopy110 =>
      'الحفظ غير متاح مؤقتًا. أعد المحاولة بعد قليل.';

  @override
  String get futureSelfCopy111 =>
      'لم تُقبل بعض الحقول. راجعها ثم أعد المحاولة.';

  @override
  String get futureSelfCopy112 => 'لم تُحفظ تغييراتك. أعد المحاولة.';

  @override
  String get futureSelfCopy113 => 'بطاقة غير معروفة';

  @override
  String get futureSelfCopy114 => 'الدين';

  @override
  String get futureSelfCopy115 => 'الأعمال';

  @override
  String get futureSelfCopy116 => 'المسار المهني';

  @override
  String get futureSelfCopy117 => 'الصحة';

  @override
  String get futureSelfCopy118 => 'المال';

  @override
  String get futureSelfCopy119 => 'العائلة';

  @override
  String get futureSelfCopy120 => 'المعرفة والنمو';

  @override
  String get futureSelfCopy121 => 'أخرى';

  @override
  String get knowledgeCopy1 => 'مكتبة المعرفة';

  @override
  String get knowledgeCopy2 => 'مكتبتي';

  @override
  String get knowledgeCopy3 => 'اشتراكاتي';

  @override
  String get knowledgeCopy4 => 'قبل أن تشتري';

  @override
  String get knowledgeCopy5 => 'تحديث';

  @override
  String get knowledgeCopy6 => 'ابحث وقارن';

  @override
  String get knowledgeCopy7 => 'جارٍ تحميل مكتبتك…';

  @override
  String get knowledgeCopy8 =>
      'أنت غير متصل — نعرض مكتبتك المحفوظة، وستتحدّث عند عودة الاتصال.';

  @override
  String get knowledgeCopy9 => 'تعذّر تحميل مكتبتك';

  @override
  String get knowledgeCopy10 => 'تحقّق من اتصالك ثم أعد المحاولة.';

  @override
  String get knowledgeCopy11 => 'أعد المحاولة';

  @override
  String get knowledgeCopy12 => 'إلغاء';

  @override
  String get knowledgeCopy13 => 'إغلاق';

  @override
  String get knowledgeCopy14 => 'تراجع';

  @override
  String get knowledgeCopy15 => 'أضف كتابًا أو دورة';

  @override
  String get knowledgeCopy16 => 'ابدأ مكتبتك';

  @override
  String get knowledgeCopy17 =>
      'أضف ما تملكه من كتب ودورات ومهارات، وسنرتّبها حسب أولويات موسمك الحالي.';

  @override
  String get knowledgeCopy18 => 'كتاب';

  @override
  String get knowledgeCopy19 => 'دورة';

  @override
  String get knowledgeCopy20 => 'قائمة تشغيل';

  @override
  String get knowledgeCopy21 => 'مقال';

  @override
  String get knowledgeCopy22 => 'مهارة';

  @override
  String knowledgeCopy23(String pct) {
    return 'التقدّم: $pct';
  }

  @override
  String knowledgeCopy24(String pct) {
    return 'ملاءمة هدفك: $pct';
  }

  @override
  String get knowledgeCopy25 => 'لم نحسب مدى ملاءمتها بعد';

  @override
  String get knowledgeCopy26 => 'حوّلها إلى خطوة عملية';

  @override
  String get knowledgeCopy27 => 'أضفناها كتجربة لـ7 أيام';

  @override
  String get knowledgeCopy28 => 'أضفناها كعادة يومية صغيرة';

  @override
  String get knowledgeCopy29 => 'أضفناها كمهمة في ClickUp';

  @override
  String get knowledgeCopy30 => 'حوّلت';

  @override
  String get knowledgeCopy31 => 'ابحث في مكتبتك';

  @override
  String get knowledgeCopy32 => 'مسح البحث';

  @override
  String get knowledgeCopy33 => 'الكل';

  @override
  String get knowledgeCopy34 => 'تصفية حسب النوع';

  @override
  String get knowledgeCopy35 => 'ترتيب';

  @override
  String get knowledgeCopy36 => 'ملاءمة الهدف';

  @override
  String get knowledgeCopy37 => 'التقدّم';

  @override
  String get knowledgeCopy38 => 'آخر تحديث';

  @override
  String get knowledgeCopy39 => 'العنوان (أ–ي)';

  @override
  String get knowledgeCopy40 => 'لا نتائج في مكتبتك';

  @override
  String get knowledgeCopy41 => 'جرّب بحثًا مختلفًا أو امسح عوامل التصفية.';

  @override
  String get knowledgeCopy42 => 'مسح عوامل التصفية';

  @override
  String get knowledgeCopy43 => 'اعرض التفاصيل';

  @override
  String get knowledgeCopy44 => 'التفاصيل';

  @override
  String get knowledgeCopy45 => 'تعديل';

  @override
  String get knowledgeCopy46 => 'حذف';

  @override
  String get knowledgeCopy47 => 'المزيد من الإجراءات';

  @override
  String get knowledgeCopy48 => 'أنقص التقدّم';

  @override
  String get knowledgeCopy49 => 'زد التقدّم';

  @override
  String get knowledgeCopy50 => 'عذرًا، تعذّر تحديث التقدّم. حاول مرة أخرى.';

  @override
  String knowledgeCopy51(String title) {
    return 'حذف «$title»؟';
  }

  @override
  String get knowledgeCopy52 =>
      'سنزيلها من مكتبتك، ويمكنك التراجع فورًا بعد الحذف.';

  @override
  String get knowledgeCopy53 => 'أزلناها من مكتبتك.';

  @override
  String get knowledgeCopy54 => 'عذرًا، تعذّر الحذف. حاول مرة أخرى.';

  @override
  String get knowledgeCopy55 => 'عذرًا، تعذّر التراجع. حاول مرة أخرى.';

  @override
  String get knowledgeCopy56 => 'عدّل المادة';

  @override
  String get knowledgeCopy57 => 'احفظ التعديلات';

  @override
  String get knowledgeCopy58 => 'حفظت.';

  @override
  String get knowledgeCopy59 => 'عذرًا، تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String get knowledgeCopy60 => 'ملاحظات';

  @override
  String get knowledgeCopy61 => 'لا ملاحظات بعد. أضف أول فكرة تريد تذكّرها.';

  @override
  String get knowledgeCopy62 => 'أضف ملاحظة…';

  @override
  String get knowledgeCopy63 => 'احفظ الملاحظة';

  @override
  String get knowledgeCopy64 => 'تمت إضافة الملاحظة.';

  @override
  String get knowledgeCopy65 => 'عذرًا، تعذّرت إضافة الملاحظة. حاول مرة أخرى.';

  @override
  String get knowledgeCopy66 => 'تعذّر تحميل الملاحظات.';

  @override
  String get knowledgeCopy67 => 'التجارب';

  @override
  String knowledgeCopy68(String itemTitle) {
    return 'اختر كيف تريد أن تتحوّل «$itemTitle» إلى خطوة عملية.';
  }

  @override
  String get knowledgeCopy69 => 'تجربة 7 أيام';

  @override
  String get knowledgeCopy70 => 'عادة يومية صغيرة';

  @override
  String get knowledgeCopy71 => 'مهمة ClickUp';

  @override
  String get knowledgeCopy72 => 'نتتبّعها كتجربة لمدة 7 أيام.';

  @override
  String get knowledgeCopy73 => 'عادة يومية صغيرة في الصحة والعادات.';

  @override
  String get knowledgeCopy74 => 'مهمة في قائمة ClickUp الخاصة بك.';

  @override
  String get knowledgeCopy75 => 'عنوان الخطوة';

  @override
  String get knowledgeCopy76 => 'ما الذي ستفعله؟';

  @override
  String get knowledgeCopy77 => 'أضف عنوانًا قصيرًا للخطوة.';

  @override
  String get knowledgeCopy78 => 'تفاصيل إضافية (اختياري)';

  @override
  String get knowledgeCopy79 => 'حوّلها';

  @override
  String get knowledgeCopy80 =>
      'عذرًا، تعذّر تحويلها. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get knowledgeCopy81 => 'أضف إلى مكتبتك';

  @override
  String get knowledgeCopy82 => 'رقم ISBN';

  @override
  String get knowledgeCopy83 => 'رابط';

  @override
  String get knowledgeCopy84 => 'يدوي';

  @override
  String get knowledgeCopy85 => 'ISBN (اكتبه أو امسح الباركود)';

  @override
  String get knowledgeCopy86 => 'امسح الباركود';

  @override
  String get knowledgeCopy87 =>
      'تعذّرت قراءة الباركود. أعد المحاولة أو أدخل الرقم يدويًا.';

  @override
  String get knowledgeCopy88 => 'الرابط (مثال: عنوان صفحة الويب)';

  @override
  String get knowledgeCopy89 => 'العنوان';

  @override
  String get knowledgeCopy90 => 'العنوان (مطلوب)';

  @override
  String get knowledgeCopy91 => 'المؤلف (اختياري)';

  @override
  String get knowledgeCopy92 => 'المؤلف';

  @override
  String get knowledgeCopy93 => 'الرابط';

  @override
  String get knowledgeCopy94 => 'الموضوعات (اختياري)';

  @override
  String get knowledgeCopy95 => 'النوع';

  @override
  String get knowledgeCopy96 => 'الموضوعات، مفصولة بفواصل (اختياري)';

  @override
  String get knowledgeCopy97 => 'أضف إلى المكتبة';

  @override
  String get knowledgeCopy98 =>
      'عذرًا، تعذّرت الإضافة. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get knowledgeCopy99 => 'أضف عنوانًا لتجده لاحقًا.';

  @override
  String get knowledgeCopy100 =>
      'لم نضف الدورات المشمولة بعد — جارٍ البحث عنها';

  @override
  String get knowledgeCopy101 => 'نجهّز قائمة الدورات المشمولة…';

  @override
  String get knowledgeCopy102 => 'تعذّر تحميل الدورات المشمولة.';

  @override
  String get knowledgeCopy103 => 'لم نعثر على دورات مشمولة لهذا الاشتراك.';

  @override
  String get knowledgeCopy104 => 'الدورات المشمولة';

  @override
  String knowledgeCopy105(String countText) {
    return 'الدورات المشمولة ($countText)';
  }

  @override
  String knowledgeCopy106(String minutesText) {
    return 'استخدمته $minutesText خلال آخر 30 يومًا';
  }

  @override
  String knowledgeCopy107(String pct) {
    return 'نسبة الاستخدام خلال 30 يومًا: $pct';
  }

  @override
  String knowledgeCopy108(String valueText) {
    return 'يتجدّد في $valueText';
  }

  @override
  String get knowledgeCopy109 => 'تاريخ التجديد غير معروف';

  @override
  String get knowledgeCopy110 => 'أسبوعي';

  @override
  String get knowledgeCopy111 => 'شهري';

  @override
  String get knowledgeCopy112 => 'ربع سنوي';

  @override
  String get knowledgeCopy113 => 'سنوي';

  @override
  String get knowledgeCopy114 => 'أسبوعيًا';

  @override
  String get knowledgeCopy115 => 'شهريًا';

  @override
  String get knowledgeCopy116 => 'سنويًا';

  @override
  String get knowledgeCopy117 => 'ستظهر اشتراكاتك هنا';

  @override
  String get knowledgeCopy118 =>
      'نكتشفها من معاملاتك المالية تلقائيًا، أو سجّلها يدويًا الآن.';

  @override
  String get knowledgeCopy119 => 'سجّل اشتراكًا';

  @override
  String get knowledgeCopy120 => 'عدّل الاشتراك';

  @override
  String get knowledgeCopy121 => 'المنصة';

  @override
  String get knowledgeCopy122 => 'اسم المنصة (مثل Coursera)';

  @override
  String get knowledgeCopy123 => 'التكلفة';

  @override
  String get knowledgeCopy124 => 'العملة';

  @override
  String get knowledgeCopy125 => 'معدّل الفوترة';

  @override
  String get knowledgeCopy126 => 'التكلفة (مثال: 299.00)';

  @override
  String get knowledgeCopy127 => 'العملة (مثل جنيه مصري EGP)';

  @override
  String get knowledgeCopy128 => 'تاريخ التجديد القادم (اختياري)';

  @override
  String get knowledgeCopy129 => 'اختر التاريخ';

  @override
  String get knowledgeCopy130 => 'مسح التاريخ';

  @override
  String get knowledgeCopy131 => 'سجّل الاشتراك';

  @override
  String get knowledgeCopy132 => 'أضف اسم المنصة.';

  @override
  String get knowledgeCopy133 => 'أدخل تكلفة صحيحة (مثال: 299.00).';

  @override
  String get knowledgeCopy134 =>
      'عذرًا، تعذّر تسجيل الاشتراك. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get knowledgeCopy135 => 'سجّله كملغى';

  @override
  String knowledgeCopy136(String platform) {
    return 'هل تريد وسم اشتراك $platform كملغى؟';
  }

  @override
  String get knowledgeCopy137 =>
      'هذا يحدّث مكتبتك فقط بعد أن تلغي الاشتراك مع المنصة نفسها.';

  @override
  String get knowledgeCopy138 => 'وسمه كملغى';

  @override
  String get knowledgeCopy139 => 'عذرًا، تعذّر حفظ الاشتراك. حاول مرة أخرى.';

  @override
  String get knowledgeCopy140 => 'حدّثت الاشتراك.';

  @override
  String get knowledgeCopy141 => 'ملغى';

  @override
  String get knowledgeCopy142 => 'مزامنة من المالية';

  @override
  String get knowledgeCopy143 => 'جارٍ المزامنة…';

  @override
  String knowledgeCopy144(String detected, String created) {
    return 'راجعنا معاملاتك المالية: $detected مرصودة، و$created جديدة.';
  }

  @override
  String get knowledgeCopy145 =>
      'عذرًا، تعذّرت المزامنة مع المالية. حاول مرة أخرى.';

  @override
  String knowledgeCopy146(String date) {
    return 'آخر مزامنة: $date';
  }

  @override
  String get knowledgeCopy147 => 'تمت إضافة الدورة إلى مكتبتك.';

  @override
  String get knowledgeCopy148 => 'عذرًا، تعذّرت إضافة الدورة. حاول مرة أخرى.';

  @override
  String knowledgeCopy149(String minutesText) {
    return '$minutesText دقيقة';
  }

  @override
  String knowledgeCopy150(String minutesText) {
    return 'استخدمته $minutesText خلال آخر 30 يومًا.';
  }

  @override
  String get knowledgeCopy151 => 'أضف أول دورة مشمولة إلى مكتبتك';

  @override
  String knowledgeCopy152(String valueText) {
    return 'إلغاء الاشتراك يوفّر لك $valueText سنويًا.';
  }

  @override
  String get knowledgeCopy153 => 'كيف تلغي الاشتراك';

  @override
  String get knowledgeCopy154 => 'عذرًا، تعذّرت إضافة الدورة. حاول مرة أخرى.';

  @override
  String get knowledgeCopy155 => 'تمت إضافة الدورة إلى مكتبتك.';

  @override
  String knowledgeCopy156(String platform) {
    return 'كيف تلغي اشتراك $platform';
  }

  @override
  String knowledgeCopy157(String platform, String valueText) {
    return 'لإلغاء الاشتراك، افتح تطبيق $platform أو موقعه الإلكتروني. إلغاؤه يوفّر لك $valueText سنويًا.';
  }

  @override
  String get knowledgeCopy158 =>
      'ما الذي تريد تعلّمه أو شراءه؟ نبحث أولًا فيما تملكه وما تشترك فيه بالفعل.';

  @override
  String get knowledgeCopy159 =>
      'نبدأ بمكتبتك، ثم اشتراكاتك، ثم الخيارات المجانية على الويب، ولا نقترح خيارًا مدفوعًا إلا في النهاية.';

  @override
  String get knowledgeCopy160 => 'مثال: الإقناع، التسعير، الشطرنج';

  @override
  String get knowledgeCopy161 => 'ابحث';

  @override
  String get knowledgeCopy162 => 'نبحث في مكتبتك واشتراكاتك وخيارات الويب…';

  @override
  String get knowledgeCopy163 => 'جرّب';

  @override
  String get knowledgeCopy164 => 'تعذّر إكمال البحث';

  @override
  String get knowledgeCopy165 => 'البحث غير متاح حاليًا.';

  @override
  String get knowledgeCopy166 => 'أنت غير متصل.';

  @override
  String get knowledgeCopy167 => 'وصلت إلى حدّ البحث اليومي.';

  @override
  String get knowledgeCopy168 => 'عبارة البحث طويلة جدًا.';

  @override
  String get knowledgeCopy169 =>
      'خدمة البحث على الويب متعطّلة مؤقتًا. مكتبتك واشتراكاتك تعملان كالمعتاد — حاول لاحقًا.';

  @override
  String get knowledgeCopy170 => 'اتصل بالإنترنت ثم أعد البحث.';

  @override
  String get knowledgeCopy171 => 'حاول غدًا، أو تصفّح مكتبتك مباشرة.';

  @override
  String get knowledgeCopy172 => 'اختصره إلى 200 حرف أو أقل.';

  @override
  String knowledgeCopy173(String query) {
    return 'لم نعثر على نتيجة لـ«$query» بعد.';
  }

  @override
  String get knowledgeCopy174 => 'جرّب موضوعًا أوسع مثل «التسعير».';

  @override
  String get knowledgeCopy175 =>
      'نتائج الويب محدودة حاليًا — نعرض ما تمكّنا من التحقق منه.';

  @override
  String get knowledgeCopy176 => 'أفضل طريق متاح لك';

  @override
  String get knowledgeCopy177 => 'ما تملكه بالفعل';

  @override
  String get knowledgeCopy178 => 'ضمن اشتراكاتك';

  @override
  String get knowledgeCopy179 => 'أفضل بديل مجاني';

  @override
  String get knowledgeCopy180 => 'أفضل خيار مدفوع القيمة';

  @override
  String get knowledgeCopy181 => 'جاهز';

  @override
  String knowledgeCopy182(String valueText) {
    return 'ابدأ هنا — $valueText';
  }

  @override
  String get knowledgeCopy183 => 'في مكتبتك';

  @override
  String get knowledgeCopy184 => 'ضمن اشتراكاتك';

  @override
  String get knowledgeCopy185 => 'أفضل بديل مجاني';

  @override
  String get knowledgeCopy186 => 'أفضل خيار مدفوع';

  @override
  String knowledgeCopy187(String provider, String valueText) {
    return 'متاح ضمن اشتراكك في $provider (تدفع بالفعل $valueText)';
  }

  @override
  String knowledgeCopy188(String price) {
    return 'السعر: $price';
  }

  @override
  String knowledgeCopy189(String valueText) {
    return 'المتبقي من ميزانية التطوير الذاتي: $valueText';
  }

  @override
  String get knowledgeCopy190 => 'ضمن ميزانية هذا الشهر';

  @override
  String get knowledgeCopy191 => 'سيتجاوز هذا ميزانية هذا الشهر';

  @override
  String get knowledgeCopy192 =>
      'لا حاجة للشراء — مكتبتك واشتراكاتك تغطي هذا بالفعل.';

  @override
  String get knowledgeCopy193 => 'انسخ الرابط';

  @override
  String get knowledgeCopy194 => 'نسخت الرابط.';

  @override
  String get knowledgeCopy195 => 'أضف إلى مكتبتك';

  @override
  String get knowledgeCopy196 =>
      'عذرًا، تعذّرت الإضافة إلى مكتبتك. حاول مرة أخرى.';

  @override
  String get knowledgeCopy197 => 'تمت إضافة المادة إلى مكتبتك.';

  @override
  String get knowledgeCopy198 => 'لا يوجد رابط متاح';

  @override
  String get memoryInspectorCopy1 => 'الذاكرة';

  @override
  String get memoryInspectorCopy2 =>
      'راجع ما تتذكّره لايا، وثبّته أو عدّله أو احذفه.';

  @override
  String get memoryInspectorCopy3 => 'جارٍ تحميل ذاكرتك…';

  @override
  String get memoryInspectorCopy4 => 'جارٍ التحديث…';

  @override
  String get memoryInspectorCopy5 => 'ابحث في ذاكرتك';

  @override
  String get memoryInspectorCopy6 => 'امسح البحث';

  @override
  String get memoryInspectorCopy7 => 'الحالية';

  @override
  String get memoryInspectorCopy8 => 'التاريخية';

  @override
  String get memoryInspectorCopy9 => 'الكل';

  @override
  String get memoryInspectorCopy10 => 'الدين';

  @override
  String get memoryInspectorCopy11 => 'الأعمال';

  @override
  String get memoryInspectorCopy12 => 'المسار المهني';

  @override
  String get memoryInspectorCopy13 => 'الصحة';

  @override
  String get memoryInspectorCopy14 => 'المالية';

  @override
  String get memoryInspectorCopy15 => 'العائلة';

  @override
  String get memoryInspectorCopy16 => 'النمو';

  @override
  String get memoryInspectorCopy17 => 'لا ذكريات بعد.';

  @override
  String get memoryInspectorCopy18 =>
      'تتذكّر لايا الحقائق أثناء استخدامك LifeOS، وستظهر هنا.';

  @override
  String get memoryInspectorCopy19 => 'حدّث الصفحة';

  @override
  String memoryInspectorCopy20(String valueText) {
    return 'لا نتائج لـ «$valueText».';
  }

  @override
  String get memoryInspectorCopy21 => 'جرّب تغيير المحور أو استخدم كلمة أقصر.';

  @override
  String get memoryInspectorCopy22 =>
      'أنت غير متصل — نعرض ذاكرتك المحفوظة، وستتزامن عند عودة الاتصال.';

  @override
  String get memoryInspectorCopy23 => 'تعذّر تحميل ذاكرتك.';

  @override
  String get memoryInspectorCopy24 => 'تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get memoryInspectorCopy25 => 'أعد المحاولة';

  @override
  String get memoryInspectorCopy26 => 'تعذّر إكمال الإجراء.';

  @override
  String get memoryInspectorCopy27 => 'ثبّت';

  @override
  String get memoryInspectorCopy28 => 'أزل التثبيت';

  @override
  String get memoryInspectorCopy29 => 'مثبّتة';

  @override
  String get memoryInspectorCopy30 => 'عدّل';

  @override
  String get memoryInspectorCopy31 => 'احذف';

  @override
  String get memoryInspectorCopy32 => 'محادثة';

  @override
  String get memoryInspectorCopy33 => 'ميكروفون الغرفة';

  @override
  String get memoryInspectorCopy34 => 'مكالمة';

  @override
  String get memoryInspectorCopy35 => 'نظارة ذكية';

  @override
  String get memoryInspectorCopy36 => 'أداة MCP';

  @override
  String get memoryInspectorCopy37 => 'بيانات الاستخدام';

  @override
  String memoryInspectorCopy38(String percent) {
    return 'الأهمية $percent٪';
  }

  @override
  String memoryInspectorCopy39(String start) {
    return 'منذ $start';
  }

  @override
  String memoryInspectorCopy40(String start, String valueText) {
    return 'صالحة من $start إلى $valueText';
  }

  @override
  String get memoryInspectorCopy41 => 'مستبدلة';

  @override
  String memoryInspectorCopy42(String successor) {
    return 'مستبدلة بحقيقة أحدث: $successor';
  }

  @override
  String get memoryInspectorCopy43 => 'مستبدلة بحقيقة أحدث';

  @override
  String memoryInspectorCopy44(String used, String limit) {
    return 'الذاكرة الأساسية $used / $limit رمز';
  }

  @override
  String memoryInspectorCopy45(String used) {
    return 'الذاكرة الأساسية $used رمز';
  }

  @override
  String get memoryInspectorCopy46 => 'الذاكرة الأساسية ممتلئة';

  @override
  String get memoryInspectorCopy47 => 'عدّل الذاكرة';

  @override
  String get memoryInspectorCopy48 => 'الحقيقة';

  @override
  String get memoryInspectorCopy49 => 'المحور';

  @override
  String get memoryInspectorCopy50 => 'بلا محور';

  @override
  String get memoryInspectorCopy51 => 'درجة الأهمية (0–100٪)';

  @override
  String get memoryInspectorCopy52 => 'احفظ';

  @override
  String get memoryInspectorCopy53 => 'إلغاء';

  @override
  String get memoryInspectorCopy54 => 'إغلاق';

  @override
  String get memoryInspectorCopy55 => 'أدخل درجة أهمية بين ٠ و١٠٠٪.';

  @override
  String get memoryInspectorCopy56 => 'اكتب الحقيقة أولاً.';

  @override
  String get memoryInspectorCopy57 => 'هل تريد نسيان هذه الذاكرة؟';

  @override
  String get memoryInspectorCopy58 =>
      'سنحذف هذه الحقيقة نهائيًا، ولا يمكن التراجع.';

  @override
  String get memoryInspectorCopy59 => 'انسَ الذاكرة';

  @override
  String get memoryInspectorCopy60 =>
      'ذاكرتك الأساسية المثبّتة ممتلئة (800 رمز). أزل تثبيت حقيقة أولاً.';

  @override
  String get memoryInspectorCopy61 => 'تعذّر تحديث التثبيت. حاول مرة أخرى.';

  @override
  String get memoryInspectorCopy62 => 'تعذّر حذف الذاكرة. حاول مرة أخرى.';

  @override
  String get memoryInspectorCopy63 => 'تعذّر حفظ التعديل. حاول مرة أخرى.';

  @override
  String get memoryInspectorCopy64 => 'نسيت هذه الذاكرة';

  @override
  String get memoryInspectorCopy65 => 'تراجع';

  @override
  String get memoryInspectorCopy66 => 'تمت استعادة الذاكرة';

  @override
  String get memoryInspectorCopy67 => 'تعذّر استعادة الذاكرة.';

  @override
  String get memoryInspectorCopy68 => 'حدّثت التثبيت';

  @override
  String get memoryInspectorCopy69 => 'حفظت التغييرات';

  @override
  String get memoryInspectorCopy70 => 'تفاصيل الحقيقة';

  @override
  String get memoryInspectorCopy71 =>
      'اختر حقيقة لعرض مصدرها وسجلها وإجراءاتها.';

  @override
  String get memoryInspectorCopy72 => 'المصدر';

  @override
  String get memoryInspectorCopy73 => 'مقتطف';

  @override
  String get memoryInspectorCopy74 => 'من';

  @override
  String get memoryInspectorCopy75 => 'سُجّلت على';

  @override
  String get memoryInspectorCopy76 => 'مع';

  @override
  String get memoryInspectorCopy77 => 'السجل';

  @override
  String get memoryInspectorCopy78 => 'لا توجد نسخة أقدم من هذه الحقيقة.';

  @override
  String get memoryInspectorCopy79 => 'السجل غير متاح حاليًا.';

  @override
  String get memoryInspectorCopy80 => 'تستبدل';

  @override
  String get memoryInspectorCopy81 => 'استُبدلت بـ';

  @override
  String get memoryInspectorCopy82 => 'حالية';

  @override
  String get memoryInspectorCopy83 => 'تاريخية';

  @override
  String get memoryInspectorCopy84 => 'نسخة';

  @override
  String get memoryInspectorCopy85 => 'حقيقة أحدث';

  @override
  String memoryInspectorCopy86(String shown, String total) {
    return 'عرض $shown من $total';
  }

  @override
  String get memoryInspectorCopy87 => 'حمّل المزيد';

  @override
  String get memoryInspectorCopy88 => 'جارٍ تحميل المزيد…';

  @override
  String get memoryInspectorCopy89 =>
      'تعذّر تحميل المزيد من الحقائق. حاول مرة أخرى.';

  @override
  String get memoryInspectorCopy90 => 'تحديد';

  @override
  String get memoryInspectorCopy91 => 'تم';

  @override
  String memoryInspectorCopy92(String countText) {
    return 'حدّدت $countText';
  }

  @override
  String get memoryInspectorCopy93 => 'ثبّت المحدد';

  @override
  String get memoryInspectorCopy94 => 'أزل تثبيت المحدد';

  @override
  String get memoryInspectorCopy95 => 'احذف المحدد';

  @override
  String get memoryInspectorCopy96 => 'هل تريد نسيان الذكريات المحددة؟';

  @override
  String memoryInspectorCopy97(String countText) {
    return 'سنحذف $countText حقائق نهائيًا، ولا يمكن التراجع.';
  }

  @override
  String memoryInspectorCopy98(String countText) {
    return 'حدّثت $countText من الحقائق';
  }

  @override
  String get memoryInspectorCopy99 => 'تعذّر إكمال الإجراء الجماعي.';

  @override
  String get memoryInspectorCopy100 => 'امسح';

  @override
  String get memoryInspectorCopy101 => 'تحقّق من الحقول وحاول مرة أخرى.';

  @override
  String get memoryInspectorCopy102 => 'لم تعد هذه الحقيقة موجودة.';

  @override
  String get memoryInspectorCopy103 => 'نص الحقيقة طويل جدًا.';

  @override
  String get horizonCopy1 => 'الأفق';

  @override
  String get horizonCopy2 => 'اليوم';

  @override
  String get horizonCopy3 => 'حدّث';

  @override
  String get horizonCopy4 => 'أعد المحاولة';

  @override
  String get horizonCopy5 => 'متصل';

  @override
  String get horizonCopy6 => 'غير متصل';

  @override
  String get horizonCopy7 => 'جارٍ التحقق…';

  @override
  String get horizonCopy8 => 'أعد الربط';

  @override
  String get horizonCopy9 => 'أدر التقاويم';

  @override
  String get horizonCopy10 => 'التقاويم والاتصالات';

  @override
  String get horizonCopy11 => 'ابدأ من أفق اليوم';

  @override
  String get horizonCopy12 =>
      'اربط تقويم Google لعرض مواعيدك المشغولة ومواقيت الصلاة وإنجاز اليوم في خط زمني واحد.';

  @override
  String get horizonCopy13 =>
      'اربط تقويم Google أو اسمح لتقويم Apple لعرض مواعيدك المشغولة ومواقيت الصلاة وإنجاز اليوم في خط زمني واحد.';

  @override
  String get horizonCopy14 => 'اربط تقويمًا';

  @override
  String get horizonCopy15 => 'يومك خالٍ من المواعيد';

  @override
  String get horizonCopy16 =>
      'لا مواعيد مجدولة اليوم. تبقى مواقيت الصلاة وإنجاز اليوم أساس يومك.';

  @override
  String get horizonCopy17 => 'تعذّر تحميل الأفق';

  @override
  String get horizonCopy18 =>
      'تعذّر تحميل بيانات الأفق الآن. تحقق من اتصالك ثم أعد المحاولة.';

  @override
  String get horizonCopy19 => 'غير متصل — نعرض آخر بيانات محفوظة';

  @override
  String horizonCopy20(String time) {
    return 'آخر تحديث $time';
  }

  @override
  String get horizonCopy21 => 'جارٍ تحميل أفقك';

  @override
  String get horizonCopy22 => 'إنجاز اليوم';

  @override
  String get horizonCopy23 => 'لم تثبّت إنجاز اليوم بعد.';

  @override
  String get horizonCopy24 => 'مواقيت الصلاة';

  @override
  String get horizonCopy25 => 'الفجر';

  @override
  String get horizonCopy26 => 'الظهر';

  @override
  String get horizonCopy27 => 'الجمعة';

  @override
  String get horizonCopy28 => 'العصر';

  @override
  String get horizonCopy29 => 'المغرب';

  @override
  String get horizonCopy30 => 'العشاء';

  @override
  String get horizonCopy31 => 'النوم';

  @override
  String get horizonCopy32 => 'اختر مدينتك لعرض مواقيت الصلاة.';

  @override
  String get horizonCopy33 => 'اختر المدينة';

  @override
  String get horizonCopy34 => 'غيّر المدينة';

  @override
  String get horizonCopy35 => 'تعذّر تحميل مواعيد الصلاة الآن. أعد المحاولة.';

  @override
  String horizonCopy36(String name, String time) {
    return 'التالي · $name $time';
  }

  @override
  String horizonCopy37(String span) {
    return 'باقٍ $span';
  }

  @override
  String get horizonCopy38 => 'الخط الزمني لليوم';

  @override
  String get horizonCopy39 => 'لا شيء مجدول اليوم. أضف موعدًا أو استمتع بوقتك.';

  @override
  String get horizonCopy40 => 'لا شيء مجدول بعد. اربط تقويمًا لإضافة مواعيدك.';

  @override
  String get horizonCopy41 => 'طوال اليوم';

  @override
  String get horizonCopy42 => 'الآن';

  @override
  String get horizonCopy43 => 'فترة LifeOS';

  @override
  String get horizonCopy44 => 'موعد خارجي';

  @override
  String get horizonCopy45 => 'مشغول';

  @override
  String get horizonCopy46 => 'فترة مقترحة';

  @override
  String get horizonCopy47 => 'تفاصيل الموعد';

  @override
  String get horizonCopy48 => 'المكان';

  @override
  String get horizonCopy49 => 'ملاحظات';

  @override
  String get horizonCopy50 => 'الوقت';

  @override
  String get horizonCopy51 => 'النوع';

  @override
  String get horizonCopy52 => 'أغلق';

  @override
  String get horizonCopy53 => 'العمل';

  @override
  String get horizonCopy54 => 'الخاص';

  @override
  String get horizonCopy55 => 'ستظهر مهام ClickUp هنا بعد ربط مساحة العمل.';

  @override
  String get horizonCopy56 => 'أخفِ المنجز';

  @override
  String get horizonCopy57 => 'أظهر المنجز';

  @override
  String horizonCopy58(String title) {
    return 'أنجز المهمة: $title';
  }

  @override
  String get horizonCopy59 => 'سجّلنا إنجاز المهمة.';

  @override
  String get horizonCopy60 => 'تعذّر إكمال المهمة. أعد المحاولة.';

  @override
  String get horizonCopy61 => 'سجّل تركيز ٢٥ دقيقة';

  @override
  String get horizonCopy62 => 'سجّلنا وقت التركيز.';

  @override
  String get horizonCopy63 => 'تعذّر تسجيل وقت التركيز. أعد المحاولة.';

  @override
  String get horizonCopy64 => 'متأخرة';

  @override
  String horizonCopy65(String valueText) {
    return 'تستحق $valueText';
  }

  @override
  String get horizonCopy66 => 'سجل وقت الشاشة';

  @override
  String get horizonCopy67 => 'عمل عميق';

  @override
  String get horizonCopy68 => 'أعمال المتابعة';

  @override
  String get horizonCopy69 => 'تشتت';

  @override
  String get horizonCopy70 =>
      'لم نسجّل أي جلسات اليوم بعد. تظهر هنا الجلسات التي تبدأها من «اليوم».';

  @override
  String get horizonCopy71 => 'جلسة تركيز جارية';

  @override
  String get horizonCopy72 => 'درجة التركيز';

  @override
  String get horizonCopy73 => 'قواعد الحجب التلقائي';

  @override
  String get horizonCopy74 =>
      'اختر الفترات المحمية التي يحجزها LifeOS في تقويمك تلقائيًا بعد تفعيلها. وما عداها يبقى بانتظار موافقتك أولًا.';

  @override
  String horizonCopy75(String valueText) {
    return 'تحمل الفترات المحجوبة تلقائيًا وسم $valueText لتميّزها بنظرة سريعة.';
  }

  @override
  String get horizonCopy76 =>
      'احجز فترة إنجاز اليوم المثبّت حتى لا تقع الاجتماعات عليها.';

  @override
  String get horizonCopy77 => 'هوامش الصلاة';

  @override
  String get horizonCopy78 => 'احفظ هامشًا هادئًا حول كل صلاة.';

  @override
  String get horizonCopy79 => 'حماية وقت ما قبل النوم';

  @override
  String get horizonCopy80 =>
      'أبقِ الفترة قبل النوم خالية من المواعيد الجديدة.';

  @override
  String horizonCopy81(String valueText) {
    return 'هامش $valueText دقيقة';
  }

  @override
  String get horizonCopy82 => 'قلّل الهامش ٥ دقائق';

  @override
  String get horizonCopy83 => 'زد الهامش ٥ دقائق';

  @override
  String get horizonCopy84 => 'تعذّر تحميل قواعد الحجب التلقائي. أعد المحاولة.';

  @override
  String get horizonCopy85 => 'تعذّر حفظ هذه القاعدة. أعد المحاولة.';

  @override
  String get horizonCopy86 =>
      'قواعد الحجب التلقائي غير متاحة على هذا الخادم بعد. يبقى تقويمك على وضع الاقتراح والموافقة.';

  @override
  String get horizonCopy87 => 'تقويم Google';

  @override
  String get horizonCopy88 =>
      'اربط تقويم Google لعرض أحداثك ومواعيدك المشغولة هنا.';

  @override
  String get horizonCopy89 => 'اربط تقويم Google';

  @override
  String get horizonCopy90 => 'جارٍ فتح Google…';

  @override
  String get horizonCopy91 => 'أكمل تسجيل الدخول في المتصفح ثم عُد إلى هنا.';

  @override
  String get horizonCopy92 => 'إلغاء';

  @override
  String get horizonCopy93 => 'تحقق من الاتصال';

  @override
  String horizonCopy94(String valueText) {
    return 'متصل بالحساب $valueText';
  }

  @override
  String horizonCopy95(String time) {
    return 'آخر مزامنة $time';
  }

  @override
  String get horizonCopy96 => 'لم تتم المزامنة بعد';

  @override
  String get horizonCopy97 =>
      'انتهت صلاحية ربط Google. أعد الربط لمتابعة المزامنة.';

  @override
  String get horizonCopy98 => 'افصل تقويم Google';

  @override
  String get horizonCopy99 => 'هل تريد فصل تقويم Google؟';

  @override
  String get horizonCopy100 =>
      'سيتوقف LifeOS عن مزامنة أحداث Google. الفترات التي كتبها LifeOS في تقويم Google تبقى كما هي.';

  @override
  String get horizonCopy101 => 'أبقِ الاتصال';

  @override
  String get horizonCopy102 => 'افصل';

  @override
  String get horizonCopy103 => 'فصلنا تقويم Google.';

  @override
  String get horizonCopy104 => 'أصبح تقويم Google متصلاً.';

  @override
  String get horizonCopy105 => 'تعذّر فصل تقويم Google. أعد المحاولة.';

  @override
  String get horizonCopy106 => 'تقويم Apple';

  @override
  String get horizonCopy107 => 'اعرض مواعيد تقويم Apple المشغولة بجانب يومك.';

  @override
  String get horizonCopy108 => 'اسمح بالوصول إلى تقويم Apple';

  @override
  String get horizonCopy109 => 'أصبح تقويم Apple متصلاً.';

  @override
  String get horizonCopy110 =>
      'لم نتمكن من الوصول إلى تقويم Apple. فعّل الوصول من الإعدادات لمزامنة أحداثك.';

  @override
  String get horizonCopy111 => 'افتح الإعدادات';

  @override
  String get horizonCopy112 => 'مزامنة تقويم Apple متاحة على iPhone حاليًا.';

  @override
  String get horizonCopy113 => 'لم تمنح الوصول. أعد الربط متى شئت.';

  @override
  String get horizonCopy114 => 'طلب الربط هذا لم يعد صالحًا. ابدأ من جديد.';

  @override
  String get horizonCopy115 => 'انتهت صلاحية طلب الربط. ابدأ من جديد.';

  @override
  String get horizonCopy116 =>
      'لم يُفعّل تقويم Google على هذا الخادم بعد. تواصل مع الدعم أو أعد المحاولة لاحقًا.';

  @override
  String get horizonCopy117 => 'لم يكمل Google تسجيل الدخول. أعد المحاولة.';

  @override
  String get horizonCopy118 => 'تحقق من اتصالك ثم أعد المحاولة.';

  @override
  String get horizonCopy119 => 'تعذّر فتح المتصفح. أعد المحاولة.';

  @override
  String get horizonCopy120 => 'تعذّر ربط تقويم Google. أعد المحاولة.';

  @override
  String get settingsCopy1 => 'الإعدادات';

  @override
  String get settingsCopy2 => 'الحساب';

  @override
  String get settingsCopy3 => 'التركيز والتسامح';

  @override
  String get settingsCopy4 => 'المظهر واللغة';

  @override
  String get settingsCopy5 => 'التوصيلات';

  @override
  String get settingsCopy6 => 'الخصوصية والأمان';

  @override
  String get settingsCopy7 => 'البيانات والذاكرة';

  @override
  String get settingsCopy8 => 'حول';

  @override
  String get settingsCopy9 => 'منطقة الخطر';

  @override
  String get settingsCopy10 => 'غير متاح';

  @override
  String settingsCopy11(String valueText) {
    return 'مسجّل الدخول باسم $valueText';
  }

  @override
  String get settingsCopy12 => 'تسجيل الخروج';

  @override
  String get settingsCopy13 => 'هل تريد تسجيل الخروج من LifeOS؟';

  @override
  String get settingsCopy14 =>
      'ستحتاج إلى تسجيل الدخول مرة أخرى على هذا الجهاز. تبقى بياناتك المتزامنة محفوظة في حسابك.';

  @override
  String get settingsCopy15 => 'سجّل الخروج';

  @override
  String get settingsCopy16 => 'إلغاء';

  @override
  String get settingsCopy17 => 'تعذّر تسجيل الخروج. حاول مرة أخرى.';

  @override
  String get settingsCopy18 => 'هويتك وأجهزتك النشطة وجلستك الحالية.';

  @override
  String get settingsCopy19 => 'وضع التسامح';

  @override
  String get settingsCopy20 =>
      'خفّف قيود التركيز والحجب ليوم واحد دون أن تفقد زخمك.';

  @override
  String get settingsCopy21 => 'مفعّل لهذا اليوم';

  @override
  String get settingsCopy22 => 'متوقف';

  @override
  String get settingsCopy23 => 'وضع التسامح مفعّل لهذا اليوم.';

  @override
  String get settingsCopy24 => 'أوقفنا وضع التسامح.';

  @override
  String get settingsCopy25 => 'تعذّر تحديث وضع التسامح. حاول مرة أخرى.';

  @override
  String get settingsCopy26 => 'تراجع';

  @override
  String get settingsCopy27 => 'الإيقاف التلقائي عند الصلاة';

  @override
  String get settingsCopy28 => 'أوقف وضع الليزر تلقائيًا عند دخول وقت الصلاة.';

  @override
  String get settingsCopy29 => 'مفعّل';

  @override
  String get settingsCopy30 =>
      'تعذّر تحديث الإيقاف التلقائي عند الصلاة. حاول مرة أخرى.';

  @override
  String get settingsCopy31 => 'موقع مواقيت الصلاة';

  @override
  String get settingsCopy32 =>
      'يحفظ LifeOS هذا الموقع مع حسابك فقط لحساب مواقيت الصلاة وإيقاف وضع الليزر في وقتها. يمكنك تغييره في أي وقت.';

  @override
  String get settingsCopy33 => 'لم نحدّد الموقع بعد';

  @override
  String get settingsCopy34 => 'اختر مدينة';

  @override
  String get settingsCopy35 => 'غيّر المدينة';

  @override
  String get settingsCopy36 => 'موقع مواقيت الصلاة';

  @override
  String get settingsCopy37 => 'تعذّر حفظ موقع مواقيت الصلاة. حاول مرة أخرى.';

  @override
  String get settingsCopy38 => 'حفظنا موقع مواقيت الصلاة.';

  @override
  String get settingsCopy39 =>
      'يُطبَّق المظهر واللغة على التطبيق وعلى نافذة شريط القوائم.';

  @override
  String get settingsCopy40 => 'تقويم Google';

  @override
  String get settingsCopy41 => 'متصل';

  @override
  String get settingsCopy42 => 'غير متصل';

  @override
  String get settingsCopy43 => 'اربط';

  @override
  String get settingsCopy44 => 'أعد الربط';

  @override
  String get settingsCopy45 => 'افصل';

  @override
  String get settingsCopy46 => 'تعذّر تحميل حالة التوصيلات. حاول مرة أخرى.';

  @override
  String get settingsCopy47 => 'تعذّر بدء الربط. حاول مرة أخرى.';

  @override
  String settingsCopy48(String name) {
    return 'اربط $name';
  }

  @override
  String get settingsCopy49 =>
      'افتح هذا الرابط الآمن في متصفحك لإكمال ربط حسابك.';

  @override
  String get settingsCopy50 => 'انسخ الرابط';

  @override
  String get settingsCopy51 => 'نسخنا الرابط.';

  @override
  String get settingsCopy52 => 'هذه التوصيلة غير متاحة على خادمك بعد.';

  @override
  String settingsCopy53(String name) {
    return 'هل تريد فصل $name؟';
  }

  @override
  String settingsCopy54(String name) {
    return 'سيتوقف LifeOS عن المزامنة مع $name حتى تعيد ربطه.';
  }

  @override
  String settingsCopy55(String name) {
    return 'فصلنا $name.';
  }

  @override
  String get settingsCopy56 => 'قفل التطبيق بالبصمة';

  @override
  String get settingsCopy57 => 'قفل التطبيق ببصمة الوجه أو الإصبع';

  @override
  String get settingsCopy58 => 'قفل التطبيق ببصمة الإصبع';

  @override
  String get settingsCopy59 => 'قفل التطبيق ببصمة الإصبع';

  @override
  String get settingsCopy60 => 'اطلب التحقق ببصمتك لفتح LifeOS على هذا الجهاز.';

  @override
  String get settingsCopy61 =>
      'اطلب التحقق ببصمة الوجه أو الإصبع لفتح LifeOS على هذا الجهاز.';

  @override
  String get settingsCopy62 =>
      'اطلب التحقق ببصمة إصبعك لفتح LifeOS على هذا الجهاز.';

  @override
  String get settingsCopy63 =>
      'اطلب التحقق ببصمة إصبعك لفتح LifeOS على هذا الجهاز.';

  @override
  String get settingsCopy64 => 'تحقّق لتفعيل قفل LifeOS على هذا الجهاز.';

  @override
  String get settingsCopy65 => 'تعذّر تحديث قفل التطبيق. حاول مرة أخرى.';

  @override
  String get settingsCopy66 => 'الأجهزة';

  @override
  String get settingsCopy67 =>
      'سجّل الدخول من هاتفك أو جهاز Mac، واخرج من أي جهاز لم تعد تستخدمه.';

  @override
  String get settingsCopy68 => 'هذا الجهاز';

  @override
  String settingsCopy69(String valueText) {
    return 'آخر ظهور $valueText';
  }

  @override
  String get settingsCopy70 => 'أعد التسمية';

  @override
  String get settingsCopy71 => 'إعادة تسمية الجهاز';

  @override
  String get settingsCopy72 => 'اسم الجهاز';

  @override
  String get settingsCopy73 => 'احفظ';

  @override
  String get settingsCopy74 => 'أدخل اسمًا للجهاز.';

  @override
  String get settingsCopy75 => 'تعذّر حفظ اسم الجهاز. حاول مرة أخرى.';

  @override
  String settingsCopy76(String name) {
    return 'أصبح اسم الجهاز $name.';
  }

  @override
  String get settingsCopy77 =>
      'لا توجد أجهزة مقترنة بعد. اربط جهاز Mac ليظهر هنا.';

  @override
  String get settingsCopy78 => 'تعذّر تحميل أجهزة حسابك.';

  @override
  String get settingsCopy79 => 'تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get settingsCopy80 => 'نشط';

  @override
  String get settingsCopy81 => 'غير نشط (خرج من الحساب)';

  @override
  String get settingsCopy82 => 'هل تريد تسجيل الخروج من هذا الجهاز؟';

  @override
  String settingsCopy83(String name) {
    return 'سنسجّل خروج «$name» من حسابك في LifeOS فورًا.';
  }

  @override
  String settingsCopy84(String name) {
    return 'خرج $name من حسابك.';
  }

  @override
  String settingsCopy85(String name) {
    return 'تعذّر تسجيل خروج «$name». حاول مرة أخرى.';
  }

  @override
  String get settingsCopy86 => 'جهاز Mac';

  @override
  String get settingsCopy87 => 'أجهزة iPhone و iPad';

  @override
  String get settingsCopy88 => 'جهاز Android';

  @override
  String get settingsCopy89 => 'جهاز Windows';

  @override
  String get settingsCopy90 => 'جهاز';

  @override
  String get settingsCopy91 => 'صدّر بياناتك';

  @override
  String get settingsCopy92 => 'احفظ نسخة JSON من كل بيانات حسابك.';

  @override
  String settingsCopy93(String size, String records) {
    return 'نحو $size · $records سجل';
  }

  @override
  String get settingsCopy94 => 'نجهّز نسختك…';

  @override
  String get settingsCopy95 => 'نسختك جاهزة';

  @override
  String settingsCopy96(String valueText) {
    return 'حفظنا نسخة بياناتك في $valueText';
  }

  @override
  String get settingsCopy97 => 'مشاركة';

  @override
  String get settingsCopy98 => 'إغلاق';

  @override
  String get settingsCopy99 => 'تعذّر فتح قائمة المشاركة. حاول مرة أخرى.';

  @override
  String get settingsCopy100 => 'تعذّر تصدير بياناتك. حاول مرة أخرى.';

  @override
  String settingsCopy101(String records) {
    return 'تشمل نسختك $records سجلًا في ملف JSON واحد.';
  }

  @override
  String get settingsCopy102 => 'الذاكرة';

  @override
  String get settingsCopy103 =>
      'راجع ما تتذكّره لايا وثبّته أو عدّله أو احذفه.';

  @override
  String settingsCopy104(String countText) {
    return '$countText ذكرى';
  }

  @override
  String settingsCopy105(String valueText) {
    return 'الإصدار $valueText';
  }

  @override
  String get settingsCopy106 =>
      'يبقي LifeOS يومك مرتكزًا على إنجاز واحد ذي معنى.';

  @override
  String get settingsCopy107 => 'حذف الحساب نهائياً؟';

  @override
  String get settingsCopy108 => 'يحذف حسابك وكل السجلات المرتبطة به نهائياً.';

  @override
  String get settingsCopy109 =>
      'سيحذف هذا حسابك وكل بياناتك نهائياً، ولا يمكن التراجع.';

  @override
  String get settingsCopy110 => 'احذف الحساب نهائياً';

  @override
  String get settingsCopy111 => 'جارٍ الحذف…';

  @override
  String get settingsCopy112 => 'تعذّر حذف حسابك. حاول مرة أخرى.';

  @override
  String get settingsCopy113 => 'تعذّر إكمال الإجراء.';

  @override
  String get settingsCopy114 => 'أعد المحاولة';

  @override
  String get settingsCopy115 =>
      'أنت غير متصل — نعرض إعداداتك المحفوظة، وستتزامن التغييرات عند عودة الاتصال.';

  @override
  String get settingsCopy116 => 'تعذّر تحميل إعداداتك. حاول مرة أخرى.';

  @override
  String get settingsCopy117 => 'هذا الجهاز لم يعد موجودًا.';

  @override
  String get settingsCopy118 =>
      'لا يمكنك تسجيل الخروج من الجهاز الذي تستخدمه الآن.';

  @override
  String get settingsCopy119 => 'أدخل اسمًا صالحًا للجهاز.';

  @override
  String get settingsCopy120 => 'وضع التسامح غير متاح على خادمك بعد.';

  @override
  String get settingsCopy121 => 'هذه التوصيلة غير مهيأة على خادمك بعد.';

  @override
  String get settingsCopy122 => 'نجهّز نسخة تصدير بالفعل. حاول بعد لحظات.';

  @override
  String get filmstripCopy1 => 'ذكريات هذا الشهر';

  @override
  String get filmstripCopy2 => 'ذكريات هذا الأسبوع';

  @override
  String get filmstripCopy3 => 'أسبوع';

  @override
  String get filmstripCopy4 => 'شهر';

  @override
  String get filmstripCopy5 => 'اختم يومك بجملة واحدة، وستجمع ذكريات شهرك هنا.';

  @override
  String get filmstripCopy6 =>
      'اختم يومك بجملة واحدة، وستجمع ذكريات أسبوعك هنا.';

  @override
  String get filmstripCopy7 => 'أضف ذكرى اليوم';

  @override
  String get filmstripCopy8 => 'أنت غير متصل — نعرض شهرك المحفوظ.';

  @override
  String get filmstripCopy9 => 'أنت غير متصل — نعرض أسبوعك المحفوظ.';

  @override
  String get filmstripCopy10 => 'تعذّر تحميل شهرك';

  @override
  String get filmstripCopy11 => 'تعذّر تحميل أسبوعك';

  @override
  String get filmstripCopy12 => 'تحقّق من اتصالك ثم أعد المحاولة.';

  @override
  String get filmstripCopy13 => 'أعد المحاولة';

  @override
  String get filmstripCopy14 => 'اليوم';

  @override
  String get filmstripCopy15 => 'لا ذكرى لهذا اليوم.';

  @override
  String get filmstripCopy16 => 'الطاقة';

  @override
  String get filmstripCopy17 => 'التركيز';

  @override
  String filmstripCopy18(String label, String valueText) {
    return '$label $valueText من 5';
  }

  @override
  String get filmstripCopy19 => 'صورة مرفقة';

  @override
  String get filmstripCopy20 => 'صورة الذكرى';

  @override
  String get filmstripCopy21 => 'إغلاق';

  @override
  String prayerCopy1(String name, String time) {
    return 'التالية · $name بعد $time';
  }

  @override
  String prayerCopy2(String name) {
    return 'حان وقت $name';
  }

  @override
  String get prayerCopy3 => 'مواقيت الصلاة اليوم';

  @override
  String get prayerCopy4 => 'إخفاء مواقيت الصلاة';

  @override
  String get prayerCopy5 => 'التالية';

  @override
  String get prayerCopy6 => 'قادمة';

  @override
  String get prayerCopy7 => 'فاتت';

  @override
  String prayerCopy8(String name, String time, String status) {
    return '$name، $time، $status';
  }

  @override
  String get prayerCopy9 => 'النوم';

  @override
  String get prayerCopy10 => 'ابحث عن مدينة';

  @override
  String get prayerCopy11 => 'الحالية';

  @override
  String get prayerCopy12 => 'إلغاء';

  @override
  String get prayerCopy13 => 'لا توجد مدن تطابق بحثك.';

  @override
  String get prayerCopy14 => 'تعذّر حفظ المدينة. حاول مجددًا.';

  @override
  String get prayerCopy15 => 'طريقة الحساب';

  @override
  String get prayerCopy16 => 'الهيئة المصرية العامة للمساحة';

  @override
  String get prayerCopy17 => 'الجمعية الإسلامية لأمريكا الشمالية';

  @override
  String get prayerCopy18 => 'رابطة العالم الإسلامي';

  @override
  String get prayerCopy19 => 'أم القرى';

  @override
  String get prayerCopy20 =>
      'تبقى مدينتك على هذا الجهاز إلا إذا سمحت بإيقاف الصلاة من الإعدادات.';

  @override
  String get prayerCopy21 => 'تعذّر حفظ طريقة الحساب. حاول مجددًا.';

  @override
  String get settingsClickupConnectTitle => 'اربط ClickUp';

  @override
  String get settingsClickupConnectIntro =>
      'الصق رمز الوصول الشخصي من ClickUp لمزامنة مهام مساحتك. في ClickUp، افتح الإعدادات ← التطبيقات ← أنشئ رمز وصول.';

  @override
  String get settingsClickupTokenLabel => 'رمز الوصول الشخصي';

  @override
  String get settingsClickupTokenHelper =>
      'يُشفَّر على خادمك ولا يظهر مرة أخرى.';

  @override
  String get settingsClickupTokenRequired =>
      'الصق رمز الوصول الخاص بـ ClickUp أولًا.';

  @override
  String get settingsClickupDiscoverCta => 'ابحث عن المساحات';

  @override
  String get settingsClickupDiscoverFailed =>
      'تعذّر قراءة مساحات ClickUp. تأكد من الرمز وحاول مرة أخرى.';

  @override
  String get settingsClickupNoTeams => 'لم نجد أي مساحة ClickUp لهذا الرمز.';

  @override
  String get settingsClickupSelectTitle => 'اختر ما تريد مزامنته';

  @override
  String get settingsClickupTeamLabel => 'المساحة';

  @override
  String get settingsClickupListsLabel => 'القوائم المطلوب مزامنتها';

  @override
  String get settingsClickupNoLists => 'لا توجد قوائم للمزامنة في هذه المساحة.';

  @override
  String get settingsClickupListsRequired => 'اختر قائمة واحدة على الأقل.';

  @override
  String get settingsClickupTagLabel => 'أين تظهر هذه المهام؟';

  @override
  String get settingsClickupPillarLabel => 'المحور';

  @override
  String get settingsClickupConnectFailed =>
      'تعذّر ربط ClickUp. حاول مرة أخرى بعد قليل.';

  @override
  String get settingsClickupConnectedSnack => 'ربطنا ClickUp.';

  @override
  String get settingsClickupBack => 'عودة';

  @override
  String get settingsConnectorAdd => 'أضف اتصالًا';

  @override
  String get settingsConnectorRefresh => 'حدّث حالة الاتصالات';

  @override
  String get settingsConnectorSyncNow => 'زامن الآن';

  @override
  String get settingsConnectorSynced => 'حدّثنا مهام ClickUp.';

  @override
  String get settingsConnectorSyncFailed =>
      'تعذّرت مزامنة ClickUp. حاول مرة أخرى.';

  @override
  String get settingsGoogleConnectWaiting =>
      'أكمل تسجيل الدخول بحساب Google في متصفحك. تُغلق هذه النافذة تلقائيًا عند ربط الحساب.';

  @override
  String get settingsGoogleConnectLaunchFailed =>
      'تعذّر فتح المتصفح. انسخ الرابط وافتحه يدويًا.';

  @override
  String get settingsGoogleConnectSuccess => 'ربطنا تقويم Google.';
}
