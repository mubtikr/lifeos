/// Feature-local bilingual copy for the Chapter-1 Auth surfaces (T-W1-03,
/// T-P6-04): FirstRun, Login, Reset, Mac pairing sign-in, Scanner,
/// PairingConfirm and the permission pre-prompt/recovery widgets.
///
/// English copy preserves every string asserted by existing tests; Arabic copy
/// applies the Chapter-1 rewrites (active voice, no raw English server prose,
/// correct plurals and bidi-safe placeholders). Kept inside `features/auth/`
/// so the shared `lib/l10n/*.arb` files stay untouched.
library;

import 'package:material_ui/material_ui.dart';

/// Exact auth copy in both supported languages.
class AuthStrings {
  const AuthStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory AuthStrings.of(BuildContext context) =>
      AuthStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // -------------------------------------------------------------- First run

  /// Intro title.
  String get firstRunTitle => _t('Welcome to LifeOS', 'أهلاً بك في LifeOS');

  /// Intro value proposition.
  String get firstRunValueProp => _t(
    'Make every day visible, calm, and yours.',
    'اجعل كل يوم واضحًا وهادئًا ويشبهك.',
  );

  /// Intro primary CTA.
  String get firstRunGetStarted => _t('Get started', 'ابدأ الآن');

  /// Intro settings-load error title (context-specific, test-compatible EN).
  String get firstRunErrorTitle => _t(
    'Something went wrong.',
    'تعذّر حفظ تفضيلاتك.',
  );

  /// Intro settings-load error body.
  String get firstRunErrorBody => _t(
    "We couldn't save your preferences. Defaults stay active and you can "
        'change them later.',
    'سنستخدم الإعدادات الافتراضية الآن، ويمكنك تغييرها لاحقًا في أي وقت.',
  );

  // ----------------------------------------------------------------- Login

  /// Sign-in heading.
  String get authTitle => _t('Welcome back', 'أهلاً بعودتك');

  /// Sign-up heading.
  String get authSignUpTitle => _t('Create your account', 'أنشئ حسابك');

  /// Sign-in subtitle.
  String get authSignInSubtitle => _t(
    'Sign in to your calm daily cockpit.',
    'سجّل الدخول إلى مساحة يومك الهادئة.',
  );

  /// Sign-up subtitle.
  String get authSignUpSubtitle => _t(
    'Create your LifeOS account.',
    'أنشئ حسابك على LifeOS.',
  );

  /// Email field label.
  String get authEmail => _t('Email', 'البريد الإلكتروني');

  /// Password field label.
  String get authPassword => _t('Password', 'كلمة المرور');

  /// Sign-in CTA.
  String get authLogIn => _t('Log in', 'سجّل الدخول');

  /// Sign-up CTA.
  String get authSignUp => _t('Sign up', 'أنشئ حسابًا');

  /// Mode toggle when in sign-up mode (kept first for existing tests).
  String get authHaveAccount =>
      _t('I already have an account', 'لديّ حساب — سجّل الدخول');

  /// Mode toggle when in sign-in mode.
  String get authNeedAccount =>
      _t('Create a new account', 'ليس لديك حساب؟ أنشئ حسابًا');

  /// Forgot password link (sign-in mode only).
  String get authForgotPassword =>
      _t('Forgot password?', 'هل نسيت كلمة المرور؟');

  /// Quiet Pair-a-Mac entry on phone login.
  String get authPairDevice => _t('Pair a Mac', 'ربط جهاز Mac');

  /// Inline hint shown after tapping "Pair a Mac".
  String get pairIntentHint => _t(
    'Sign in first, then scan the code shown on your Mac.',
    'سجّل الدخول أولًا، ثم امسح الرمز الظاهر على جهاز Mac.',
  );

  /// Busy label while signing in.
  String get busySignIn => _t('Signing in…', 'جارٍ تسجيل الدخول…');

  /// Busy label while creating an account.
  String get busySignUp => _t('Creating account…', 'جارٍ إنشاء الحساب…');

  /// Email validation error.
  String get authEmailInvalid =>
      _t('Enter a valid email address.', 'أدخل بريدًا إلكترونيًا صالحًا.');

