/// Shared fakes and fixtures for the TASK-404 Future Self suites.
///
/// Test-only: no production code imports this file.
library;

import 'dart:async';

import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_cache_store.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';

import '../supervisor_support.dart';

/// Fixed-state controller used by goldens and screen-state widget tests.
class FixedFutureSelfController extends FutureSelfController {
  /// Creates a controller always resolving to [value].
  FixedFutureSelfController(this.value);

  /// The fixed state.
  final FutureSelfState value;

  @override
  Future<FutureSelfState> build() async => value;
}

/// Fixed-thread notifier used by goldens and screen-state widget tests.
class FixedCoachThread extends CoachThread {
  /// Creates a thread notifier serving [value].
  FixedCoachThread(this.value);

  /// The fixed thread state.
  final CoachThreadState value;

  @override
  CoachThreadState build() => value;
}

/// In-memory [FutureSelfCache].
class MemoryFutureSelfCache implements FutureSelfCache {
  /// Stored payloads.
  final Map<String, String> values = {};

  @override
  Future<String?> read(String suffix) async => values[suffix];

  @override
  Future<void> write(String suffix, String payload) async {
    values[suffix] = payload;
  }
}

/// Gateway fake recording coach prompts and serving configured results.
class FakeFutureSelfGateway implements FutureSelfGateway {
  /// Creates the fake.
  FakeFutureSelfGateway({
    required this.snapshot,
    this.reply,
    this.failure,
    this.streamFailure,
    this.threads = const [],
    this.threadPages = const {},
    this.cursorPages = const {},
    this.latestThread,
    this.threadsFailure,
    this.historyFailure,
    this.deleteFailure,
    this.quota,
    this.quotaFailure,
    this.profileFailure,
    this.goalsFailure,
    this.mcpFailure,
    this.mcpGate,
    this.weeklyReviewResult,
    this.latestWeeklyReview,
    this.weeklyReviewFailure,
    this.streamHandler,
  });

  /// Snapshot returned by `fetchSnapshot`.
  FutureSelfSnapshot snapshot;

  /// Reply returned by `sendCoachMessage` / the default stream.
  CoachMessageView? reply;

  /// Failure thrown by snapshot/coach calls.
  FutureSelfFailure? failure;

  /// Failure thrown only by the streaming turn.
  FutureSelfFailure? streamFailure;

  /// Thread summaries returned by `fetchThreads`.
  List<CoachThreadSummary> threads;

  /// Pages returned by `fetchThreadMessages`, keyed by thread id.
  Map<String, CoachMessagePage> threadPages;

  /// Older pages returned by `fetchThreadMessages`, keyed by cursor.
  Map<String, CoachMessagePage> cursorPages;

  /// Result of `fetchLatestThread`.
  CoachMessagePage? latestThread;

  /// Failure thrown by `fetchThreads`.
  FutureSelfFailure? threadsFailure;

  /// Failure thrown by `fetchThreadMessages`.
  FutureSelfFailure? historyFailure;

  /// Failure thrown by `deleteThread`.
  FutureSelfFailure? deleteFailure;

  /// Quota snapshot returned by `fetchQuota`.
  CoachQuotaView? quota;

  /// Failure thrown by `fetchQuota`.
  FutureSelfFailure? quotaFailure;

  /// Failure thrown by `saveProfile`.
  FutureSelfFailure? profileFailure;

  /// Failure thrown by `saveGoals`.
  FutureSelfFailure? goalsFailure;

  /// Failure thrown by MCP confirm/deny.
  FutureSelfFailure? mcpFailure;

  /// Gate held open to test MCP busy states.
  Completer<void>? mcpGate;

  /// Result of `runWeeklyReview`.
  WeeklyReviewRunResult? weeklyReviewResult;

  /// Result of `fetchLatestWeeklyReview`.
  WeeklyReviewRunResult? latestWeeklyReview;

  /// Failure thrown by `runWeeklyReview`.
  FutureSelfFailure? weeklyReviewFailure;

  /// Optional custom stream for delta/stop tests.
  Stream<CoachStreamEvent> Function(CoachTurnRequest request)? streamHandler;

  /// Recorded coach messages.
  final List<String> sentMessages = [];

  /// Recorded turn requests.
  final List<CoachTurnRequest> sentRequests = [];

  /// Recorded profile updates.
  final List<ProfileUpdate> profileUpdates = [];

  /// Recorded goals updates.
  final List<GoalsUpdate> goalsUpdates = [];

  /// Recorded MCP confirm ids.
  final List<String> confirmedApprovals = [];

  /// Recorded MCP deny ids.
  final List<String> deniedApprovals = [];

  /// Recorded deleted thread ids.
  final List<String> deletedThreads = [];

  /// Number of snapshot fetches.
  int snapshotCalls = 0;

  /// Number of coach sends (stream or non-stream).
  int sendCalls = 0;

  /// Number of thread list fetches.
  int threadsCalls = 0;

  /// Recorded history fetches as (thread id, cursor).
  final List<({String threadId, String? cursor})> historyCalls = [];

