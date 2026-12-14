import 'package:lifeos_app/l10n/app_localizations.dart';

/// Localized label for a pillar key (Doc 02's seven pillars).
String pillarLabel(AppLocalizations l10n, String pillar) => switch (pillar) {
  'deen' => l10n.onboardingPillarDeen,
  'business' => l10n.onboardingPillarBusiness,
  'career' => l10n.onboardingPillarCareer,
  'health' => l10n.onboardingPillarHealth,
  'finance' => l10n.onboardingPillarFinance,
  'family' => l10n.onboardingPillarFamily,
  'growth' => l10n.onboardingPillarGrowth,
  _ => pillar,
};
