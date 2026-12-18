/// Level 2 Auto-Block Rules controller (T-W6-01; TASK-502; T-API-05 A17).
///
/// Reads `GET /api/v1/calendar/auto-rules` and upserts opt-in protective
/// rules with `PUT /api/v1/calendar/auto-rules` (`rule_type`, `enabled`,
/// `buffer_minutes`). Saves are optimistic and revert when the server fails.
/// An older backend that has not shipped the route yet yields the honest
/// `unavailable` snapshot instead of an error (no fake success).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/data/horizon_gateway.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';

/// Snapshot of the user's opt-in protective auto-block rules.
@immutable
class HorizonAutoRulesSnapshot {
  /// Creates a rules snapshot.
  const HorizonAutoRulesSnapshot({
    this.rules = const {},
    this.unavailable = false,
    this.saving = const <String>{},
  });

  /// Stored rules keyed by `rule_type`.
  final Map<String, HorizonAutoRule> rules;

  /// True when `GET /calendar/auto-rules` is not served by this backend yet.
  final bool unavailable;

  /// Rule types with an in-flight save.
  final Set<String> saving;

  /// The rule for [rule]; disabled with no buffer when never stored.
  HorizonAutoRule ruleFor(HorizonProtectiveRule rule) =>
      rules[rule.wireName] ?? HorizonAutoRule(ruleType: rule.wireName);

  /// Whether a save for [rule] is currently in flight.
  bool isSaving(HorizonProtectiveRule rule) => saving.contains(rule.wireName);

  /// Returns a copy with the provided fields replaced.
  HorizonAutoRulesSnapshot copyWith({
    Map<String, HorizonAutoRule>? rules,
    bool? unavailable,
    Set<String>? saving,
  }) {
    return HorizonAutoRulesSnapshot(
      rules: rules ?? this.rules,
      unavailable: unavailable ?? this.unavailable,
      saving: saving ?? this.saving,
    );
  }
}

/// Loads and persists the Level 2 Auto-Block rules.
class HorizonAutoRulesController
    extends AsyncNotifier<HorizonAutoRulesSnapshot> {
  @override
  Future<HorizonAutoRulesSnapshot> build() =>
      _load(ref.watch(horizonGatewayProvider));

  Future<HorizonAutoRulesSnapshot> _load(HorizonGateway gateway) async {
    try {
      final rules = await gateway.fetchAutoRules();
      return HorizonAutoRulesSnapshot(
        rules: {for (final rule in rules) rule.ruleType: rule},
      );
    } on HorizonServerFailure catch (failure) {
      if (_isUnsupported(failure)) {
        return const HorizonAutoRulesSnapshot(unavailable: true);
      }
      rethrow;
    }
  }

  static bool _isUnsupported(HorizonServerFailure failure) {
    final status = failure.statusCode;
    return status == 404 || status == 405 || status == 501;
  }

  /// Re-reads the rules from the server (retry / panel refresh).
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _load(ref.read(horizonGatewayProvider)),
    );
  }

  /// Upserts one protective rule: optimistic, reverted when the server fails.
  ///
  /// Returns true on success and false when the change was reverted.
  Future<bool> setRule(
    HorizonProtectiveRule rule, {
    bool? enabled,
    int? bufferMinutes,
  }) async {
    final current = state.value;
    if (current == null || current.unavailable) return false;
    final existing = current.ruleFor(rule);
    final next = existing.copyWith(
      enabled: enabled ?? existing.enabled,
      bufferMinutes: bufferMinutes ?? existing.bufferMinutes,
    );
    if (next == existing) return true;
    state = AsyncData(
      current.copyWith(
        rules: {...current.rules, rule.wireName: next},
        saving: {...current.saving, rule.wireName},
      ),
    );
    try {
      final echoed = await ref.read(horizonGatewayProvider).putAutoRule(next);
      final resolved = echoed ?? next;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          rules: {...latest.rules, rule.wireName: resolved},
          saving: {...latest.saving}..remove(rule.wireName),
        ),
      );
      return true;
    } on HorizonGatewayFailure {
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          rules: {...latest.rules, rule.wireName: existing},
          saving: {...latest.saving}..remove(rule.wireName),
        ),
      );
      return false;
    }
  }
}

/// The Level 2 Auto-Block Rules provider.
///
/// Automatic retries are disabled (the callback returns null): a failed load
/// lands straight on the panel's calm error face with its own retry button
/// instead of silently re-fetching behind the user's back for ~40 seconds.
final horizonAutoRulesProvider =
    AsyncNotifierProvider<HorizonAutoRulesController, HorizonAutoRulesSnapshot>(
      HorizonAutoRulesController.new,
      retry: (retryCount, error) => null,
    );
