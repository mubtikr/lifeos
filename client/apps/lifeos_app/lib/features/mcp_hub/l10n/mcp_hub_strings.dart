/// Feature-local bilingual copy for the MCP hub (EN/AR).
library;

import 'package:flutter/widgets.dart';

/// Exact MCP hub, goal binding wizard and live goal progress copy.
class McpHubStrings {
  const McpHubStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory McpHubStrings.of(BuildContext context) => McpHubStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Direct construction for pure copy tests.
  const McpHubStrings.forLanguage({required this.isArabic});

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  String _arCount(int count, String one, String two, String few, String many) {
    if (count == 1) return one;
    if (count == 2) return two;
    final mod = count % 100;
    if (mod >= 3 && mod <= 10) return few;
    return many;
  }

  // ----------------------------------------------------------------- Shared

  /// Shared retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Shared delete label.
  String get delete => _t('Delete', 'احذف');

  /// Shared next label.
  String get next => _t('Next', 'التالي');

  /// Shared back label.
  String get back => _t('Back', 'عودة');

  /// Loading copy for the hub.
  String get loading => _t('Loading your MCP hub…', 'جارٍ تحميل مركز MCP…');

  /// Generic action failure copy.
  String get actionFailed => _t(
    'Couldn’t complete that step. Try again.',
    'تعذّر إكمال الخطوة. أعد المحاولة.',
  );

  // -------------------------------------------------------------- Overview

  /// Hub title inside Connectors & Settings.
  String get title => _t('MCP Hub', 'مركز MCP');

  /// Hub subtitle.
  String get subtitle => _t(
    'Connect remote or Mac-local tools, bind them to a goal, and keep '
        'progress visible without leaving LifeOS.',
    'اربط أدوات بعيدة أو محلية على Mac بهدفك، وتابع تقدمك دون مغادرة LifeOS.',
  );

  /// Error title.
  String get errorTitle =>
      _t('Couldn’t load your MCP hub', 'تعذّر تحميل مركز MCP');

  /// Error message.
  String get errorMessage => _t(
    'Check your connection and try again. Your saved bindings stay safe.',
    'تحقق من اتصالك ثم أعد المحاولة. روابطك المحفوظة في أمان.',
  );

  /// Empty hub title.
  String get emptyTitle => _t('No MCP servers yet', 'لا خوادم MCP بعد');

  /// Empty hub message.
  String get emptyMessage => _t(
    'Add a remote server or a Mac-local bridge to discover read-only tools '
        'and approval-gated write tools.',
    'أضف خادماً بعيداً أو جسر Mac محلياً لاكتشاف أدوات القراءة وأدوات '
        'الكتابة التي تتطلب موافقتك.',
  );

  /// Add server CTA.
  String get addServer => _t('Add server', 'أضف خادماً');

  /// Remote transport caption.
  String get transportRemote => _t('Remote server', 'خادم بعيد');

  /// Mac-local transport caption.
  String get transportMacLocal => _t('Mac local bridge', 'جسر Mac محلي');

  /// Online status pill.
  String get statusOnline => _t('Online', 'متصل');

  /// Mac-asleep status pill.
  String get statusMacAsleep => _t('Mac asleep', 'Mac في وضع النوم');

  /// Offline status pill.
  String get statusOffline => _t('Offline', 'غير متصل');

  // --------------------------------------------------------------- Servers

  /// Subscriptions toggle label.
  String get subscriptionsLabel =>
      _t('Listen for server updates', 'اشترك في تحديثات الخادم');

  /// Subscriptions toggle helper.
  String get subscriptionsHelper => _t(
    'Opt in to subscriptions/listen so the server can push changes.',
    'فعّل الاستماع ليرسل الخادم التحديثات تلقائياً.',
  );

  /// Subscriptions enabled snackbar.
  String get subscriptionsEnabled =>
      _t('Listening for updates.', 'بدأ الاستماع للتحديثات.');

  /// Subscriptions disabled snackbar.
  String get subscriptionsDisabled =>
      _t('Update listening paused.', 'توقف الاستماع للتحديثات.');

  /// Subscriptions failure snackbar.
  String get subscriptionsFailed => _t(
    'Couldn’t update listening. Try again.',
    'تعذّر تحديث الاستماع. أعد المحاولة.',
  );

  /// Refresh tools CTA.
  String get discoverTools => _t('Refresh tools', 'حدّث الأدوات');

  /// Tools count.
  String toolsCount(int count) => _t(
    count == 1 ? '1 tool' : '$count tools',
    _arCount(count, 'أداة واحدة', 'أداتان', '$count أدوات', '$count أداة'),
  );

