/// Feature-local bilingual copy for the Memory Filmstrip (T-W5-02, T-P6-08
/// Chapter 5 §6.3 fixes). Kept inside the feature so shared ARB ownership
/// stays with the localization pipeline task.
library;

import 'package:material_ui/material_ui.dart';

/// Memory Filmstrip copy in English and Arabic, aware of the active range.
class FilmstripStrings {
  const FilmstripStrings._({required this.isArabic, required this.isMonth});

  /// Resolves copy for the active locale and [range] (`week` or `month`).
  factory FilmstripStrings.of(BuildContext context, {String range = 'week'}) =>
      FilmstripStrings._(
        isArabic: Localizations.localeOf(context).languageCode == 'ar',
        isMonth: range == 'month',
      );

  /// Whether Arabic copy is active.
  final bool isArabic;

  /// Whether the month range is selected.
  final bool isMonth;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Strip title for the active range.
  String get title => isMonth
      ? _t('This month in memories', 'ذكريات هذا الشهر')
      : _t('This week in memories', 'ذكريات هذا الأسبوع');

  /// Week range toggle label.
  String get weekLabel => _t('Week', 'أسبوع');

  /// Month range toggle label.
  String get monthLabel => _t('Month', 'شهر');

  /// Empty strip guidance (Arabic rewrite: no negative opening, clear CTA).
  String get emptyMessage => isMonth
      ? _t(
          'No memories yet. Close each day with one sentence — they gather '
              'here.',
          'اختم يومك بجملة واحدة، وستجمع ذكريات شهرك هنا.',
        )
      : _t(
          'No memories yet. Close each day with one sentence — they gather '
              'here.',
          'اختم يومك بجملة واحدة، وستجمع ذكريات أسبوعك هنا.',
        );

  /// Empty strip CTA that opens the Evening memory step.
  String get addTodayMemory => _t("Add today's memory", 'أضف ذكرى اليوم');

  /// Offline cached strip banner.
  String get offlineMessage => isMonth
      ? _t(
          'Showing your saved month.',
          'أنت غير متصل — نعرض شهرك المحفوظ.',
        )
      : _t(
          'Showing your saved week.',
          'أنت غير متصل — نعرض أسبوعك المحفوظ.',
        );

  /// Error face title.
  String get errorTitle => isMonth
      ? _t("The month didn't load.", 'تعذّر تحميل شهرك')
      : _t("The week didn't load.", 'تعذّر تحميل أسبوعك');

  /// Error face recovery copy.
  String get errorMessage => _t(
    'Check your connection and try again.',
    'تحقّق من اتصالك ثم أعد المحاولة.',
  );

  /// Retry action.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Today marker label.
  String get today => _t('Today', 'اليوم');

  /// Day sheet empty copy.
  String get emptyDay => _t('No memory for this day.', 'لا ذكرى لهذا اليوم.');

  /// Energy rating label.
  String get energyLabel => _t('Energy', 'الطاقة');

  /// Focus rating label.
  String get focusLabel => _t('Focus', 'التركيز');

  /// Accessible rating label, e.g. "Energy 4 of 5".
  String rating(String label, int value) =>
      _t('$label $value of 5', '$label $value من 5');

  /// Honest photo-attached note (backend exposes the object key only).
  String get photoAttached => _t('Photo attached', 'صورة مرفقة');

  /// Photo semantic label.
  String get photoLabel => _t('Memory photo', 'صورة الذكرى');

  /// Close sheet action.
  String get close => _t('Close', 'إغلاق');
}
