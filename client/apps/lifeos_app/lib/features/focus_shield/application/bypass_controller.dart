/// Laser Mode bypass channel flow controller (Doc 02 §2.3, TASK-105 AC2;
/// T-W4-03 Arabic Friction Audit unlock, wall-clock thermal, real outbox).
library;

import 'package:lifeos_app/features/focus_shield/application/bypass_outbox_syncer.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart'
    show newIdempotencyKey;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bypass_controller.g.dart';

/// Drives the three bypass channels from channel choice to the unlock.
@Riverpod(keepAlive: true)
class BypassController extends _$BypassController {
  @override
  BypassFlowState build() => const BypassChoosingChannel();

  /// Returns to the channel sheet.
  void reset() {
    state = const BypassChoosingChannel();
  }

  /// Starts the chosen bypass channel.
  void chooseChannel(BypassChannel channel, {required DateTime now}) {
    state = switch (channel) {
      BypassChannel.thermalDelay => BypassThermalDelay(
        endsAt: now.add(thermalDelayDuration),
        remainingSeconds: thermalDelayDuration.inSeconds,
      ),
      BypassChannel.frictionAudit => const BypassFrictionAudit(),
      BypassChannel.emergencyPass => const BypassReasonSelection(),
    };
  }

  /// Advances the 180-second thermal delay from the wall clock; at zero it
  /// moves to the calm completion step (no automatic unlock — the user picks
  /// "Return to focus" or another way).
  void tickThermal(DateTime now) {
    final current = state;
    if (current is! BypassThermalDelay) {
      return;
    }
    final millis = current.endsAt.difference(now).inMilliseconds;
    if (millis <= 0) {
      state = const BypassThermalDone();
      return;
    }
    state = BypassThermalDelay(
      endsAt: current.endsAt,
      remainingSeconds: (millis / 1000).ceil(),
    );
  }

  /// Called by the timer view when its countdown reached zero.
  ///
  /// Background-safe: a resumed app passes [now] so a timer that expired
  /// while suspended completes immediately instead of restarting.
  void completeThermal({DateTime? now}) {
    final current = state;
    if (current is! BypassThermalDelay) {
      return;
    }
    final reference = now ?? DateTime.now();
    if (reference.isBefore(current.endsAt)) {
      tickThermal(reference);
      return;
    }
    state = const BypassThermalDone();
  }

  /// Cancels the running thermal delay and returns to the channel sheet.
  void cancelThermal() {
    if (state is BypassThermalDelay) {
      state = const BypassChoosingChannel();
    }
  }

  /// Updates the legacy free-text Intentionality Friction statement.
  void updateStatement(String value) {
    final current = state;
    if (current is! BypassFrictionAudit) {
      return;
    }
    state = current.copyWith(
      statement: value,
      showError: false,
      grantFailed: false,
      missing: const {},
    );
  }

  /// Updates one guided Friction Audit field and clears its inline error.
  void updateFrictionField(FrictionField field, String value) {
    final current = state;
    if (current is! BypassFrictionAudit) {
      return;
    }
    final missing = {...current.missing}..remove(field);
    state = switch (field) {
      FrictionField.highlight => current.copyWith(
        highlight: value,
        missing: missing,
        showError: missing.isNotEmpty && current.showError,
        grantFailed: false,
      ),
      FrictionField.app => current.copyWith(
        app: value,
        missing: missing,
        showError: missing.isNotEmpty && current.showError,
        grantFailed: false,
      ),
      FrictionField.reason => current.copyWith(
        reason: value,
        missing: missing,
        showError: missing.isNotEmpty && current.showError,
        grantFailed: false,
      ),
    };
  }

