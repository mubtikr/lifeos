/// Feature-local bilingual copy for the Future Self Coach (TASK-404;
/// T-P2-02, T-W5-02, T-W5-03, T-P6-08 copy rewrite).
///
/// Kept inside `features/future_self/` so the shared `lib/l10n/*.arb` files
/// belong to other tasks (same convention as `memory_inspector_strings.dart`,
/// Doc 01 §8-11). All Arabic copy follows the T-P6-08 Chapter 5 fix table:
/// no calques, no passive errors, correct day/minute plurals, and no raw
/// English keys or ISO dates surfaced to the user.
library;

import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Future Self Coach copy in both supported languages.
class FutureSelfStrings {
  const FutureSelfStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory FutureSelfStrings.of(BuildContext context) => FutureSelfStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Screen header title.
  String get screenTitle => _t('Future Self', 'مستقبلك');

  /// Header shortcut that jumps to the Coach composer.
  String get askCoach => _t('Ask Coach', 'اسأل مرشدك');

  /// North Star card title.
  String get northStarTitle => _t('North Star', 'بوصلتك');

  /// Vision section label.
  String get visionLabel => _t('Vision', 'الرؤية');

  /// Anti-Vision section label (not the "الرؤية المضادة" calque).
  String get antiVisionLabel => _t('Anti-Vision', 'ما ترفض أن تصير إليه');

  /// Shown when no vision statement exists yet.
  String get noVision => _t(
    'No vision written yet — one sentence is enough.',
    'لم تكتب رؤيتك بعد — جملة واحدة تكفي.',
  );

  /// Shown when no anti-vision narrative exists yet.
  String get noAntiVision => _t(
    "You haven't named what you refuse to become yet.",
    'لم تحدد ما ترفض أن تصير إليه بعد.',
  );

  /// Identity statements section label.
  String get identityLabel => _t('Identity', 'عبارات الهوية');

  /// Shown when no identity statements exist.
  String get noIdentity => _t(
    'No identity statements yet.',
    'لم تضف عبارات هوية بعد.',
  );

  /// Active season label.
  String get seasonLabel => _t('Active season', 'الموسم النشط');

  /// Generic edit action.
  String get edit => _t('Edit', 'تعديل');

  /// Goal Tree card title.
  String get goalTreeTitle => _t('Goal Tree', 'شجرة الأهداف');

  /// Shown when the Goal Tree has no goals.
  String get noGoals => _t(
    'No goals yet — add the Boss Fight you are working on this season.',
    'أضف هدفك الأول — ما المعركة الكبرى التي تعمل عليها هذا الموسم؟',
  );

  /// Empty Goal Tree CTA.
  String get addFirstGoal => _t('Add your first goal', 'أضف هدفك الأول');

  /// Coach chat section title.
  String get coachTitle => _t('Coach', 'مرشدك');

  /// Coach chat empty hint.
  String get coachEmptyHint => _t(
    'Ask your coach about your week, or start with a suggestion.',
    'اسأل مدرّبك عن أسبوعك، أو ابدأ بأحد الاقتراحات.',
  );

  /// Starter prompt chips.
  List<String> get starterPrompts => isArabic
      ? const [
          'راجع أسبوعي',
          'خطّط لي جلسة التركيز القادمة',
          'على ماذا أركّز اليوم؟',
        ]
      : const [
          'Review my week',
          'Plan my next deep-work block',
          'What should I focus on today?',
        ];

  /// Chat input hint.
  String get coachInputHint => _t('Message your coach', 'اكتب رسالتك لمدرّبك…');

  /// Send button tooltip/label.
  String get send => _t('Send', 'أرسل');

  /// Stop button tooltip/label while streaming.
  String get stop => _t('Stop', 'إيقاف');

  /// Regenerate the last reply.
  String get regenerate => _t('Regenerate', 'أعد الصياغة');

  /// Load older messages from history.
  String get loadEarlier => _t('Load earlier messages', 'حمّل الرسائل الأقدم');

  /// Thread history sheet title.
  String get historyTitle => _t('Conversations', 'المحادثات');

  /// Thread history button tooltip.
  String get historyTooltip => _t('Conversation history', 'سجل المحادثات');

  /// New conversation action.
  String get newConversation => _t('New conversation', 'محادثة جديدة');