  /// Empty tools title.
  String get toolsEmptyTitle =>
      _t('No tools discovered yet', 'لم نكتشف أدوات بعد');

  /// Empty tools message.
  String get toolsEmptyMessage => _t(
    'Refresh tools to see what this server exposes.',
    'حدّث الأدوات لترى ما يقدمه هذا الخادم.',
  );

  /// Discover success snackbar.
  String get toolsRefreshed => _t('Tools refreshed.', 'حدّثت قائمة الأدوات.');

  /// Discover failure snackbar.
  String get toolsRefreshFailed => _t(
    'Couldn’t refresh tools. Check the server and try again.',
    'تعذّر تحديث الأدوات. تحقق من الخادم ثم أعد المحاولة.',
  );

  /// Read-only tool badge.
  String get badgeReadOnly => _t('Read-only', 'للقراءة فقط');

  /// Approval-gated tool badge.
  String get badgeApprovalGated => _t('Approval-gated', 'تتطلب موافقة');

  /// Fallback tool description.
  String get toolNoDescription => _t(
    'No description from the server yet.',
    'لا وصف لهذه الأداة من الخادم.',
  );

  /// Delete server action tooltip.
  String get deleteServer => _t('Delete server', 'احذف الخادم');

  /// Delete server confirmation title.
  String get deleteServerTitle => _t('Delete this server?', 'حذف الخادم؟');

  /// Delete server confirmation message.
  String get deleteServerMessage => _t(
    'Its tools and bound goals leave the MCP hub. You can add it again later.',
    'تختفي أدواته والأهداف المرتبطة به من مركز MCP. '
        'يمكنك إضافته مجدداً لاحقاً.',
  );

  /// Delete server confirm button.
  String get deleteServerConfirm => _t('Delete server', 'احذف الخادم');

  /// Server deleted snackbar.
  String get serverDeleted => _t('Server deleted.', 'حذفت الخادم.');

  /// Server delete failure snackbar.
  String get serverDeleteFailed => _t(
    'Couldn’t delete the server. Try again.',
    'تعذّر حذف الخادم. أعد المحاولة.',
  );

  /// Add server form title.
  String get addServerTitle => _t('Add MCP server', 'إضافة خادم MCP');

  /// Add server form intro.
  String get addServerIntro => _t(
    'Connect a remote endpoint by URL or register the Mac-local bridge.',
    'اربط خادماً بعيداً عبر عنوان URL أو سجّل جسر Mac المحلي.',
  );

  /// Server name field label.
  String get serverNameLabel => _t('Server name', 'اسم الخادم');

  /// Server name hint.
  String get serverNameHint => _t('e.g. Chess coach', 'مثال: مدرب الشطرنج');

  /// Server name validation.
  String get serverNameRequired =>
      _t('Enter a name for the server.', 'اكتب اسماً للخادم.');

  /// Transport field label.
  String get transportLabel => _t('Connection type', 'نوع الاتصال');

  /// Endpoint field label.
  String get endpointLabel => _t('Server URL', 'عنوان URL للخادم');

  /// Endpoint hint.
  String get endpointHint =>
      _t('https://example.com/mcp', 'ألصق عنوان الخادم هنا');

  /// Endpoint validation.
  String get endpointRequired =>
      _t('Enter the server URL.', 'اكتب عنوان URL للخادم.');

  /// Mac command field label.
  String get commandLabel => _t('Mac bridge command', 'أمر جسر Mac');

  /// Mac command hint.
  String get commandHint =>
      _t('Path to the local Mac bridge', 'المسار إلى أداة جسر Mac');

  /// Optional token field label.
  String get tokenLabel =>
      _t('Access token (optional)', 'رمز الوصول (اختياري)');

  /// Optional token hint.
  String get tokenHint => _t(
    'Leave empty when the server does not need authentication.',
    'اتركه فارغاً إذا لم يحتج الخادم مصادقة.',
  );

  /// Trusted local server label.
  String get trustedLocalLabel => _t('Trusted local server', 'خادم محلي موثوق');

  /// Trusted local helper.
  String get trustedLocalHelper => _t(
    'Allow private and loopback addresses for this server only.',
    'اسمح بعناوين الشبكة المحلية لهذا الخادم فقط.',
  );

  /// Add server submit button.
  String get addServerSave => _t('Add server', 'أضف الخادم');

  /// Add server saving state.
  String get savingServer => _t('Adding server…', 'جارٍ إضافة الخادم…');

  /// Add server failure.
  String get addServerFailed => _t(
    'Couldn’t add the server. Check the details and try again.',
    'تعذّر إضافة الخادم. تحقق من البيانات ثم أعد المحاولة.',
  );