  /// Validates the Friction Audit and unlocks on success (T-W4-03 P0).
  ///
  /// [languageCode] selects the localized template/validator; English and
  /// Arabic sentences are both accepted so no locale can get stuck. A valid
  /// submission clears the shield for five minutes (the shield auto-reapplies
  /// on expiry) and queues a durable bypass event for the backend. Invalid
  /// input shows inline errors on the missing guided fields.
  Future<void> submitStatement({
    DateTime? now,
    String languageCode = 'en',
  }) async {
    final current = state;
    if (current is! BypassFrictionAudit || current.submitting) {
      return;
    }
    final structured = FrictionStatementParts(
      highlight: current.highlight,
      app: current.app,
      reason: current.reason,
    );
    final hasStructuredInput =
        current.highlight.trim().isNotEmpty ||
        current.app.trim().isNotEmpty ||
        current.reason.trim().isNotEmpty;
    FrictionStatementParts? parts;
    String? legacySentence;
    if (!hasStructuredInput && current.statement.trim().isNotEmpty) {
      parts = parseFrictionStatement(
        current.statement,
        languageCode: languageCode,
      );
      if (parts == null) {
        state = current.copyWith(showError: true, missing: const {});
        return;
      }
      // Preserve the user's exact legacy wording (including Arabic diacritics
      // and ta-marbuta) instead of re-composing a normalized sentence.
      final raw = current.statement.trim();
      legacySentence = raw.endsWith('.') ? raw : '$raw.';
    } else {
      final missing = invalidFrictionFields(structured);
      if (missing.isNotEmpty) {
        state = current.copyWith(showError: true, missing: missing);
        return;
      }
      parts = structured;
    }
    final sentence =
        legacySentence ?? frictionSentence(parts, languageCode: languageCode);
    final submitting = current.copyWith(
      highlight: parts.highlight,
      app: parts.app,
      reason: parts.reason,
      statement: sentence,
      showError: false,
      grantFailed: false,
      missing: const {},
      submitting: true,
    );
    state = submitting;
    final grantNow = now ?? DateTime.now();
    final granted = await ref
        .read(focusShieldControllerProvider.notifier)
        .grantFrictionPass(now: grantNow);
    if (!ref.mounted) {
      return;
    }
    if (!granted) {
      // Keep the guided fields and inline error so the user can retry without
      // re-typing the sentence.
      state = submitting.copyWith(submitting: false, grantFailed: true);
      return;
    }
    await _recordBypass(
      BypassOutboxEntry(
        channel: frictionAuditChannelCode,
        reason: frictionAuditChannelCode,
        occurredAt: grantNow,
        clientEventId: newIdempotencyKey(),
        statement: sentence,
      ),
    );
    if (!ref.mounted) {
      return;
    }
    state = BypassGranted(
      until: grantNow.add(emergencyPassDuration),
      channel: frictionAuditChannelCode,
    );
  }

  /// Picks one of the four mandatory reason categories.
  void selectReason(BypassReason reason) {
    final current = state;
    if (current is! BypassReasonSelection || current.submitting) {
      return;
    }
    state = BypassReasonSelection(
      selectedReason: reason,
      submitting: current.submitting,
    );
  }

  /// Grants the Emergency 5-Min pass: logs the bypass event, clears the
  /// shield for 300 s and schedules the auto-reapply (AC2).
  Future<void> confirmEmergencyPass({required DateTime now}) async {
    final current = state;
    final reason = switch (current) {
      BypassReasonSelection(:final selectedReason, :final submitting)
          when !submitting =>
        selectedReason,
      BypassGrantFailed(:final reason) => reason,
      _ => null,
    };
    if (reason == null) {
      if (current is BypassReasonSelection) {
        state = const BypassReasonSelection(showError: true);
      }
      return;
    }
    state = BypassReasonSelection(selectedReason: reason, submitting: true);
    final granted = await ref
        .read(focusShieldControllerProvider.notifier)
        .grantEmergencyPass(reason, now: now);
    if (!ref.mounted) {
      return;
    }
    if (!granted) {
      state = BypassGrantFailed(reason: reason);
      return;
    }
    await _recordBypass(
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: reason.wireCode,
        occurredAt: now,
        clientEventId: newIdempotencyKey(),
      ),
    );
    if (!ref.mounted) {
      return;
    }
    state = BypassGranted(
      until: now.add(emergencyPassDuration),
      reason: reason,
    );
  }

  /// Attempts to drain every queued bypass event to the backend now.
  ///
  /// Failures are calm: the queue stays intact for the next retry, and the
  /// count of remaining entries is returned.
  Future<int> drainOutbox() async {
    try {
      final result = await ref.read(bypassOutboxSyncerProvider).drain();
      if (ref.mounted) {
        ref.invalidate(bypassOutboxPendingProvider);
      }
      return result.remaining;
    } on Object {
      return -1;
    }
  }

  Future<void> _recordBypass(BypassOutboxEntry entry) async {
    try {
      final store = await ref.read(bypassOutboxProvider.future);
      await store.append(entry);
      if (ref.mounted) {
        ref.invalidate(bypassOutboxPendingProvider);
      }
    } on Object {
      // The unlock must never fail because the local log could not be
      // written; the native pass is already granted (calm failure).
    }
    // Best-effort immediate upload: the durable outbox keeps the entry when
    // the device is offline or the backend is unreachable.
    try {
      await ref.read(bypassOutboxSyncerProvider).drain();
      if (ref.mounted) {
        ref.invalidate(bypassOutboxPendingProvider);
      }
    } on Object {
      // Queued on device; retried on the next app resume or manual retry.
    }
  }
}