  /// Untitled thread fallback.
  String get untitledConversation =>
      _t('Untitled conversation', 'محادثة بلا عنوان');

  /// Thread list empty state.
  String get noConversations => _t(
    'No saved conversations yet.',
    'لا محادثات محفوظة بعد.',
  );

  /// Delete conversation action.
  String get deleteConversation => _t('Delete conversation', 'احذف المحادثة');

  /// Generic close action.
  String get close => _t('Close', 'إغلاق');

  /// Streaming indicator.
  String get streamingHint => _t('Coach is replying…', 'يرد مرشدك الآن…');

  /// Typing (awaiting first token) indicator.
  String get typingHint => _t('Coach is thinking…', 'يفكّر مرشدك الآن…');

  /// Shown after the user stops a reply.
  String get stoppedNote => _t(
    'Reply stopped. You can regenerate it.',
    'تم إيقاف الرد. يمكنك إعادة توليده.',
  );

  /// Context chip for the active season.
  String contextSeason(String season) => _t(
    'Context · Active season: $season',
    'السياق · الموسم النشط: $season',
  );

  /// Small status that this conversation is persisted.
  String get conversationSaved => _t('Conversation saved', 'المحادثة محفوظة');

  /// Loading face caption.
  String get loading => _t('Loading your Future Self…', 'جارٍ تحميل مستقبلك…');

  /// Empty face title (Doc 01 §8-3.2: guidance + one clear CTA).
  String get emptyTitle => _t(
    'Your Future Self starts with one sentence.',
    'مستقبلك يبدأ بجملة واحدة.',
  );

  /// Empty face message.
  String get emptyMessage => _t(
    'Write your vision and what you refuse to become — your goals gather '
        'here.',
    'اكتب رؤيتك وما ترفض أن تصير إليه، وستجمع أهدافك هنا.',
  );

  /// Empty face primary CTA.
  String get writeNorthStar => _t('Write your North Star', 'اكتب بوصلتك');

  /// Refresh label.
  String get refresh => _t('Refresh', 'تحديث');

  /// Offline banner copy.
  String get offlineBanner => _t(
    'Showing saved data — reconnecting…',
    'أنت غير متصل — نعرض بياناتك المحفوظة ونحاول الاتصال.',
  );

  /// Error face title.
  String get errorTitle => _t(
    "Couldn't load your Future Self",
    'تعذّر تحميل مستقبلك',
  );

  /// Generic snapshot error copy (never misattributes to the coach).
  String get errorMessage => _t(
    "Couldn't load your data. Check your connection and try again.",
    'تعذّر تحميل بياناتك. تحقّق من اتصالك ثم أعد المحاولة.',
  );

  /// Error copy for a snapshot load classified by [kind].
  String snapshotErrorFor(
    FutureSelfFailureKind? kind, {
    int? retryAfterSeconds,
    DateTime? resetsAt,
    String? retryAtLabel,
  }) {
    switch (kind) {
      case FutureSelfFailureKind.offline:
        return _t(
          "You're offline. Check your connection and try again.",
          'أنت غير متصل. تحقّق من اتصالك ثم أعد المحاولة.',
        );
      case FutureSelfFailureKind.quota:
        return _quotaError(retryAfterSeconds, resetsAt, retryAtLabel);
      case FutureSelfFailureKind.serviceUnavailable:
        return _t(
          'The service is briefly unavailable. Try again in a moment.',
          'الخدمة غير متاحة مؤقتًا. أعد المحاولة بعد قليل.',
        );
      case FutureSelfFailureKind.validation:
      case FutureSelfFailureKind.notFound:
      case FutureSelfFailureKind.server:
      case FutureSelfFailureKind.unexpected:
      case FutureSelfFailureKind.cancelled:
      case null:
        return errorMessage;
    }
  }

  /// Coach send error title.
  String get coachErrorTitle => _t("Couldn't send", 'تعذّر الإرسال');