  /// Number of weekly review runs.
  int weeklyReviewCalls = 0;

  @override
  Future<FutureSelfSnapshot> fetchSnapshot() async {
    snapshotCalls += 1;
    final error = failure;
    if (error != null) throw error;
    return snapshot;
  }

  @override
  Future<CoachMessageView> sendCoachMessage(String message) async {
    sendCalls += 1;
    sentMessages.add(message);
    final error = failure;
    if (error != null) throw error;
    return reply ??
        CoachMessageView(
          id: 'coach-$sendCalls',
          role: CoachRole.coach,
          text: 'Reply to $message',
        );
  }

  @override
  Stream<CoachStreamEvent> streamCoachTurn(CoachTurnRequest request) {
    final handler = streamHandler;
    if (handler != null) {
      sendCalls += 1;
      sentMessages.add(request.message);
      sentRequests.add(request);
      return handler(request);
    }
    return _defaultStream(request);
  }

  Stream<CoachStreamEvent> _defaultStream(CoachTurnRequest request) async* {
    sendCalls += 1;
    sentMessages.add(request.message);
    sentRequests.add(request);
    final error = streamFailure ?? failure;
    if (error != null) throw error;
    final message =
        reply ??
        CoachMessageView(
          id: 'coach-$sendCalls',
          role: CoachRole.coach,
          text: 'Reply to ${request.message}',
        );
    yield CoachDoneEvent(message: message);
  }

  @override
  Future<List<CoachThreadSummary>> fetchThreads() async {
    threadsCalls += 1;
    final error = threadsFailure;
    if (error != null) throw error;
    return threads;
  }

  @override
  Future<CoachMessagePage> fetchThreadMessages(
    String threadId, {
    String? cursor,
  }) async {
    historyCalls.add((threadId: threadId, cursor: cursor));
    final error = historyFailure;
    if (error != null) throw error;
    if (cursor != null && cursorPages.containsKey(cursor)) {
      return cursorPages[cursor]!;
    }
    return threadPages[threadId] ??
        CoachMessagePage(threadId: threadId, messages: const []);
  }

  @override
  Future<CoachMessagePage?> fetchLatestThread() async => latestThread;

  @override
  Future<void> deleteThread(String threadId) async {
    final error = deleteFailure;
    if (error != null) throw error;
    deletedThreads.add(threadId);
    threads = [
      for (final thread in threads)
        if (thread.id != threadId) thread,
    ];
  }

  @override
  Future<CoachQuotaView?> fetchQuota() async {
    final error = quotaFailure;
    if (error != null) throw error;
    return quota;
  }

  @override
  Future<void> saveProfile(ProfileUpdate update) async {
    final error = profileFailure;
    if (error != null) throw error;
    profileUpdates.add(update);
    final vision = [
      for (final pillar in futureSelfPillars)
        if ((update.visionByPillar[pillar] ?? '').trim().isNotEmpty)
          update.visionByPillar[pillar]!.trim(),
    ];
    snapshot = FutureSelfSnapshot(
      antiVision: update.antiVision.trim(),
      visionStatements: vision,
      goals: snapshot.goals,
      visionByPillar: {
        for (final pillar in futureSelfPillars)
          if ((update.visionByPillar[pillar] ?? '').trim().isNotEmpty)
            pillar: update.visionByPillar[pillar]!.trim(),
      },
      identityStatements: [
        for (final statement in update.identityStatements)
          if (statement.trim().isNotEmpty) statement.trim(),
      ],
      activeSeasonName: update.activeSeasonName.trim(),
      chronotypePreset: update.chronotypePreset,
      realityAudit: update.realityAudit,
    );
  }

  @override
  Future<void> saveGoals(GoalsUpdate update) async {
    final error = goalsFailure;
    if (error != null) throw error;
    goalsUpdates.add(update);
    final pillars = {
      for (final fight in update.bossFights) fight.id: fight.pillarKey,
    };
    snapshot = FutureSelfSnapshot(
      antiVision: snapshot.antiVision,
      visionStatements: snapshot.visionStatements,
      visionByPillar: snapshot.visionByPillar,
      identityStatements: snapshot.identityStatements,
      activeSeasonName: snapshot.activeSeasonName,
      chronotypePreset: snapshot.chronotypePreset,
      realityAudit: snapshot.realityAudit,
      goals: [
        for (final fight in update.bossFights)
          GoalNode(
            id: fight.id,
            title: fight.title.trim(),
            pillarKey: fight.pillarKey,
            hierarchyLevel: 2,
          ),
        for (final lever in update.dailyLevers)
          GoalNode(
            id: lever.id,
            title: lever.title.trim(),
            pillarKey: pillars[lever.parentId] ?? 'deen',
            hierarchyLevel: 3,
            parentId: lever.parentId,
          ),
      ],
    );
  }

  @override
  Future<void> confirmMcpApproval(String approvalId) async {
    final gate = mcpGate;
    if (gate != null) await gate.future;
    final error = mcpFailure;
    if (error != null) throw error;
    confirmedApprovals.add(approvalId);
  }