  /// Add server success.
  String get serverAdded => _t(
    'Server added. Refresh tools to discover what it offers.',
    'أضفت الخادم. حدّث الأدوات لاكتشاف ما يقدمه.',
  );

  // ------------------------------------------------------------ Goal sensors

  /// Goal sensors section title.
  String get goalsTitle => _t('Goal sensors', 'حساسات الأهداف');

  /// Goal sensors subtitle.
  String get goalsSubtitle => _t(
    'Read a goal metric automatically and ask System 2 for a deeper look.',
    'اقرأ مقياس الهدف تلقائياً واطلب من النظام الثاني تحليلاً أعمق.',
  );

  /// Bind goal CTA.
  String get bindGoal => _t('Bind a goal', 'اربط هدفاً');

  /// Empty bindings title.
  String get noBindingsTitle => _t('No bound goals yet', 'لا أهداف مرتبطة بعد');

  /// Empty bindings message.
  String get noBindingsMessage => _t(
    'Bind a goal to one read-only metric tool so MCP hub can track progress '
        'and surface a bottleneck diagnosis.',
    'اربط هدفاً بأداة قراءة واحدة ليتابع مركز MCP تقدمك ويعرض تشخيص '
        'نقطة التعثر.',
  );

  /// Bind saved snackbar.
  String get bindingSaved => _t('Goal bound.', 'أضفت ربط الهدف.');

  /// Bind saved fallback failure.
  String get bindingSaveFailed => _t(
    'Couldn’t save the binding. Check the selected tools and try again.',
    'تعذّر حفظ الربط. تحقق من الأدوات المختارة ثم أعد المحاولة.',
  );

  /// Delete binding tooltip.
  String get deleteBinding => _t('Unbind goal', 'افصل الهدف');

  /// Delete binding confirmation title.
  String get deleteBindingTitle => _t('Unbind this goal?', 'فصل الهدف؟');

  /// Delete binding confirmation message.
  String get deleteBindingMessage => _t(
    'MCP hub stops tracking this goal. The goal itself stays in your tree.',
    'يتوقف مركز MCP عن تتبع هذا الهدف. الهدف نفسه يبقى في شجرتك.',
  );

  /// Delete binding confirm button.
  String get deleteBindingConfirm => _t('Unbind goal', 'افصل الهدف');

  /// Binding deleted snackbar.
  String get bindingDeleted => _t('Goal unbound.', 'فصلت الهدف.');

  /// Binding delete failure snackbar.
  String get bindingDeleteFailed => _t(
    'Couldn’t unbind the goal. Try again.',
    'تعذّر فصل الهدف. أعد المحاولة.',
  );

  /// Progress loading copy.
  String get progressLoading =>
      _t('Reading goal progress…', 'جارٍ قراءة تقدم الهدف…');

  /// Progress load failure.
  String get progressLoadFailed => _t(
    'Couldn’t load goal progress. Try again.',
    'تعذّر تحميل تقدم الهدف. أعد المحاولة.',
  );

  // ---------------------------------------------------------------- Wizard

  /// Wizard sheet title.
  String get wizardTitle =>
      _t('Bind a goal to an MCP tool', 'ربط هدف بأداة MCP');

  /// Step 1 short label.
  String get wizardStepGoal => _t('Goal', 'الهدف');

  /// Step 2 short label.
  String get wizardStepMetric => _t('Metric', 'المقياس');

  /// Step 3 short label.
  String get wizardStepAnalysis => _t('Analysis', 'التحليل');

  /// Step 1 title.
  String get pickGoalTitle => _t('Pick a goal', 'اختر هدفاً');

  /// Step 1 helper.
  String get pickGoalHelper =>
      _t('Which goal should MCP track?', 'أي هدف يتابعه مركز MCP؟');

  /// Goal validation.
  String get validationGoal =>
      _t('Pick a goal to continue.', 'اختر هدفاً للمتابعة.');

  /// Empty goals title.
  String get noGoalsTitle => _t('No goals available', 'لا أهداف متاحة');

  /// Empty goals message.
  String get noGoalsMessage => _t(
    'Create a goal in your goal tree first, then come back to bind it.',
    'أنشئ هدفاً في شجرة الأهداف أولاً ثم عد لربطه.',
  );

  /// Goal metrics summary.
  String goalMetrics(String current, String target) => _t(
    'Current $current · Target $target',
    'الحالي $current · الهدف $target',
  );

  /// Step 2 title.
  String get pickMetricTitle => _t('Pick the metric tool', 'اختر أداة القياس');

