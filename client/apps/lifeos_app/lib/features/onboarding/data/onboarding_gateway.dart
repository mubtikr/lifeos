import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';

/// Why a wizard submission failed, mapped to calm copy by the screens
/// (Doc 01 §8-3 — never a raw HTTP status).
sealed class OnboardingFailure {
  const OnboardingFailure();
}

/// The Over-Constraint rule rejected the pillar floors (AC1). The backend's
/// RFC 7807 detail is parsed so the UI can show the exact deficit calmly.
final class OverConstraintFailure extends OnboardingFailure {
  /// Creates the over-constraint failure.
  const OverConstraintFailure({
    required this.detail,
    this.requested,
    this.available,
    this.deficit,
  });

  /// The server's own human-readable detail.
  final String detail;

  /// Total hours the floors ask for, when parseable.
  final String? requested;

  /// Audited discretionary hours, when parseable.
  final String? available;

  /// Exact hour deficit, when parseable.
  final String? deficit;
}

/// The device is offline or the request timed out.
final class NetworkFailure extends OnboardingFailure {
  /// Creates the network failure.
  const NetworkFailure();
}

/// The server rejected the request with a specific reason (400).
final class ServerRejectedFailure extends OnboardingFailure {
  /// Creates the rejection failure.
  const ServerRejectedFailure(this.detail);

  /// The ProblemDetails `detail`, or null when unavailable.
  final String? detail;
}

/// Anything else; the screen shows the generic calm error + retry.
final class UnknownOnboardingFailure extends OnboardingFailure {
  /// Creates the fallback failure.
  const UnknownOnboardingFailure();
}

/// A backend rejection carrying the parsed RFC 7807 envelope.
class OnboardingApiException implements Exception {
  /// Creates the exception.
  const OnboardingApiException({this.status, this.code, this.detail});

  /// HTTP status.
  final int? status;

  /// ProblemDetails `code` (e.g. `over_constraint`).
  final String? code;

  /// ProblemDetails `detail`.
  final String? detail;
}

/// Maps a transport error onto the calm failure hierarchy.
OnboardingFailure mapOnboardingFailure(Object error) {
  if (error is OnboardingApiException) {
    if (error.code == 'over_constraint') {
      final detail = error.detail ?? '';
      final match = RegExp(
        'floors of ([0-9.]+) hours.*capacity of ([0-9.]+) hours '
        'by ([0-9.]+) hours',
      ).firstMatch(detail);
      return OverConstraintFailure(
        detail: detail,
        requested: match?.group(1),
        available: match?.group(2),
        deficit: match?.group(3),
      );
    }
    return ServerRejectedFailure(error.detail);
  }
  if (error is DioException) return const NetworkFailure();
  return const UnknownOnboardingFailure();
}

/// The authenticated Module 1 identity endpoints (Doc 07 §3.1).
///
/// Rides the JWT-bearing `Dio` like `PairingGateway`/`AccountGateway`: the
/// generated `ApiClient` carries no session header.
class OnboardingGateway {
  /// Creates the gateway over the authenticated transport.
  const OnboardingGateway(this._dio);

  final Dio _dio;

  /// Upserts the profile (idempotent).
  Future<void> putProfile(Map<String, Object?> body) =>
      _put('/api/v1/identity/profile', body);

  /// Upserts the pillar floors (idempotent; 422 over-constraint).
  Future<void> putPillars(List<Map<String, Object?>> pillars) =>
      _put('/api/v1/identity/pillars', {'pillars': pillars});

  /// Replaces the season goal tree (idempotent).
  Future<void> putGoals({
    required List<Map<String, Object?>> bossFights,
    required List<Map<String, Object?>> dailyLevers,
  }) => _put('/api/v1/identity/goals', {
    'boss_fights': bossFights,
    'daily_levers': dailyLevers,
  });

  Future<void> _put(String path, Map<String, Object?> body) async {
    try {
      await _dio.put<Object>(path, data: body);
    } on DioException catch (error) {
      throw _problem(error);
    }
  }

  OnboardingApiException _problem(DioException error) {
    final data = error.response?.data;
    Map<String, dynamic>? problem;
    if (data is Map<String, dynamic>) {
      problem = data;
    } else if (data is String && data.isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) problem = decoded;
      } on FormatException {
        // A non-JSON body keeps the status-only fallback.
      }
    }
    if (problem == null && error.response == null) {
      // No response at all: transport/offline failure, not a rejection.
      throw error;
    }
    return OnboardingApiException(
      status: error.response?.statusCode,
      code: problem?['code'] as String?,
      detail: problem?['detail'] as String?,
    );
  }
}

/// The `PUT /api/v1/identity/profile` body for the current draft.
Map<String, Object?> profileBody(
  OnboardingDraft draft, {
  required bool withSeason,
}) => {
  'anti_vision_narrative': draft.antiVision.trim(),
  'vision': [
    for (final pillar in onboardingPillars)
      {'pillar': pillar, 'text': (draft.vision[pillar] ?? '').trim()},
  ],
  'identity_statements': [
    for (final statement in draft.statements)
      if (statement.trim().isNotEmpty) statement.trim(),
  ],
  'active_season_name': withSeason ? draft.seasonName.trim() : null,
  'chronotype_preset': draft.chronotypePreset,
  'reality_audit': {
    'sleep_hours': draft.sleepHours.trim(),
    'job_hours': draft.jobHours.trim(),
    'commute_hours': draft.commuteHours.trim(),
    'baseline_physiology_hours': draft.baselineHours.trim(),
    'non_negotiables_hours': draft.nonNegotiablesHours.trim(),
    'health_baseline': _trimmedOrNull(draft.healthBaseline),
    'non_negotiables': [
      for (final anchor in draft.nonNegotiables)
        if (anchor.trim().isNotEmpty) anchor.trim(),
    ],
    'fixed_job_schedule': _trimmedOrNull(draft.fixedJobSchedule),
  },
};

/// The `PUT /api/v1/identity/pillars` body for the current draft.
List<Map<String, Object?>> floorBody(OnboardingDraft draft) => [
  for (final pillar in onboardingPillars)
    if ((draft.floors[pillar] ?? '').trim().isNotEmpty)
      {
        'pillar_key': pillar,
        'weekly_floor_hours': (draft.floors[pillar] ?? '').trim(),
      },
];

/// The `PUT /api/v1/identity/goals` boss-fight body for the current draft.
List<Map<String, Object?>> bossFightBody(OnboardingDraft draft) => [
  for (final fight in draft.bossFights)
    {
      'id': fight.id,
      'pillar_key': fight.pillar,
      'title': fight.title.trim(),
    },
];

/// The `PUT /api/v1/identity/goals` daily-lever body for the current draft.
List<Map<String, Object?>> dailyLeverBody(OnboardingDraft draft) => [
  for (final lever in draft.dailyLevers)
    {
      'id': lever.id,
      'parent_id': lever.parentId,
      'title': lever.title.trim(),
    },
];

String? _trimmedOrNull(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
