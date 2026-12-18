/// Feature-local bilingual copy for the Onboarding Excavation micro-steps
/// (T-W1-04, T-P6-04).
///
/// The wizard breaks each of the three stages into one calm question per
/// screen (Doc 01 §5-15.1). Field labels, validation and CTAs continue to come
/// from the shared ARB catalogues; this file carries the micro-step questions,
/// hints, progress label and Back affordance so the shared `lib/l10n/*.arb`
/// files stay untouched (same convention as `TodayStrings`/`AuthStrings`).
library;

import 'package:material_ui/material_ui.dart';

/// Exact onboarding micro-step copy in both supported languages.
class OnboardingStrings {
  const OnboardingStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory OnboardingStrings.of(BuildContext context) => OnboardingStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ----------------------------------------------------------- Progress

  /// Micro-step position inside the current stage ("Step 2 of 3").
  String stepOf(int step, int total) =>
      _t('Step $step of $total', 'الخطوة $step من $total');

  /// Quiet Back affordance used on every micro-step after the first.
  String get back => _t('Back', 'السابق');

  // ------------------------------------------------ Stage 1 · Stakes

  /// Stage 1, step 1 question.
  String get stage1Step1Title =>
      _t('The Tuesday you refuse to live', 'الثلاثاء الذي ترفض أن تعيشه');

  /// Stage 1, step 1 supporting line.
  String get stage1Step1Hint => _t(
    'Five years from now, if nothing changes — picture an ordinary Tuesday.',
    'بعد خمس سنوات، إن لم يتغيّر شيء — تخيّل ثلاثاءً عادياً.',
  );

  /// Stage 1, step 2 question.
  String get stage1Step2Title => _t(
    'The Tuesday you want in three years',
    'الثلاثاء الذي تريده بعد ثلاث سنوات',
  );

  /// Stage 1, step 2 supporting line.
  String get stage1Step2Hint => _t(
    'One honest line for each of the seven pillars.',
    'سطر صادق لكل ركيزة من الركائز السبع.',
  );

  /// Stage 1, step 3 question.
  String get stage1Step3Title =>
      _t('Who are you becoming?', 'من الذي تصير إليه؟');

  /// Stage 1, step 3 supporting line.
  String get stage1Step3Hint => _t(
    'Write one identity statement in the present tense.',
    'اكتب عبارة هوية واحدة بصيغة الحاضر.',
  );

  // ------------------------------------------------ Stage 2 · Reality

  /// Stage 2, step 1 question.
  String get stage2Step1Title => _t(
    'Where do your week’s hours go?',
    'إلى أين تذهب ساعات أسبوعك؟',
  );

  /// Stage 2, step 1 supporting line.
  String get stage2Step1Hint => _t(
    'Your honest weekly average, in hours.',
    'متوسطك الأسبوعي بصدق، بالساعات.',
  );

  /// Stage 2, step 2 question.
  String get stage2Step2Title =>
      _t('Your body and your anchors', 'جسدك ومحطاتك الثابتة');

  /// Stage 2, step 2 supporting line.
  String get stage2Step2Hint => _t(
    'What your health needs, and what your week will not negotiate.',
    'ما يحتاجه جسدك، وما لا يساوم عليه أسبوعك.',
  );

  /// Stage 2, step 3 question.
  String get stage2Step3Title =>
      _t('When is your mind sharpest?', 'متى يكون ذهنك في أوج صفائه؟');

  /// Stage 2, step 3 supporting line.
  String get stage2Step3Hint => _t(
    'Pick the window that protects your deepest work.',
    'اختر النافذة التي تحمي أعمق عملك.',
  );

  /// Stage 2, step 4 question.
  String get stage2Step4Title =>
      _t('The floor each pillar needs', 'الحد الأدنى الذي تحتاجه كل ركيزة');

  /// Stage 2, step 4 supporting line.
  String get stage2Step4Hint => _t(
    'Set the weekly minimum so no pillar quietly decays.',
    'حدّد الحد الأسبوعي الأدنى كي لا تتراجع أي ركيزة بصمت.',
  );

  // ------------------------------------------------ Stage 3 · Season

  /// Stage 3, step 1 question.
  String get stage3Step1Title =>
      _t('Which season are you entering?', 'أي موسم تدخل الآن؟');

  /// Stage 3, step 1 supporting line.
  String get stage3Step1Hint => _t(
    'A word or a short phrase that captures the next chapter.',
    'كلمة واحدة أو عبارة قصيرة تلخّص الفصل القادم.',
  );

  /// Stage 3, step 2 question.
  String get stage3Step2Title =>
      _t('Your 1–3 Boss Fights', 'معاركك الكبرى: من واحدة إلى ثلاث');

  /// Stage 3, step 2 supporting line.
  String get stage3Step2Hint => _t(
    'One-month outcomes that would make this season a win.',
    'نتائج خلال شهر تجعل هذا الموسم فوزًا.',
  );

  /// Stage 3, step 3 question.
  String get stage3Step3Title =>
      _t('Your first small habits', 'أولى عاداتك الصغيرة');

  /// Stage 3, step 3 supporting line.
  String get stage3Step3Hint => _t(
    'At most two starter habits, so the first weeks stay winnable.',
    'عادتان كحد أقصى، لتبقى الأسابيع الأولى قابلة للفوز.',
  );
}
