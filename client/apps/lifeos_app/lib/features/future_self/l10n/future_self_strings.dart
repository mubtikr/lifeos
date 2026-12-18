/// Feature-local bilingual copy for the Future Self Coach (TASK-404;
/// T-P2-02, T-W5-02, T-W5-03, T-P6-08 copy rewrite).
///
/// Kept inside `features/future_self/` so the shared `lib/l10n/*.arb` files
/// belong to other tasks (same convention as `memory_inspector_strings.dart`,
/// Doc 01 §8-11). All Arabic copy follows the T-P6-08 Chapter 5 fix table:
/// no calques, no passive errors, correct day/minute plurals, and no raw
/// English keys or ISO dates surfaced to the user.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Future Self Coach copy in both supported languages.
class FutureSelfStrings {
  const FutureSelfStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory FutureSelfStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return FutureSelfStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Screen header title.
  String get screenTitle => _l10n.futureSelfCopy1;

  /// Header shortcut that jumps to the Coach composer.
  String get askCoach => _l10n.futureSelfCopy2;

  /// North Star card title.
  String get northStarTitle => _l10n.futureSelfCopy3;

  /// Vision section label.
  String get visionLabel => _l10n.futureSelfCopy4;

  /// Anti-Vision section label (not the "الرؤية المضادة" calque).
  String get antiVisionLabel => _l10n.futureSelfCopy5;

  /// Shown when no vision statement exists yet.
  String get noVision => _l10n.futureSelfCopy6;

  /// Shown when no anti-vision narrative exists yet.
  String get noAntiVision => _l10n.futureSelfCopy7;

  /// Identity statements section label.
  String get identityLabel => _l10n.futureSelfCopy8;

  /// Shown when no identity statements exist.
  String get noIdentity => _l10n.futureSelfCopy9;

  /// Active season label.
  String get seasonLabel => _l10n.futureSelfCopy10;

  /// Generic edit action.
  String get edit => _l10n.futureSelfCopy11;

  /// Goal Tree card title.
  String get goalTreeTitle => _l10n.futureSelfCopy12;

  /// Shown when the Goal Tree has no goals.
  String get noGoals => _l10n.futureSelfCopy13;

  /// Empty Goal Tree CTA.
  String get addFirstGoal => _l10n.futureSelfCopy14;

  /// Coach chat section title.
  String get coachTitle => _l10n.futureSelfCopy15;

  /// Coach chat empty hint.
  String get coachEmptyHint => _l10n.futureSelfCopy16;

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
  String get coachInputHint => _l10n.futureSelfCopy17;

  /// Send button tooltip/label.
  String get send => _l10n.futureSelfCopy18;

  /// Stop button tooltip/label while streaming.
  String get stop => _l10n.futureSelfCopy19;

  /// Regenerate the last reply.
  String get regenerate => _l10n.futureSelfCopy20;

  /// Load older messages from history.
  String get loadEarlier => _l10n.futureSelfCopy21;

  /// Thread history sheet title.
  String get historyTitle => _l10n.futureSelfCopy22;

  /// Thread history button tooltip.
  String get historyTooltip => _l10n.futureSelfCopy23;

  /// New conversation action.
  String get newConversation => _l10n.futureSelfCopy24;

  /// Untitled thread fallback.
  String get untitledConversation => _l10n.futureSelfCopy25;

  /// Thread list empty state.
  String get noConversations => _l10n.futureSelfCopy26;

  /// Delete conversation action.
  String get deleteConversation => _l10n.futureSelfCopy27;

  /// Generic close action.
  String get close => _l10n.futureSelfCopy28;

  /// Streaming indicator.
  String get streamingHint => _l10n.futureSelfCopy29;

  /// Typing (awaiting first token) indicator.
  String get typingHint => _l10n.futureSelfCopy30;

  /// Shown after the user stops a reply.
  String get stoppedNote => _l10n.futureSelfCopy31;

  /// Context chip for the active season.
  String contextSeason(String season) => _l10n.futureSelfCopy32(season);

  /// Small status that this conversation is persisted.
  String get conversationSaved => _l10n.futureSelfCopy33;

  /// Loading face caption.
  String get loading => _l10n.futureSelfCopy34;

  /// Empty face title (Doc 01 §8-3.2: guidance + one clear CTA).
  String get emptyTitle => _l10n.futureSelfCopy35;

  /// Empty face message.
  String get emptyMessage => _l10n.futureSelfCopy36;

  /// Empty face primary CTA.
  String get writeNorthStar => _l10n.futureSelfCopy37;

  /// Refresh label.
  String get refresh => _l10n.futureSelfCopy38;

