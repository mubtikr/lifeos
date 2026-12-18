/// Locale normalization for the LifeOS en/ar localization layer.
///
/// LifeOS ships English and Arabic only. Every variant of Arabic (`ar`,
/// `ar_EG`, `ar_SA`, …) normalizes to bare `ar` so `intl` keeps Western
/// digits (`0–9`) per the Arabic style guide digit policy.
library;

import 'package:material_ui/material_ui.dart';

/// Normalizes a [Locale]'s language code to one of the supported codes.
String normalizedLanguageCode(Locale locale) =>
    locale.languageCode == 'ar' ? 'ar' : 'en';

/// Normalizes a [Locale] to a supported bare locale (`en` or `ar`).
Locale normalizedLocale(Locale locale) =>
    Locale(normalizedLanguageCode(locale));