  /// Coach send error copy classified by [kind].
  String coachErrorFor(
    FutureSelfFailureKind? kind, {
    int? retryAfterSeconds,
    DateTime? resetsAt,
    String? retryAtLabel,
  }) {
    switch (kind) {
      case FutureSelfFailureKind.offline:
        return _t(
          "You're offline. Reconnect and send again.",
          'أنت غير متصل. أعد الاتصال ثم أرسل رسالتك.',
        );
      case FutureSelfFailureKind.quota:
        return _quotaError(retryAfterSeconds, resetsAt, retryAtLabel);
      case FutureSelfFailureKind.serviceUnavailable:
        return _t(
          'The coach service is taking a breather. Try again shortly.',
          'خدمة المرشد غير متاحة مؤقتًا. أعد المحاولة بعد قليل.',
        );
      case FutureSelfFailureKind.validation:
        return _t(
          "That message couldn't be sent. Check it and try again.",
          'تعذّر إرسال رسالتك. راجعها ثم أعد المحاولة.',
        );
      case FutureSelfFailureKind.notFound:
        return _t(
          'This conversation is no longer available. Start a new one.',
          'لم تعد هذه المحادثة متاحة. ابدأ محادثة جديدة.',
        );
      case FutureSelfFailureKind.cancelled:
        return stoppedNote;
      case FutureSelfFailureKind.server:
      case FutureSelfFailureKind.unexpected:
      case null:
        return _t(
          "We couldn't send your message. Try again.",
          'عذرًا، لم نتمكن من إرسال رسالتك. أعد المحاولة.',
        );
    }
  }

  String _quotaError(
    int? retryAfterSeconds,
    DateTime? resetsAt,
    String? retryAtLabel,
  ) {
    final base = _t(
      "You've reached today's coach limit.",
      'وصلت إلى حد المرشد اليومي.',
    );
    if (retryAtLabel != null && retryAtLabel.isNotEmpty) {
      return '$base ${retryAt(retryAtLabel)}';
    }
    final seconds = retryAfterSeconds;
    if (seconds != null && seconds > 0) {
      final minutes = (seconds / 60).ceil();
      return '$base ${retryInMinutes(minutes)}';
    }
    if (resetsAt != null) {
      final clock =
          '${resetsAt.hour.toString().padLeft(2, '0')}:'
          '${resetsAt.minute.toString().padLeft(2, '0')}';
      return '$base ${retryAt(clock)}';
    }
    return base;
  }

  /// "Try again at HH:mm".
  String retryAt(String time) =>
      _t('Try again at $time.', 'أعد المحاولة عند $time.');

  /// "Try again in N min" with Arabic minute agreement.
  String retryInMinutes(int minutes) {
    if (!isArabic) {
      return 'Try again in $minutes min.';
    }
    final unit = switch (minutes) {
      1 => 'دقيقة واحدة',
      2 => 'دقيقتين',
      >= 3 && <= 10 => '$minutes دقائق',
      _ => '$minutes دقيقة',
    };
    return 'أعد المحاولة خلال $unit.';
  }

  /// Retry action label.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Acquisition ROI card title.
  String get acquisitionRoiTitle => _t('Acquisition ROI', 'هل يستحق الشراء؟');

  /// Deep link into Knowledge Library.
  String get exploreInKnowledge =>
      _t('Explore in Knowledge', 'استكشف في المعرفة');

  /// Free option row label.
  String get freeOption => _t('Free', 'مجاني');

  /// Paid option row label.
  String get paidOption => _t('Best value', 'أفضل خيار مدفوع القيمة');

  /// Budget check row label.
  String get budgetCheck => _t('Budget check', 'أثر الشراء على ميزانيتك');

  /// Weekly Scorecard card title.
  String get weeklyScorecardTitle => _t('Weekly Life Review', 'مراجعة أسبوعك');

  /// Memory Strip line inside the Weekly Scorecard (plural-aware).
  String memoryStripDays(int days) {
    if (!isArabic) {
      return 'Memory Strip · $days ${days == 1 ? 'day' : 'days'}';
    }
    final unit = switch (days) {
      1 => 'يوم واحد',
      2 => 'يومان',
      >= 3 && <= 10 => '$days أيام',
      _ => '$days يومًا',
    };
    return 'ذكريات هذا الأسبوع · $unit';
  }

  /// Localized week range label for a scorecard week start.
  String weekOf(String dateLabel) =>
      _t('Week of $dateLabel', 'أسبوع $dateLabel');

  /// "Review my week" prompt used by the scorecard link.
  String get askAboutReview =>
      _t('Ask about this review', 'اسأل عن هذه المراجعة');

