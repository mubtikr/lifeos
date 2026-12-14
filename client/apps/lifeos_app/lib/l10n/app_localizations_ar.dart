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
  String get pairingSubtitle =>
      'امسح هذا الرمز على جهاز Mac، أو اكتب الأرقام الستة في تطبيق LifeOS لـ macOS.';

  @override
  String get pairingHint =>
      'الرمز يُستخدم مرة واحدة ويعمل على الجهازين في الحساب نفسه.';

  @override
  String get pairingErrorTitle => 'تعذّر بدء الربط.';

  @override
  String pairingExpiresIn(int seconds) {
    return 'تنتهي الصلاحية خلال $seconds ثانية';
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
      'اعرض رمز QR ورمزاً من 6 أرقام لتسجيل الدخول على جهاز Mac.';
}