  @override
  Future<void> denyMcpApproval(String approvalId) async {
    final gate = mcpGate;
    if (gate != null) await gate.future;
    final error = mcpFailure;
    if (error != null) throw error;
    deniedApprovals.add(approvalId);
  }

  @override
  Future<WeeklyReviewRunResult> runWeeklyReview() async {
    weeklyReviewCalls += 1;
    final error = weeklyReviewFailure;
    if (error != null) throw error;
    return weeklyReviewResult ??
        const WeeklyReviewRunResult(
          completed: true,
          message: 'Your weekly review is ready.',
        );
  }

  @override
  Future<WeeklyReviewRunResult?> fetchLatestWeeklyReview() async =>
      latestWeeklyReview;
}

/// Sample North Star snapshot with mixed AR/EN goal titles.
FutureSelfSnapshot sampleSnapshot() => const FutureSelfSnapshot(
  antiVision: 'A scattered year of doom-scrolling and missed Fajr mornings.',
  visionStatements: [
    'Build a calm, focused company while keeping my health and faith first.',
    'أعيش حياة متوازنة بين العمل والصحة والأسرة.',
  ],
  goals: [
    GoalNode(
      id: 'goal-vision',
      title: 'Business Launch Season',
      pillarKey: 'business',
      hierarchyLevel: 0,
    ),
    GoalNode(
      id: 'goal-mission',
      title: 'Ship the LifeOS System 2 gateway',
      pillarKey: 'career',
      hierarchyLevel: 1,
      parentId: 'goal-vision',
      metricCurrent: '35',
      metricTarget: '100',
    ),
    GoalNode(
      id: 'goal-finance',
      title: 'Grow the 3-month runway',
      pillarKey: 'finance',
      hierarchyLevel: 2,
      parentId: 'goal-mission',
      metricCurrent: '12000.0000',
      metricTarget: '30000.0000',
    ),
  ],
);

/// Empty North Star snapshot (the Empty face).
const FutureSelfSnapshot emptySnapshot = FutureSelfSnapshot(
  antiVision: '',
  visionStatements: [],
  goals: [],
);

/// One coach reply carrying every structured card kind.
CoachMessageView sampleCoachReply() => const CoachMessageView(
  id: 'coach-1',
  role: CoachRole.coach,
  text: 'Here is your plan and this week’s review.',
  cards: [
    AcquisitionRoiCardView(
      freeOption: 'Free persuasion guide',
      paidOption: 'Course — 500 EGP',
      budgetCheck: 'Within the learning budget',
    ),
    WeeklyScorecardCardView(
      headline: 'A steady week: deep work held.',
      pillarMomentum: [
        PillarMomentumView(pillar: 'deen', momentum: 86),
        PillarMomentumView(pillar: 'health', momentum: 72),
        PillarMomentumView(pillar: 'finance', momentum: 64),
        PillarMomentumView(pillar: 'family', momentum: 58),
        PillarMomentumView(pillar: 'growth', momentum: 77),
        PillarMomentumView(pillar: 'business', momentum: 61),
      ],
      memoryStripDays: 5,
    ),
    SupervisorProposalCardView(
      title: 'Shift deep work',
      summary: 'Move the 9:00 block to 10:00 on Tuesday.',
    ),
    McpApprovalCardView(
      server: 'chess',
      tool: 'log_game',
      arguments: {'result': 'win'},
      readOnly: false,
    ),
  ],
);

/// A populated chat thread: one user prompt + one card-bearing coach reply.
List<CoachMessageView> sampleThread() => const [
  CoachMessageView(
    id: 'user-1',
    role: CoachRole.user,
    text: 'How did my week look?',
  ),
];

/// Overrides list for golden/widget tests that pin the controller.
List<Object> futureSelfOverrides({
  required FutureSelfState state,
  CoachThreadState? thread,
  SupervisorProposalsState supervisor = const SupervisorProposalsEmpty(),
  FakeFutureSelfGateway? gateway,
}) => [
  futureSelfGatewayProvider.overrideWithValue(
    gateway ?? FakeFutureSelfGateway(snapshot: sampleSnapshot()),
  ),
  futureSelfControllerProvider.overrideWith(
    () => FixedFutureSelfController(state),
  ),
  if (thread != null)
    coachThreadProvider.overrideWith(() => FixedCoachThread(thread)),
  supervisorProposalsProvider.overrideWith(
    () => FixedSupervisorProposals(supervisor),
  ),
  mcpBoundProgressProvider.overrideWith((ref) async => const []),
];

/// A pending proposal whose title matches the `sampleCoachReply` supervisor
/// card so the golden renders the bound interactive card (TASK-502).
SupervisorProposalsPopulated sampleCoachSupervisorState() => samplePopulated(
  proposals: [
    sampleProposal(
      id: 'coach-proposal-1',
      title: 'Shift deep work',
      sourceModule: 'ai_coach',
      start: DateTime(2026, 12, 17, 10),
      end: DateTime(2026, 12, 17, 11),
      rationale: null,
      cognitiveProfile: 'deep_creative',
    ),
  ],
);