  /// Offline banner copy.
  String get offlineBanner => _l10n.futureSelfCopy39;

  /// Error face title.
  String get errorTitle => _l10n.futureSelfCopy40;

  /// Generic snapshot error copy (never misattributes to the coach).
  String get errorMessage => _l10n.futureSelfCopy41;

  /// Error copy for a snapshot load classified by [kind].
  String snapshotErrorFor(
    FutureSelfFailureKind? kind, {
    int? retryAfterSeconds,
    DateTime? resetsAt,
    String? retryAtLabel,
  }) {
    switch (kind) {
      case FutureSelfFailureKind.offline:
        return _l10n.futureSelfCopy42;
      case FutureSelfFailureKind.quota:
        return _quotaError(retryAfterSeconds, resetsAt, retryAtLabel);
      case FutureSelfFailureKind.serviceUnavailable:
        return _l10n.futureSelfCopy43;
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
  String get coachErrorTitle => _l10n.futureSelfCopy44;

  /// Coach send error copy classified by [kind].
  String coachErrorFor(
    FutureSelfFailureKind? kind, {
    int? retryAfterSeconds,
    DateTime? resetsAt,
    String? retryAtLabel,
  }) {
    switch (kind) {
      case FutureSelfFailureKind.offline:
        return _l10n.futureSelfCopy45;
      case FutureSelfFailureKind.quota:
        return _quotaError(retryAfterSeconds, resetsAt, retryAtLabel);
      case FutureSelfFailureKind.serviceUnavailable:
        return _l10n.futureSelfCopy46;
      case FutureSelfFailureKind.validation:
        return _l10n.futureSelfCopy47;
      case FutureSelfFailureKind.notFound:
        return _l10n.futureSelfCopy48;
      case FutureSelfFailureKind.cancelled:
        return stoppedNote;
      case FutureSelfFailureKind.server:
      case FutureSelfFailureKind.unexpected:
      case null:
        return _l10n.futureSelfCopy49;
    }
  }

  String _quotaError(
    int? retryAfterSeconds,
    DateTime? resetsAt,
    String? retryAtLabel,
  ) {
    final base = _l10n.futureSelfCopy50;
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
  String retryAt(String time) => _l10n.futureSelfCopy51(time);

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
  String get retry => _l10n.futureSelfCopy52;

  /// Acquisition ROI card title.
  String get acquisitionRoiTitle => _l10n.futureSelfCopy53;

  /// Deep link into Knowledge Library.
  String get exploreInKnowledge => _l10n.futureSelfCopy54;

  /// Free option row label.
  String get freeOption => _l10n.futureSelfCopy55;

  /// Paid option row label.
  String get paidOption => _l10n.futureSelfCopy56;

  /// Budget check row label.
  String get budgetCheck => _l10n.futureSelfCopy57;

  /// Weekly Scorecard card title.
  String get weeklyScorecardTitle => _l10n.futureSelfCopy58;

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
  String weekOf(String dateLabel) => _l10n.futureSelfCopy59(dateLabel);

  /// "Review my week" prompt used by the scorecard link.
  String get askAboutReview => _l10n.futureSelfCopy60;

  /// Supervisor proposal card title fallback.
  String get supervisorProposalTitle => _l10n.futureSelfCopy61;

  /// Supervisor proposal approval note.
  String get supervisorPhaseNote => _l10n.futureSelfCopy62;

  /// Supervisor proposal status chip when the wire carries a settled status.
  String proposalStatus(String status) => switch (status.toLowerCase()) {
    'approved' => _l10n.futureSelfCopy63,
    'dismissed' => _l10n.futureSelfCopy64,
    'shifted' => _l10n.futureSelfCopy65,
    'expired' => _l10n.futureSelfCopy66,
    _ => _l10n.futureSelfCopy67,
  };

  /// MCP approval card title.
  String get mcpApprovalTitle => _l10n.futureSelfCopy68;

  /// MCP read-only descriptor.
  String get mcpReadOnlyBadge => _l10n.futureSelfCopy69;

  /// MCP server row label.
  String get mcpServer => _l10n.futureSelfCopy70;

  /// MCP tool row label.
  String get mcpTool => _l10n.futureSelfCopy71;

  /// MCP arguments row label.
  String get mcpArguments => _l10n.futureSelfCopy72;

  /// MCP approval note for write tools.
  String get mcpApprovalNote => _l10n.futureSelfCopy73;

  /// MCP read-only note.
  String get mcpReadOnlyNote => _l10n.futureSelfCopy74;

  /// MCP confirmed state.
  String get mcpConfirmed => _l10n.futureSelfCopy75;

  /// MCP denied state.
  String get mcpDenied => _l10n.futureSelfCopy76;

  /// MCP expired state.
  String get mcpExpired => _l10n.futureSelfCopy77;

  /// Confirm action.
  String get confirm => _l10n.futureSelfCopy78;

  /// Deny action.
  String get deny => _l10n.futureSelfCopy79;

  /// Calm inline action failure copy.
  String get actionFailed => _l10n.futureSelfCopy80;

  /// Weekly review action label.
  String get runWeeklyReview => _l10n.futureSelfCopy81;

  /// Weekly review running state.
  String get weeklyReviewRunning => _l10n.futureSelfCopy82;

  /// Weekly review ready state.
  String get weeklyReviewReady => _l10n.futureSelfCopy83;

  /// Weekly review deferred state.
  String get weeklyReviewDeferred => _l10n.futureSelfCopy84;

  /// Weekly review deferred with quota usage.
  String weeklyReviewQuota(String percent) => _l10n.futureSelfCopy85(percent);

  /// Weekly review failure copy.
  String get weeklyReviewError => _l10n.futureSelfCopy86;

  /// Quota indicator when remaining/limit is known.
  String quotaRemaining(int remaining, int limit) =>
      _l10n.futureSelfCopy87((remaining).toString(), (limit).toString());

  /// Quota indicator when only a percentage is known.
  String quotaUsed(String percent) => _l10n.futureSelfCopy88(percent);

  /// Quota reset time suffix.
  String quotaResets(String time) => _l10n.futureSelfCopy89(time);

  /// Editor: North Star sheet title.
  String get editNorthStarTitle => _l10n.futureSelfCopy90;

  /// Editor: Goals sheet title.
  String get editGoalsTitle => _l10n.futureSelfCopy91;

  /// Editor: anti-vision input hint.
  String get antiVisionHint => _l10n.futureSelfCopy92;

  /// Editor: per-pillar vision label/hint.
  String visionForPillar(String pillarLabel) =>
      _l10n.futureSelfCopy93(pillarLabel);

  /// Editor: identity statements hint.
  String get identityHint => _l10n.futureSelfCopy94;

  /// Editor: active season hint.
  String get activeSeasonHint => _l10n.futureSelfCopy95;

  /// Editor: save action.
  String get save => _l10n.futureSelfCopy96;

  /// Editor: saving state.
  String get saving => _l10n.futureSelfCopy97;

  /// Editor: cancel action.
  String get cancel => _l10n.futureSelfCopy98;

  /// Editor validation: at least one North Star field.
  String get validationNorthStar => _l10n.futureSelfCopy99;

  /// Editor validation: boss fight count.
  String get validationBossFights => _l10n.futureSelfCopy100;

  /// Editor validation: every goal needs a title.
  String get validationGoalTitle => _l10n.futureSelfCopy101;

  /// Editor: boss fight row label.
  String get bossFightLabel => _l10n.futureSelfCopy102;

  /// Editor: daily lever row label.
  String get dailyLeverLabel => _l10n.futureSelfCopy103;

  /// Editor: add boss fight.
  String get addBossFight => _l10n.futureSelfCopy104;

  /// Editor: add daily lever.
  String get addDailyLever => _l10n.futureSelfCopy105;

  /// Editor: remove row.
  String get remove => _l10n.futureSelfCopy106;

  /// Editor: goal title hint.
  String get goalTitleHint => _l10n.futureSelfCopy107;

  /// Editor: parent selector label.
  String get parentLabel => _l10n.futureSelfCopy108;

  /// Editor: save failure copy.
  String saveFailed(FutureSelfFailureKind? kind) => switch (kind) {
    FutureSelfFailureKind.offline => _l10n.futureSelfCopy109,
    FutureSelfFailureKind.serviceUnavailable => _l10n.futureSelfCopy110,
    FutureSelfFailureKind.validation => _l10n.futureSelfCopy111,
    _ => _l10n.futureSelfCopy112,
  };

  /// Unknown future card fallback label (never leaks the raw kind key).
  String unknownCard() => _l10n.futureSelfCopy113;

  /// Pillar display label for [key].
  String pillar(String key) => switch (key) {
    'deen' => _l10n.futureSelfCopy114,
    'business' => _l10n.futureSelfCopy115,
    'career' => _l10n.futureSelfCopy116,
    'health' => _l10n.futureSelfCopy117,
    'finance' => _l10n.futureSelfCopy118,
    'family' => _l10n.futureSelfCopy119,
    'growth' => _l10n.futureSelfCopy120,
    _ => _l10n.futureSelfCopy121,
  };
}