  /// Step 2 helper.
  String get pickMetricHelper => _t(
    'A read-only tool that returns the number we should track.',
    'أداة قراءة فقط ترجع الرقم الذي نتابعه.',
  );

  /// Server selector label.
  String get serverLabel => _t('Server', 'الخادم');

  /// No read-only tools message.
  String get noMetricTools => _t(
    'No read-only tools on this server. Refresh tools or add another server.',
    'لا أدوات قراءة لهذا الخادم. حدّث الأدوات أو أضف خادماً آخر.',
  );

  /// Metric tool validation.
  String get validationTool =>
      _t('Pick a metric tool to continue.', 'اختر أداة قياس للمتابعة.');

  /// JSON path label.
  String get jsonPathLabel => _t('JSON path', 'مسار JSON');

  /// JSON path hint.
  String get jsonPathHint => _t(r'e.g. $.rating', 'المسار داخل نتيجة الأداة');

  /// JSON path helper.
  String get jsonPathHelper => _t(
    'The field that holds the numeric value in the tool result.',
    'الحقل الذي يحمل القيمة الرقمية في نتيجة الأداة.',
  );

  /// Preview button label.
  String get previewButton => _t('Preview value', 'اعرض القيمة');

  /// Preview loading copy.
  String get previewLoading => _t('Reading value…', 'جارٍ قراءة القيمة…');

  /// Preview success.
  String previewValue(String value) =>
      _t('Extracted value: $value', 'القيمة المستخرجة: $value');

  /// Preview empty/unusable copy.
  String get previewEmpty => _t(
    'No number found at this path. Try another path.',
    'لم نجد رقماً في هذا المسار. جرّب مساراً آخر.',
  );

  /// Preview transport failure copy.
  String get previewFailed => _t(
    'Couldn’t read the tool result. Try another tool or retry.',
    'تعذّر قراءة نتيجة الأداة. جرّب أداة أخرى أو أعد المحاولة.',
  );

  /// Preview required validation.
  String get previewRequired => _t(
    'Preview a numeric value before continuing.',
    'اعرض قيمة رقمية صحيحة قبل المتابعة.',
  );

  /// Step 3 title.
  String get analysisTitle => _t('Analysis tools', 'أدوات التحليل');

  /// Step 3 helper.
  String get analysisHelper => _t(
    'Pick read-only tools System 2 can use to explain your progress.',
    'اختر أدوات قراءة يستخدمها النظام الثاني لتفسير تقدمك.',
  );

  /// Empty analysis tools copy.
  String get analysisEmpty => _t(
    'No extra analysis tools available on this server.',
    'لا أدوات تحليل إضافية متاحة على هذا الخادم.',
  );

  /// Habit verification toggle label.
  String get habitToggle => _t(
    'Verify a habit automatically',
    'تحقق تلقائياً من عادة',
  );

  /// Habit verification helper.
  String get habitHelper => _t(
    'Link a habit so it stays in step with goal progress.',
    'اربط عادة لتواكب تقدم الهدف.',
  );

  /// Habit picker label.
  String get habitPickerLabel => _t('Pick the habit', 'اختر العادة');

  /// Habit validation.
  String get habitRequired => _t(
    'Pick a habit or turn off automatic verification.',
    'اختر عادة أو أوقف التحقق التلقائي.',
  );

  /// Empty habits copy.
  String get noHabits => _t('No active habits yet.', 'لا عادات نشطة بعد.');

  /// Poll cadence label.
  String get pollLabel => _t('Polling cadence', 'وتيرة القراءة');

  /// Manual polling cadence.
  String get pollManual => _t('Manual', 'يدوي');

  /// Hourly polling cadence.
  String get pollHourly => _t('Hourly', 'كل ساعة');

  /// Six-hour polling cadence.
  String get pollSixHours => _t('Every 6 hours', 'كل 6 ساعات');

  /// Daily polling cadence.
  String get pollDaily => _t('Daily', 'يومياً');

  /// Wizard saving copy.
  String get savingBinding => _t('Saving binding…', 'جارٍ حفظ الربط…');

  /// Wizard save button.
  String get saveBinding => _t('Save binding', 'احفظ الربط');

  // ------------------------------------------------------- Live progress card

  /// Source caption.
  String get progressCaption => _t('Live goal progress', 'تقدم الهدف المباشر');

  /// Current label.
  String get currentLabel => _t('Current', 'الحالي');

  /// Target label.
  String get targetLabel => _t('Target', 'الهدف');

  /// Missing target copy.
  String get noTarget => _t('No numeric target', 'بدون هدف رقمي');

  /// Ring screen-reader summary.
  String progressSemantics(int percent) => _t(
    'Goal progress: $percent%',
    'تقدم الهدف: $percent بالمئة',
  );

