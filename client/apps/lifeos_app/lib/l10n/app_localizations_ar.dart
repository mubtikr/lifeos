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
  String get todayHighlight => 'أهم إنجاز اليوم';

  @override
  String get highlightTitle => 'أكمل تدفق المصادقة';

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
  String get retry => 'إعادة المحاولة';

  @override
  String get offlineBanner => 'غير متصل — يتم عرض البيانات المخزّنة';
}
