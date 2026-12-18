@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'task105_support.dart';

void main() {
  setUpAll(loadAppFonts);

  final now = DateTime.utc(2026, 12, 15, 8, 14);

  BypassOutbox outboxWith({required bool pending}) {
    if (!pending) return MemoryBypassOutbox();
    return MemoryBypassOutbox([
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'family',
        occurredAt: now,
      ),
    ]);
  }

  Future<Widget> scene({
    required FocusShieldState shield,
    required BypassFlowState flow,
    required GoldenVariant variant,
    bool pendingOutbox = false,
  }) async {
    final outbox = outboxWith(pending: pendingOutbox);
    return goldenApp(
      variant: variant,
      overrides: [
        focusShieldHostProvider.overrideWithValue(FakeFocusShieldHost()),
        focusShieldSupportedProvider.overrideWithValue(true),
        bypassOutboxProvider.overrideWith((ref) async => outbox),
        focusShieldControllerProvider.overrideWith(
          () => FixedFocusShieldController(shield),
        ),
        bypassControllerProvider.overrideWith(
          () => FixedBypassController(flow),
        ),
      ],
      home: BypassFlowScreen(clock: () => now),
    );
  }

  final scenes =
      <
        String,
        ({
          FocusShieldState shield,
          BypassFlowState flow,
          bool pending,
          bool settle,
        })
      >{
        'bypass_channels': (
          shield: const FocusShieldShielding(),
          flow: const BypassChoosingChannel(),
          pending: false,
          settle: true,
        ),
        'bypass_thermal': (
          shield: const FocusShieldShielding(),
          flow: BypassThermalDelay(
            endsAt: now.add(thermalDelayDuration),
            remainingSeconds: 180,
          ),
          pending: false,
          settle: false,
        ),
        'bypass_friction': (
          shield: const FocusShieldShielding(),
          flow: const BypassFrictionAudit(
            statement: 'I am actively breaking focus on',
            showError: true,
          ),
          pending: false,
          settle: true,
        ),
        'bypass_friction_fields': (
          shield: const FocusShieldShielding(),
          flow: const BypassFrictionAudit(
            highlight: 'Ship Focus Shield',
            app: 'Slack',
            showError: true,
            missing: {FrictionField.reason},
          ),
          pending: false,
          settle: true,
        ),
        'bypass_thermal_done': (
          shield: const FocusShieldShielding(),
          flow: const BypassThermalDone(),
          pending: false,
          settle: true,
        ),
        'bypass_reasons': (
          shield: const FocusShieldShielding(),
          flow: const BypassReasonSelection(
            selectedReason: BypassReason.family,
          ),
          pending: false,
          settle: true,
        ),
        'bypass_granted_offline': (
          shield: FocusShieldEmergencyActive(
            until: now.add(emergencyPassDuration),
            reason: BypassReason.family,
          ),
          flow: BypassGranted(
            until: now.add(emergencyPassDuration),
            reason: BypassReason.family,
          ),
          pending: true,
          settle: false,
        ),
        'bypass_empty': (
          shield: const FocusShieldIdle(),
          flow: const BypassChoosingChannel(),
          pending: false,
          settle: true,
        ),
        'bypass_disabled': (
          shield: const FocusShieldDisabled(),
          flow: const BypassChoosingChannel(),
          pending: false,
          settle: true,
        ),
        'bypass_loading': (
          shield: const FocusShieldInitializing(),
          flow: const BypassChoosingChannel(),
          pending: false,
          settle: false,
        ),
        'bypass_error': (
          shield: const FocusShieldShielding(),
          flow: const BypassGrantFailed(reason: BypassReason.family),
          pending: false,
          settle: true,
        ),
      };

  for (final entry in scenes.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${entry.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        await tester.pumpWidget(
          await scene(
            shield: entry.value.shield,
            flow: entry.value.flow,
            pendingOutbox: entry.value.pending,
            variant: variant,
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        if (entry.value.settle) {
          await tester.pumpAndSettle();
        }
        await expectLater(
          find.byType(BypassFlowScreen),
          matchesGoldenFile(
            'goldens/${entry.key}_${variant.name}.png',
          ),
        );
      });
    }
  }
}
