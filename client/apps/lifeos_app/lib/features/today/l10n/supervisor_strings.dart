/// Shared bilingual copy for the AI Calendar Supervisor surfaces (TASK-502;
/// Doc 02 §2.4, Doc 01 §5-17.3, §6B-24).
///
/// Kept inside `lib/features/today/` so the TASK-502 Allowed PR Scope stays
/// exact (shared ARB files live outside it) — same convention as
/// `future_self_strings.dart` and `war_room_strings.dart` (Doc 01 §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact Supervisor copy in both supported languages.
class SupervisorStrings {
  const SupervisorStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory SupervisorStrings.of(BuildContext context) => SupervisorStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ------------------------------------------------------------- Sheet copy

  /// Sheet header title.
  String get sheetTitle => _t('Schedule proposals', 'مقترحات الجدولة');

  /// Card position indicator ("1 of 3").
  String proposalPosition(int index, int total) =>
      _t('$index of $total', '$index من $total');

  /// Primary approve CTA (the viewport's single Dawn Gold button).
  String get approveAndAdd =>
      _t('Approve & Add to Calendar', 'موافقة وإضافة إلى التقويم');

  /// Shift-time action label.
  String get shiftTime => _t('Shift Time', 'تغيير الوقت');

  /// Compact approve label for plan rows and the War Room queue row.
  String get approve => _t('Approve', 'موافقة');

  /// Compact shift label for the War Room queue row.
  String get shiftShort => _t('Shift', 'نقل');

  /// Dismiss action label.
  String get dismiss => _t('Dismiss', 'تجاهل');

  /// Sheet close label.
  String get close => _t('Close', 'إغلاق');

  /// Calm copy when an approve / shift / dismiss call fails.
  String get actionFailed => _t(
    'That action didn’t go through. Try again.',
    'لم يكتمل الإجراء. حاول مرة أخرى.',
  );

  /// Loading caption above the shimmer skeleton.
  String get loadingCaption => _t(
    'Loading schedule proposals…',
    'جارٍ تحميل مقترحات الجدولة…',
  );

  /// Empty face title (Doc 01 §8-9.2).
  String get emptyTitle => _t(
    'No schedule proposals right now',
    'لا توجد مقترحات جدولة الآن',
  );

  /// Empty face guidance.
  String get emptyMessage => _t(
    'The Supervisor proposes times when your actions need a slot — '
        'nothing is waiting on you.',
    'يقترح المشرف أوقاتًا عندما تحتاج أعمالك إلى فتحة زمنية — '
        'لا شيء ينتظر منك.',
  );

  /// Empty face CTA.
  String get rebalanceCta => _t('Rebalance my day', 'أعد ترتيب يومي');

  /// Quiet 1-tap rebalance action (sheet header + War Room queue header).
  String get rebalanceQuick =>
      _t('1-tap Rebalance', 'إعادة ترتيب اليوم بنقرة واحدة');

  /// Rebalance plan view title.
  String get rebalancePlanTitle =>
      _t('Day Rebalance Plan', 'خطة إعادة ترتيب اليوم');

  /// Calm copy when the rebalance endpoint reports nothing to move.
  String get rebalanceNone => _t(
    'Nothing to rebalance — today still fits.',
    'لا يوجد ما يُعاد ترتيبه — يومك يتّسع.',
  );

  /// Fallback trigger copy when the API returns no reason.
  String get rebalanceTriggeredDefault => _t(
    'A collision or low energy moved today’s blocks.',
    'تعارض أو طاقة منخفضة حرّك فترات اليوم.',
  );

  /// Plan view guidance.
  String get rebalanceShiftHint => _t(
    'Approve a shifted slot to add it to your calendar.',
    'وافق على الفترة المُنقولة لإضافتها إلى تقويمك.',
  );

  /// Quiet failure copy when a rebalance request fails.
  String get rebalanceFailed => _t(
    'Rebalance couldn’t run right now. Try again.',
    'تعذّر تشغيل إعادة الترتيب الآن. حاول لاحقًا.',
  );

  /// Quiet action returning from the plan view to the proposal stack.
  String get backToProposals => _t('Back to proposals', 'عودة إلى المقترحات');

  /// Offline/Cached banner copy.
  String get offlineBanner => _t(
    'Showing cached proposals — you’re offline',
    'تُعرض المقترحات المخزّنة — أنت غير متصل',
  );

  /// Error face title (calm, no status codes).
  String get errorTitle => _t(
    'Couldn’t load proposals',
    'تعذّر تحميل المقترحات',
  );

  /// Error face message.
  String get errorMessage => _t(
    'Your schedule proposals didn’t load. Your calendar is unchanged — '
        'try again.',
    'لم تُحمّل مقترحات جدولتك. تقويمك لم يتغيّر — حاول مرة أخرى.',
  );

  /// Retry label.
  String get retry => _t('Retry', 'إعادة المحاولة');

  /// Heading for the ranked alternative slots attached to a proposal.
  String get alternativeSlots => _t('Alternative times', 'أوقات بديلة');