  /// Supervisor proposal card title fallback.
  String get supervisorProposalTitle =>
      _t('Supervisor Proposal', 'مقترح من المشرف');

  /// Supervisor proposal approval note.
  String get supervisorPhaseNote => _t(
    'Changes only apply after your approval.',
    'لن يُضاف شيء إلى تقويمك قبل موافقتك.',
  );

  /// Supervisor proposal status chip when the wire carries a settled status.
  String proposalStatus(String status) => switch (status.toLowerCase()) {
    'approved' => _t('Approved', 'تمت الموافقة'),
    'dismissed' => _t('Dismissed', 'تم التجاهل'),
    'shifted' => _t('Shifted', 'تم تغيير الوقت'),
    'expired' => _t('Expired', 'انتهت الصلاحية'),
    _ => _t('Awaiting your approval', 'بانتظار موافقتك'),
  };

  /// MCP approval card title.
  String get mcpApprovalTitle =>
      _t('MCP tool approval', 'طلب موافقة على أداة MCP');

  /// MCP read-only descriptor.
  String get mcpReadOnlyBadge => _t('Read-only', 'للقراءة فقط');

  /// MCP server row label.
  String get mcpServer => _t('Server', 'الخادم');

  /// MCP tool row label.
  String get mcpTool => _t('Tool', 'الأداة');

  /// MCP arguments row label.
  String get mcpArguments => _t('Arguments', 'المدخلات (JSON)');

  /// MCP approval note for write tools.
  String get mcpApprovalNote => _t(
    'Approval-gated write — nothing runs until you approve.',
    'سينفّذ هذا الإجراء كتابةً في الخارج — راجع التفاصيل ثم وافق أو ارفض.',
  );

  /// MCP read-only note.
  String get mcpReadOnlyNote => _t(
    'Read-only tool — no changes are made.',
    'أداة للقراءة فقط — لا تُجري أي تغييرات.',
  );

  /// MCP confirmed state.
  String get mcpConfirmed => _t('Approved.', 'تمت الموافقة.');

  /// MCP denied state.
  String get mcpDenied =>
      _t('Denied. Nothing ran.', 'تم الرفض. لم يُنفَّذ شيء.');

  /// MCP expired state.
  String get mcpExpired => _t(
    'This approval expired. Ask your coach again.',
    'انتهت صلاحية هذا الطلب. اطلبه من مرشدك مرة أخرى.',
  );

  /// Confirm action.
  String get confirm => _t('Confirm', 'تأكيد');

  /// Deny action.
  String get deny => _t('Deny', 'رفض');

  /// Calm inline action failure copy.
  String get actionFailed => _t(
    'That action didn’t go through. Try again.',
    'تعذّر تنفيذ الإجراء. أعد المحاولة.',
  );

  /// Weekly review action label.
  String get runWeeklyReview => _t('Run weekly review', 'شغّل مراجعة الأسبوع');

  /// Weekly review running state.
  String get weeklyReviewRunning =>
      _t('Preparing your weekly review…', 'نجهّز مراجعة أسبوعك…');

  /// Weekly review ready state.
  String get weeklyReviewReady =>
      _t('Your weekly review is ready.', 'مراجعة أسبوعك جاهزة.');

  /// Weekly review deferred state.
  String get weeklyReviewDeferred => _t(
    'Your weekly review is queued.',
    'مراجعة أسبوعك في الانتظار.',
  );

  /// Weekly review deferred with quota usage.
  String weeklyReviewQuota(String percent) => _t(
    'Coach quota is full right now ($percent% used).',
    'حصة المرشد ممتلئة الآن (استُخدم $percent٪).',
  );

  /// Weekly review failure copy.
  String get weeklyReviewError => _t(
    "Weekly review couldn't run right now. Try again.",
    'تعذّر تشغيل مراجعة الأسبوع الآن. أعد المحاولة.',
  );

  /// Quota indicator when remaining/limit is known.
  String quotaRemaining(int remaining, int limit) => _t(
    'Coach quota · $remaining of $limit left today',
    'حصة المرشد · بقي $remaining من $limit اليوم',
  );

  /// Quota indicator when only a percentage is known.
  String quotaUsed(String percent) => _t(
    'Coach quota · $percent% used today',
    'حصة المرشد · استُخدم $percent٪ اليوم',
  );