  /// Password length validation error.
  String get authPasswordShort =>
      _t('Use 8 to 128 characters.', 'استخدم من 8 إلى 128 حرفًا.');

  /// Wrong credentials copy.
  String get authWrongCredentials => _t(
    'That email and password did not match. Try again.',
    'البريد الإلكتروني أو كلمة المرور غير صحيحة. تحقّق منهما وأعد المحاولة.',
  );

  /// Email already registered copy.
  String get authEmailTaken => _t(
    'This email is already registered. Log in instead.',
    'هذا البريد مسجّل بالفعل. سجّل الدخول بدلًا من ذلك.',
  );

  /// Invalid/expired code copy.
  String get authInvalidCode => _t(
    'That code is wrong or has expired. Request a new one.',
    'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزًا جديدًا.',
  );

  /// Rate limited copy.
  String get authRateLimited => _t(
    'Too many attempts. Wait a little, then try again.',
    'محاولات كثيرة خلال وقت قصير. انتظر قليلًا ثم أعد المحاولة.',
  );

  /// Offline copy.
  String get authNetwork => _t(
    'You appear to be offline. Check your connection and retry.',
    'يبدو أنك غير متصل. تحقّق من اتصالك ثم أعد المحاولة.',
  );

  /// Sign-in failure title.
  String get authErrorTitle =>
      _t("We couldn't sign you in.", 'تعذّر تسجيل الدخول.');

  /// Sign-up failure title.
  String get authSignUpErrorTitle =>
      _t("We couldn't create your account.", 'تعذّر إنشاء الحساب.');

  /// Calm generic sign-up rejection fallback.
  String get authSignUpInvalid => _t(
    'Check the email and password, then try again.',
    'تحقّق من البريد وكلمة المرور ثم أعد المحاولة.',
  );

  /// Generic failure copy.
  String get authGenericError => _t(
    'Something went wrong. Try again.',
    'تعذّر إكمال الطلب. أعد المحاولة.',
  );

  /// Localizes a server `ServerRejected` failure. English keeps the server's
  /// own detail verbatim (TASK-007 AC 1); Arabic maps known policy codes and
  /// details to localized copy and never leaks raw English prose.
  String serverRejected({
    required String? detail,
    required bool signUp,
    String? code,
  }) {
    if (!isArabic) {
      if (detail != null && detail.isNotEmpty) return detail;
      return signUp ? authSignUpInvalid : authWrongCredentials;
    }
    final normalized = '${code ?? ''} ${detail ?? ''}'.toLowerCase();
    if (normalized.contains('password')) return authPasswordShort;
    if (normalized.contains('email_taken')) return authEmailTaken;
    if (normalized.contains('email')) return authEmailInvalid;
    if (normalized.contains('invalid_credentials') ||
        normalized.contains('credential')) {
      return authWrongCredentials;
    }
    if (normalized.contains('invalid_code') || normalized.contains('expired')) {
      return authInvalidCode;
    }
    if (normalized.contains('rate_limit')) return authRateLimited;
    return signUp ? authSignUpInvalid : authWrongCredentials;
  }

  // ----------------------------------------------------------------- Reset

  /// Reset screen title.
  String get resetTitle => _t('Reset password', 'إعادة تعيين كلمة المرور');

  /// Reset phase-1 subtitle.
  String get resetSubtitle => _t(
    "We'll email you a 6-digit code.",
    'سنرسل إليك رمز تحقّق من 6 أرقام عبر البريد.',
  );

  /// Reset phase-2 subtitle.
  String get resetCodeSent => _t(
    'Enter the 6-digit code we emailed you and choose a new password.',
    'أدخل الرمز المكوّن من 6 أرقام الذي أرسلناه، ثم اختر كلمة مرور جديدة.',
  );

  /// Code field label.
  String get resetCode => _t('6-digit code', 'رمز التحقّق');

  /// New password field label.
  String get resetNewPassword => _t('New password', 'كلمة المرور الجديدة');

  /// Code validation error.
  String get resetCodeInvalid =>
      _t('Enter exactly 6 digits.', 'أدخل رمز التحقّق المكوّن من 6 أرقام.');

  /// Phase-1 CTA.
  String get resetSendCode => _t('Send code', 'أرسل الرمز');

