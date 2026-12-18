/// Locale-aware date/time formatting shared by the Future Self surfaces so
/// raw ISO strings never reach the UI (T-P6-08 Chapter 5).
library;

import 'package:material_ui/material_ui.dart';

/// Localized clock time using the active locale's numerals.
String formatFutureSelfClock(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: true,
    );

/// Localized medium civil date (for example "Thu, Dec 17").
String formatFutureSelfDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date);
