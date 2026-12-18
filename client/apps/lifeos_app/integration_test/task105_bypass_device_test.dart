// Device walkthrough for TASK-105: the Focus Shield bypass flow rendered from
// the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR.
//
// The Pigeon host and outbox are stubbed through provider overrides so the
// run needs no server; tokens, fonts, widgets and state switches are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _NoopFocusShieldHost implements FocusShieldHost {
  const _NoopFocusShieldHost();

  @override
  Future<bool> requestAuthorization() async => true;

  @override
  Future<bool> applyShield({
    required List<String> bundleIds,
    required List<String> domains,
    required String mode,
  }) async => true;

  @override
  Future<bool> clearShield() async => true;

  @override
  Future<bool> grantEmergencyPass({
    required int minutes,
    required String reason,
  }) async => true;

  @override
  Future<List<String>> drainPendingBypassRequests() async => const [];

  @override
  Future<bool> presentShieldSelectionPicker() async => true;
}

class _MemoryOutbox implements BypassOutbox {
  _MemoryOutbox(this._entries);

  final List<BypassOutboxEntry> _entries;

  @override
  Future<List<BypassOutboxEntry>> read() async =>
      List<BypassOutboxEntry>.unmodifiable(_entries);

  @override
  Future<void> append(BypassOutboxEntry entry) async => _entries.add(entry);

  @override
  Future<List<BypassOutboxEntry>> drain() async {
    final drained = List<BypassOutboxEntry>.from(_entries);
    _entries.clear();
    return drained;
  }

  @override
  Future<void> writeAll(List<BypassOutboxEntry> entries) async {
    _entries
      ..clear()
      ..addAll(entries);
  }
}

class _FixedShieldController extends FocusShieldController {
  _FixedShieldController(this.value);

  final FocusShieldState value;

  @override
  FocusShieldState build() => value;
}

class _FixedBypassController extends BypassController {
  _FixedBypassController(this.value);

  final BypassFlowState value;

  @override
  BypassFlowState build() => value;
}

Future<void> _settle(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/task105_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK105_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK105_B64 $name ${offset ~/ chunk} '
      '${encoded.substring(offset, end)}',
    );
  }
  print('TASK105_B64_END $name');
}

final _now = DateTime.utc(2026, 12, 15, 8, 14);

Widget _app({
  required FocusShieldState shield,
  required BypassFlowState flow,
  bool pendingOutbox = false,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) {
  final outbox = _MemoryOutbox([
    if (pendingOutbox)
      BypassOutboxEntry(
        channel: 'emergency_pass',
        reason: 'family',
        occurredAt: _now,
      ),
  ]);
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      focusShieldHostProvider.overrideWithValue(const _NoopFocusShieldHost()),
      focusShieldSupportedProvider.overrideWithValue(true),
      bypassOutboxProvider.overrideWith((ref) async => outbox),
      focusShieldControllerProvider.overrideWith(
        () => _FixedShieldController(shield),
      ),
      bypassControllerProvider.overrideWith(
        () => _FixedBypassController(flow),
      ),
    ],
    child: RepaintBoundary(
      key: _rootKey,
      child: MaterialApp(
        theme: LifeOsTheme.build(brightness),
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: BypassFlowScreen(clock: () => _now),
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required FocusShieldState shield,
  required BypassFlowState flow,
  bool pendingOutbox = false,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  int frames = 20,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      shield: shield,
      flow: flow,
      pendingOutbox: pendingOutbox,
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester, frames);
  await _capture(name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const shielding = FocusShieldShielding();

  testWidgets('bypass flow: all states (Dark EN)', (tester) async {
    await _render(
      tester,
      name: 'bypass-00-loading_dark_en',
      shield: const FocusShieldInitializing(),
      flow: const BypassChoosingChannel(),
      frames: 5,
    );
    await _render(
      tester,
      name: 'bypass-01-empty_dark_en',
      shield: const FocusShieldIdle(),
      flow: const BypassChoosingChannel(),
    );
    await _render(
      tester,
      name: 'bypass-02-channels_dark_en',
      shield: shielding,
      flow: const BypassChoosingChannel(),
    );
    await _render(
      tester,
      name: 'bypass-03-thermal_dark_en',
      shield: shielding,
      flow: BypassThermalDelay(
        endsAt: _now.add(thermalDelayDuration),
        remainingSeconds: 180,
      ),
      frames: 3,
    );
    await _render(
      tester,
      name: 'bypass-04-friction_dark_en',
      shield: shielding,
      flow: const BypassFrictionAudit(
        statement: 'I am actively breaking focus on',
        showError: true,
      ),
    );
    await _render(
      tester,
      name: 'bypass-05-reasons_dark_en',
      shield: shielding,
      flow: const BypassReasonSelection(selectedReason: BypassReason.family),
    );
    await _render(
      tester,
      name: 'bypass-06-granted_offline_dark_en',
      shield: FocusShieldEmergencyActive(
        until: _now.add(emergencyPassDuration),
        reason: BypassReason.family,
      ),
      flow: BypassGranted(
        until: _now.add(emergencyPassDuration),
        reason: BypassReason.family,
      ),
      pendingOutbox: true,
    );
    await _render(
      tester,
      name: 'bypass-07-error_dark_en',
      shield: shielding,
      flow: const BypassGrantFailed(reason: BypassReason.family),
    );
  });

  testWidgets('bypass flow: light and RTL Arabic variants', (tester) async {
    await _render(
      tester,
      name: 'bypass-08-channels_light_en',
      shield: shielding,
      flow: const BypassChoosingChannel(),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'bypass-09-reasons_light_en',
      shield: shielding,
      flow: const BypassReasonSelection(selectedReason: BypassReason.family),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'bypass-10-channels_dark_rtl_ar',
      shield: shielding,
      flow: const BypassChoosingChannel(),
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      name: 'bypass-11-reasons_dark_rtl_ar',
      shield: shielding,
      flow: const BypassReasonSelection(selectedReason: BypassReason.family),
      locale: const Locale('ar'),
    );
  });
}