  /// History heading.
  String historyTitle(int count) => _t(
    'Progress history ($count)',
    'سجل تقدم الهدف ($count)',
  );

  /// History empty copy.
  String get historyEmpty => _t(
    'Two readings are needed before the sparkline appears.',
    'تحتاج قراءتين على الأقل ليظهر المنحنى.',
  );

  /// History screen-reader summary.
  String historySemantics(int count) => _t(
    'Progress sparkline with $count readings',
    'منحنى تقدم الهدف بعدد $count قراءات',
  );

  /// Diagnostic heading.
  String get diagnosticTitle => _t('System 2 diagnosis', 'تشخيص النظام الثاني');

  /// No-data diagnosis title.
  String get diagNoDataTitle => _t('No reading yet', 'لا قراءة بعد');

  /// No-data diagnosis message.
  String get diagNoDataMessage => _t(
    'Run a manual reading or wait for the next scheduled poll to see progress.',
    'شغّل قراءة يدوية أو انتظر الجدولة القادمة لرؤية تقدمك.',
  );

  /// Target-reached diagnosis title.
  String get diagTargetReachedTitle => _t('Target reached', 'وصلت إلى الهدف');

  /// Target-reached diagnosis message.
  String get diagTargetReachedMessage => _t(
    'The metric is past your target. Keep the habit that got you here.',
    'تجاوز المقياس هدفك. حافظ على العادة التي أوصلتك إلى هنا.',
  );

  /// Regressing diagnosis title.
  String get diagRegressingTitle =>
      _t('Metric slipping back', 'المقياس يتراجع');

  /// Regressing diagnosis message.
  String get diagRegressingMessage => _t(
    'The latest reading fell below the one before it. Pick one small next '
        'step with your Future Self.',
    'تراجع أحدث قياس عن القراءة السابقة. اختر خطوة صغيرة تالية مع '
        'ذاتك المستقبلية.',
  );

  /// Stalled diagnosis title.
  String get diagStalledTitle => _t('Progress stalled', 'توقف التقدم');

  /// Stalled diagnosis message.
  String get diagStalledMessage => _t(
    'Days passed without a fresh reading. Check the server, then refresh.',
    'مرّت أيام دون قراءة جديدة. تحقق من الخادم ثم حدّث القراءة.',
  );

  /// Building diagnosis title.
  String get diagBuildingTitle => _t('Building momentum', 'تبني الزخم');

  /// Building diagnosis message.
  String get diagBuildingMessage => _t(
    'The metric rose above the previous reading. Keep the current step going.',
    'ارتفع المقياس عن القراءة السابقة. واصل خطوتك الحالية.',
  );

  /// Awaiting-poll diagnosis title.
  String get diagAwaitingPollTitle =>
      _t('Waiting for first reading', 'بانتظار أول قراءة');

  /// Awaiting-poll diagnosis message.
  String get diagAwaitingPollMessage => _t(
    'The goal has a current value but no saved readings yet.',
    'يملك الهدف قيمة حالية ولم تُسجل قراءات تاريخية بعد.',
  );

  /// On-track diagnosis title.
  String get diagOnTrackTitle => _t('On track', 'على المسار');

  /// On-track diagnosis message.
  String get diagOnTrackMessage => _t(
    'The metric is steady near your goal. Watch the next reading.',
    'المقياس مستقر قرب هدفك. راقب القراءة القادمة.',
  );

  /// Seven-day delta caption.
  String delta7d(String value) =>
      _t('7-day change: $value', 'تغير 7 أيام: $value');

  /// Last-reading today caption.
  String get updatedToday => _t('Last reading today', 'آخر قراءة اليوم');

  /// Last-reading days caption.
  String updatedDaysAgo(int days) => _t(
    days == 1 ? 'Last reading 1 day ago' : 'Last reading $days days ago',
    'آخر قراءة قبل $days يوم',
  );

  /// Run deep analysis CTA.
  String get runDeepAnalysis => _t('Run Deep Analysis', 'شغّل التحليل العميق');

  /// Analyzing state.
  String get analyzing => _t('Running deep analysis…', 'جارٍ التحليل العميق…');

  /// Analysis failure.
  String get analysisFailed => _t(
    'Couldn’t run the deep analysis. Try again.',
    'تعذّر تشغيل التحليل. أعد المحاولة.',
  );

  /// Analysis result heading.
  String get analysisResultTitle => _t('System 2 read', 'قراءة النظام الثاني');

  /// Bound goals heading in Future Self.
  String get boundGoalsTitle => _t('MCP goal sensors', 'حساسات أهداف MCP');
}
