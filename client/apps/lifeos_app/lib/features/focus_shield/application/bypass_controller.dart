/// Laser Mode bypass channel flow controller (Doc 02 §2.3, TASK-105 AC2).
library;

import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bypass_controller.g.dart';

/// Drives the three bypass channels from channel choice to the Emergency pass.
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

  /// Advances the 180-second thermal delay; at zero it returns to the
  /// channel sheet (no automatic unlock — only the Emergency pass unlocks).
  void tickThermal(DateTime now) {
    final current = state;
    if (current is! BypassThermalDelay) {
      return;
    }
    final millis = current.endsAt.difference(now).inMilliseconds;
    if (millis <= 0) {
      state = const BypassChoosingChannel();
      return;
    }
    state = BypassThermalDelay(
      endsAt: current.endsAt,
      remainingSeconds: (millis / 1000).ceil(),
    );
  }

  /// Called by the timer view when the 180 seconds finished: returns to the
  /// channel sheet.
  void completeThermal() {
    if (state is BypassThermalDelay) {
      state = const BypassChoosingChannel();
    }
  }

  /// Updates the typed Intentionality Friction statement.
  void updateStatement(String value) {
    final current = state;
    if (current is! BypassFrictionAudit) {
      return;
    }
    state = BypassFrictionAudit(statement: value);
  }

  /// Validates the intent statement; a valid sentence returns to the channel
  /// sheet, an invalid one shows the inline error.
  void submitStatement() {
    final current = state;
    if (current is! BypassFrictionAudit) {
      return;
    }
    if (!isValidFrictionStatement(current.statement)) {
      state = BypassFrictionAudit(
        statement: current.statement,
        showError: true,
      );
      return;
    }
    state = const BypassChoosingChannel();
  }

  /// Picks one of the four mandatory reason categories.
  void selectReason(BypassReason reason) {
    final current = state;
    if (current is! BypassReasonSelection) {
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
    if (!granted) {
      state = BypassGrantFailed(reason: reason);
      return;
    }
    try {
      final store = await ref.read(bypassOutboxProvider.future);
      await store.append(
        BypassOutboxEntry(
          channel: 'emergency_pass',
          reason: reason.wireCode,
          occurredAt: now,
        ),
      );
      ref.invalidate(bypassOutboxPendingProvider);
    } on Object {
      // The unlock must never fail because the local log could not be
      // written; the native pass is already granted (calm failure).
    }
    state = BypassGranted(
      until: now.add(emergencyPassDuration),
      reason: reason,
    );
  }
}
