/// Feature-local bilingual copy for the Onboarding Excavation micro-steps
/// (T-W1-04, T-P6-04).
///
/// Compatibility wrapper: call sites keep using [OnboardingStrings.of]; the
/// strings themselves live in `lib/l10n/app_en.arb` / `app_ar.arb` and are
/// resolved with `lookupAppLocalizations` so no `AppLocalizations` delegate is
/// required above the widget.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact onboarding micro-step copy in both supported languages.
class OnboardingStrings {
  const OnboardingStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory OnboardingStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return OnboardingStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  // ----------------------------------------------------------- Progress

  /// Micro-step position inside the current stage ("Step 2 of 3").
  String stepOf(int step, int total) => _l10n.onboardingStepOf(step, total);

  /// Quiet Back affordance used on every micro-step after the first.
  String get back => _l10n.onboardingBack;

  // ------------------------------------------------ Stage 1 · Stakes

  /// Stage 1, step 1 question.
  String get stage1Step1Title => _l10n.onboardingStage1Step1Title;

  /// Stage 1, step 1 supporting line.
  String get stage1Step1Hint => _l10n.onboardingStage1Step1Hint;

  /// Stage 1, step 2 question.
  String get stage1Step2Title => _l10n.onboardingStage1Step2Title;

  /// Stage 1, step 2 supporting line.
  String get stage1Step2Hint => _l10n.onboardingStage1Step2Hint;

  /// Stage 1, step 3 question.
  String get stage1Step3Title => _l10n.onboardingStage1Step3Title;

  /// Stage 1, step 3 supporting line.
  String get stage1Step3Hint => _l10n.onboardingStage1Step3Hint;

  // ------------------------------------------------ Stage 2 · Reality

  /// Stage 2, step 1 question.
  String get stage2Step1Title => _l10n.onboardingStage2Step1Title;

  /// Stage 2, step 1 supporting line.
  String get stage2Step1Hint => _l10n.onboardingStage2Step1Hint;

  /// Stage 2, step 2 question.
  String get stage2Step2Title => _l10n.onboardingStage2Step2Title;

  /// Stage 2, step 2 supporting line.
  String get stage2Step2Hint => _l10n.onboardingStage2Step2Hint;

  /// Stage 2, step 3 question.
  String get stage2Step3Title => _l10n.onboardingStage2Step3Title;

  /// Stage 2, step 3 supporting line.
  String get stage2Step3Hint => _l10n.onboardingStage2Step3Hint;

  /// Stage 2, step 4 question.
  String get stage2Step4Title => _l10n.onboardingStage2Step4Title;

  /// Stage 2, step 4 supporting line.
  String get stage2Step4Hint => _l10n.onboardingStage2Step4Hint;

  // ------------------------------------------------ Stage 3 · Season

  /// Stage 3, step 1 question.
  String get stage3Step1Title => _l10n.onboardingStage3Step1Title;

  /// Stage 3, step 1 supporting line.
  String get stage3Step1Hint => _l10n.onboardingStage3Step1Hint;

  /// Stage 3, step 2 question.
  String get stage3Step2Title => _l10n.onboardingStage3Step2Title;

  /// Stage 3, step 2 supporting line.
  String get stage3Step2Hint => _l10n.onboardingStage3Step2Hint;

  /// Stage 3, step 3 question.
  String get stage3Step3Title => _l10n.onboardingStage3Step3Title;

  /// Stage 3, step 3 supporting line.
  String get stage3Step3Hint => _l10n.onboardingStage3Step3Hint;
}