  /// Phase-2 CTA.
  String get resetSubmit => _t('Save new password', 'احفظ كلمة المرور الجديدة');

  /// Resend action.
  String get resetResend => _t('Resend code', 'أعد إرسال الرمز');

  /// Resend cooldown label.
  String resetResendIn(int seconds) =>
      _t('Resend in ${seconds}s', 'إعادة الإرسال خلال $seconds ث');

  /// Change email link in phase 2.
  String get resetChangeEmail => _t('Change', 'تغيير');

  /// Busy label while requesting a code.
  String get resetBusySending => _t('Sending code…', 'جارٍ إرسال الرمز…');

  /// Busy label while saving the new password.
  String get resetBusySaving => _t('Saving…', 'جارٍ الحفظ…');

  /// Confirmation shown back on Login after a successful reset.
  String get resetSuccess => _t(
    'Password updated. Sign in with your new password.',
    'تم تغيير كلمة المرور. سجّل الدخول بكلمتك الجديدة.',
  );

  // -------------------------------------------------------- Permissions

  /// Permission pre-prompt primary action.
  String get permissionEnable => _t('Enable', 'فعّل');

  /// Permission pre-prompt defer action.
  String get permissionNotNow => _t('Not now', 'ليس الآن');

  /// Open OS settings action.
  String get permissionOpenSettings => _t('Open Settings', 'افتح الإعدادات');

  // --------------------------------------------------------- Mac sign-in

  /// Mac sign-in heading.
  String get macSignInTitle =>
      _t('Sign in with your phone', 'سجّل الدخول من هاتفك');

  /// Mac sign-in instructions.
  String get macSignInSubtitle => _t(
    'Open LifeOS on your phone, tap Pair a Mac, and scan this code.',
    'سجّل الدخول في LifeOS على هاتفك، ثم من الإعدادات اختر «ربط جهاز Mac» '
        'وامسح هذا الرمز.',
  );

  /// New code CTA.
  String get macSignInNewCode => _t('New code', 'رمز جديد');

  /// Offline copy (EN asserts the auto-refresh promise; a timer retries too).
  String get macSignInOffline => _t(
    "No connection. The code refreshes automatically when you're back online.",
    'لا يوجد اتصال. سنعيد المحاولة تلقائيًا حتى يتجدّد الرمز.',
  );

  /// Mac pairing error title.
  String get macSignInErrorTitle =>
      _t("We couldn't start pairing.", 'تعذّر بدء الربط.');

  /// Mac pairing error body.
  String get macSignInErrorMessage => _t(
    'Check your connection and try again.',
    'تحقّق من اتصالك ثم حاول مرة أخرى.',
  );

  /// Connected status.
  String macSignInConnected(String deviceName) =>
      _t('Connected to $deviceName', 'تم الربط مع $deviceName');

  /// Expired copy.
  String get macSignInExpired => _t(
    'This code expired. Tap New code to show a fresh one.',
    'انتهت صلاحية هذا الرمز. اضغط على «رمز جديد» لعرض رمز آخر.',
  );

  /// Expiring countdown with Arabic plural forms.
  String pairingExpiresIn(int seconds) {
    if (!isArabic) return 'Expires in ${seconds}s';
    if (seconds == 1) return 'تنتهي الصلاحية خلال ثانية واحدة';
    if (seconds == 2) return 'تنتهي الصلاحية خلال ثانيتين';
    if (seconds >= 3 && seconds <= 10) {
      return 'تنتهي الصلاحية خلال $seconds ثوانٍ';
    }
    return 'تنتهي الصلاحية خلال $seconds ثانية';
  }

  /// Help line for users without a phone at hand.
  String get macSignInHelp => _t(
    'No phone nearby? Sign in on any phone with your email, then choose '
        'Pair a Mac.',
    'لا يوجد هاتف قريب؟ سجّل الدخول من أي هاتف ببريدك، ثم اختر «ربط جهاز Mac».',
  );

  /// QR code accessibility label.
  String get macSignInQrLabel => _t('Pairing QR code', 'رمز الربط QR');

  /// Expired QR placeholder label.
  String get macSignInExpiredPlaceholder =>
      _t('QR code expired', 'انتهت صلاحية رمز QR');

  // ------------------------------------------------------------- Scanner