  /// Quota reset time suffix.
  String quotaResets(String time) => _t('Resets at $time', 'يتجدد عند $time');

  /// Editor: North Star sheet title.
  String get editNorthStarTitle => _t('Edit North Star', 'عدّل بوصلتك');

  /// Editor: Goals sheet title.
  String get editGoalsTitle => _t('Edit Goal Tree', 'عدّل شجرة الأهداف');

  /// Editor: anti-vision input hint.
  String get antiVisionHint => _t(
    'What do you refuse to become?',
    'ما الذي ترفض أن تصير إليه؟',
  );

  /// Editor: per-pillar vision label/hint.
  String visionForPillar(String pillarLabel) =>
      _t('Vision · $pillarLabel', 'الرؤية · $pillarLabel');

  /// Editor: identity statements hint.
  String get identityHint =>
      _t('One per line — "I am …"', 'سطر لكل عبارة — «أنا …»');

  /// Editor: active season hint.
  String get activeSeasonHint =>
      _t('e.g. Business Launch Season', 'مثال: موسم إطلاق العمل');

  /// Editor: save action.
  String get save => _t('Save', 'احفظ');

  /// Editor: saving state.
  String get saving => _t('Saving…', 'جارٍ الحفظ…');

  /// Editor: cancel action.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Editor validation: at least one North Star field.
  String get validationNorthStar => _t(
    'Add at least one vision, anti-vision or identity line.',
    'أضف رؤية أو ما ترفض أن تصير إليه أو عبارة هوية واحدة على الأقل.',
  );

  /// Editor validation: boss fight count.
  String get validationBossFights => _t(
    'Add between 1 and 3 Boss Fights.',
    'أضف من معركة كبرى إلى ثلاث معارك.',
  );

  /// Editor validation: every goal needs a title.
  String get validationGoalTitle =>
      _t('Give every goal a title.', 'اكتب عنوانًا لكل هدف.');

  /// Editor: boss fight row label.
  String get bossFightLabel => _t('Boss Fight', 'المعركة الكبرى');

  /// Editor: daily lever row label.
  String get dailyLeverLabel => _t('Daily Lever', 'الرافعة اليومية');

  /// Editor: add boss fight.
  String get addBossFight => _t('Add Boss Fight', 'أضف معركة كبرى');

  /// Editor: add daily lever.
  String get addDailyLever => _t('Add Daily Lever', 'أضف رافعة يومية');

  /// Editor: remove row.
  String get remove => _t('Remove', 'احذف');

  /// Editor: goal title hint.
  String get goalTitleHint => _t('Goal title', 'عنوان الهدف');

  /// Editor: parent selector label.
  String get parentLabel => _t('Supports', 'تدعم');

  /// Editor: save failure copy.
  String saveFailed(FutureSelfFailureKind? kind) => switch (kind) {
    FutureSelfFailureKind.offline => _t(
      "You're offline. Reconnect and save again.",
      'أنت غير متصل. أعد الاتصال ثم احفظ.',
    ),
    FutureSelfFailureKind.serviceUnavailable => _t(
      'Saving is briefly unavailable. Try again in a moment.',
      'الحفظ غير متاح مؤقتًا. أعد المحاولة بعد قليل.',
    ),
    FutureSelfFailureKind.validation => _t(
      "Some fields weren't accepted. Check them and try again.",
      'لم تُقبل بعض الحقول. راجعها ثم أعد المحاولة.',
    ),
    _ => _t(
      "Your changes didn't save. Try again.",
      'لم تُحفظ تغييراتك. أعد المحاولة.',
    ),
  };

  /// Unknown future card fallback label (never leaks the raw kind key).
  String unknownCard() => _t('Unsupported card', 'بطاقة غير معروفة');

  /// Pillar display label for [key].
  String pillar(String key) => switch (key) {
    'deen' => _t('Deen', 'الدين'),
    'business' => _t('Business', 'الأعمال'),
    'career' => _t('Career', 'المسار المهني'),
    'health' => _t('Health', 'الصحة'),
    'finance' => _t('Finance', 'المال'),
    'family' => _t('Family', 'العائلة'),
    'growth' => _t('Knowledge', 'المعرفة والنمو'),
    _ => _t('Other', 'أخرى'),
  };
}