  /// Accessible hint that a proposed slot overlaps another event.
  String get conflictNotice =>
      _t('This slot overlaps another event.', 'تتعارض هذه الفترة مع موعد آخر.');

  /// Explanation when no writable calendar is connected.
  String get noCalendarNotice => _t(
    'No writable calendar is connected yet.',
    'لم يُربط تقويم قابل للكتابة بعد.',
  );

  /// CTA that opens the calendar connectors settings.
  String get connectCalendar => _t('Connect a calendar', 'اربط تقويمًا');

  /// Calm confirmation after shifting a proposal to its next slot.
  String get shiftedToNextSlot =>
      _t('Moved to the next best slot.', 'نُقل إلى أفضل فترة تالية.');

  /// Quiet action to undo the last optimistic change when the backend
  /// rejected it (the queue restores the previous proposal automatically).
  String get changeReverted =>
      _t('Change reverted — the proposal is back.', 'أُعيد المقترح إلى مكانه.');

  /// Semantics label announcing that a proposal action is in flight.
  String get actionInFlight =>
      _t('Updating the proposal…', 'جارٍ تحديث المقترح…');

  // --------------------------------------------------- Today Home banner

  /// Supervisor summary row inside the collapsible triage banner.
  String supervisorSummary(int count) => count == 1
      ? _t('1 schedule proposal to review', 'مقترح جدولة واحد للمراجعة')
      : _t(
          '$count schedule proposals to review',
          '$count مقترح جدولة للمراجعة',
        );

  // ------------------------------------------------ Future Self chat card

  /// Quiet row on an unbound coach card that opens the triage sheet.
  String get reviewInToday => _t('Review in Today', 'راجع في اليوم');

  // ------------------------------------------------------- War Room queue

  /// War Room inspector queue card title.
  String get queueTitle =>
      _t('Supervisor Schedule Queue', 'قائمة جدولة المشرف');

  /// Calm empty line when no proposal is waiting.
  String get queueEmpty => _t(
    'Queue clear — the Supervisor is quiet.',
    'القائمة فارغة — المشرف هادئ.',
  );

  // ------------------------------------------------------ Canvas proposed

  /// Heading above the proposed-slot chips on the War Room day timeline.
  String get canvasProposedLabel => _t('Proposed slots', 'الفترات المقترحة');

  /// Semantics label for an approved (scheduled) chip.
  String get canvasApprovedSemantics =>
      _t('Added to calendar', 'أُضيفت إلى التقويم');

  /// Semantics label for a pending chip.
  String get canvasPendingSemantics =>
      _t('Pending approval', 'بانتظار الموافقة');

  // ------------------------------------------------------------- Rationale

  /// Clear rationale copy: the backend's rationale verbatim when present,
  /// otherwise a localized fallback keyed by the cognitive profile
  /// (Doc 02 §2.4.14 — never raw field codes).
  String rationaleCopy({String? rationale, String? cognitiveProfile}) {
    final backend = rationale?.trim();
    if (backend != null && backend.isNotEmpty) return backend;
    return switch (cognitiveProfile) {
      'deep_creative' => _t(
        'Chosen in a deep-focus window — your clearest energy of the day.',
        'اختيرت في نافذة تركيز عميق — أوضح طاقة لديك في اليوم.',
      ),
      'operational_work' => _t(
        'Chosen in a steady work window for quick operational tasks.',
        'اختيرت في نافذة عمل ثابتة للمهام التشغيلية السريعة.',
      ),
      'light_admin' => _t(
        'Chosen in a light admin window that needs little focus.',
        'اختيرت في نافذة إدارية خفيفة لا تحتاج تركيزًا كبيرًا.',
      ),
      'physical_errand' => _t(
        'Chosen in a low-energy afternoon gap — ideal for errands.',
        'اختيرت في فجوة عصرية منخفضة الطاقة — مثالية للمشاوير.',
      ),
      'social_relational' => _t(
        'Chosen in an evening window that fits family and connection.',
        'اختيرت في نافذة مسائية تناسب العائلة والتواصل.',
      ),
      _ => _t(
        'Suggested in your next free focus window.',
        'مقترحة في أول فجوة تركيز متاحة لك.',
      ),
    };
  }

  // ----------------------------------------------------------- Slot label

  /// Formats the proposed slot in local time as `Thu 16:15–17:15` with a
  /// localized weekday (rendered through `LifeOsTabularText`). The clock range
  /// is wrapped in a left-to-right isolate so RTL Arabic keeps `start–end`
  /// visual order.
  String slotLabel(DateTime start, DateTime end) {
    final from = start.toLocal();
    final to = end.toLocal();
    return '${weekdayShort(from.weekday)} '
        '\u2066${clock(from)}–${clock(to)}\u2069';
  }

  /// 24-hour clock label (`HH:mm`).
  String clock(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }

  /// Localized short weekday name (1 = Monday .. 7 = Sunday).
  String weekdayShort(int weekday) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    final index = weekday - 1;
    if (index < 0 || index > 6) return '';
    return isArabic ? ar[index] : en[index];
  }
}