  /// Generic retry action label.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// App bar title.
  String get pairingTitle => _t('Pair your Mac', 'ربط جهاز Mac');

  /// Live scanner guidance.
  String get scannerHint => _t(
    'Point your phone at the QR code on your Mac.',
    'وجّه هاتفك نحو رمز QR الظاهر على جهاز Mac.',
  );

  /// Camera starting caption.
  String get scannerStarting => _t('Starting camera…', 'جارٍ تشغيل الكاميرا…');

  /// Camera permission title (also used by pre-prompt/denied banner).
  String get scannerPermissionTitle =>
      _t('Camera access is needed', 'نحتاج إلى إذن الكاميرا');

  /// Camera permission explanation.
  String get scannerPermissionMessage => _t(
    'LifeOS needs camera access to scan the pairing code.',
    'يحتاج LifeOS إلى الكاميرا لمسح رمز الربط.',
  );

  /// Expired/used QR title.
  String get scannerInvalidTitle => _t(
    'This code expired or was already used.',
    'هذا الرمز منتهي الصلاحية أو سبق استخدامه.',
  );

  /// Expired/used QR guidance.
  String get scannerInvalidMessage => _t(
    'Ask your Mac to show a new code.',
    'اطلب من جهاز الـ Mac رمزًا جديدًا ثم امسحه.',
  );

  /// Wrong server title.
  String get scannerWrongServerTitle => _t(
    'That code is for a different LifeOS server.',
    'هذا الرمز يخص خادم LifeOS آخر.',
  );

  /// Wrong server guidance.
  String get scannerWrongServerMessage => _t(
    'Make sure both devices use the same server, then try again.',
    'تأكد من أن الجهازين يستخدمان الخادم نفسه ثم حاول مرة أخرى.',
  );

  /// Offline during confirm.
  String get scannerOffline => _t(
    "You're offline. Scanning needs a connection.",
    'لا يوجد اتصال — المسح يحتاج إلى اتصال.',
  );

  /// Retry label for expired/wrong-server codes.
  String get scannerRetryAnother => _t('Retry', 'امسح رمزًا آخر');

  /// Retry label for network/generic failures.
  String get scannerRetry => _t('Retry', 'أعد المحاولة');

  /// Confirm error title.
  String get pairingFailedTitle =>
      _t("We couldn't pair this Mac.", 'تعذّر ربط هذا الجهاز.');

  /// Confirm error body.
  String get pairingFailedMessage => _t(
    'Pairing failed. The code may have expired.',
    'انتهت صلاحية الرمز على الأرجح. اطلب رمزًا جديدًا.',
  );

  /// Paired success title.
  String get pairingConnectedTitle => _t('Mac connected', 'تم ربط جهاز Mac');

  /// Paired success body.
  String pairingConnectedBody(String deviceName) => _t(
    '$deviceName is now signed in to your LifeOS account.',
    'تم ربط $deviceName بحسابك في LifeOS.',
  );

  /// Done button on the paired state.
  String get pairingDone => _t('Done', 'إنهاء');

  // ------------------------------------------------------ Pairing confirm

  /// Confirm sheet title.
  String get confirmPairingTitle =>
      _t('Sign in this Mac?', 'تسجيل دخول جهاز Mac؟');

  /// Confirm sheet consequence sentence.
  String confirmPairingBody(String deviceName) => _t(
    "This will sign in '$deviceName' to your LifeOS account.",
    'سنسجّل دخول «$deviceName» إلى حسابك في LifeOS.',
  );

  /// Signed-in account line.
  String confirmPairingAccount(String email) =>
      _t('Account: $email', 'الحساب: $email');

  /// Anti-phishing warning.
  String get confirmPairingWarning => _t(
    'Only confirm if this is the Mac in front of you.',
    'أكّد فقط إذا كان هذا هو جهاز Mac الموجود أمامك.',
  );

  /// Confirm CTA.
  String get confirmPairingConfirm => _t('Sign in Mac', 'تسجيل دخول الجهاز');

  /// Cancel action.
  String get confirmPairingCancel => _t('Cancel', 'إلغاء');

  /// Busy confirm label.
  String get confirmPairingBusy => _t('Signing in…', 'جارٍ تسجيل الدخول…');
}
