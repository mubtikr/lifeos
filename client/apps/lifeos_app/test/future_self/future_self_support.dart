/// Shared fakes and fixtures for the TASK-404 Future Self suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_cache_store.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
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
  });

  /// Snapshot returned by `fetchSnapshot`.
  FutureSelfSnapshot snapshot;

  /// Reply returned by `sendCoachMessage`.
  CoachMessageView? reply;
  FutureSelfFailure? failure;

  /// Recorded coach messages.
  final List<String> sentMessages = [];
  int snapshotCalls = 0;
  int sendCalls = 0;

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
}) => [
  futureSelfControllerProvider.overrideWith(
    () => FixedFutureSelfController(state),
  ),
  if (thread != null)
    coachThreadProvider.overrideWith(() => FixedCoachThread(thread)),
  supervisorProposalsProvider.overrideWith(
    () => FixedSupervisorProposals(supervisor),
  ),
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
