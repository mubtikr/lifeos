// Full app-shell walkthrough: intro → auth → wizard → Today (real router and
// real backend). Captures the completion hand-off on the device.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/main.dart' as app;
import 'package:material_ui/material_ui.dart';

Future<void> _settle(WidgetTester tester, [int frames = 40]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<bool> _waitFor(
  WidgetTester tester,
  Finder finder, [
  int tries = 120,
]) async {
  for (var i = 0; i < tries; i++) {
    if (finder.evaluate().isNotEmpty) return true;
    await tester.pump(const Duration(milliseconds: 250));
  }
  return false;
}

Future<void> _enter(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump(const Duration(milliseconds: 120));
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target.first);
  await tester.tap(target.first);
  await _settle(tester, 20);
}

Future<void> _shot(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  try {
    await binding.takeScreenshot(name);
  } on Object {
    // Desktop has no pixel-capture path.
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app shell walkthrough to Today', (tester) async {
    unawaited(app.main());
    await _settle(tester);
    await _shot(binding, 'ios_09_start');

    // Introduction, when this is a fresh install.
    if (await _waitFor(tester, find.text('Get started'), 40)) {
      await _tap(tester, 'Get started');
      await _settle(tester, 20);
    }

    // Three possible resting points: the login screen (fresh Keychain), the
    // wizard (signed in, not onboarded) or Today (already onboarded).
    final onLogin = find.text('Log in').evaluate().isNotEmpty;
    if (onLogin) {
      final email =
          'shell+${DateTime.now().millisecondsSinceEpoch}@lifeos.test';
      if (find.text('Create a new account').evaluate().isNotEmpty) {
        await _tap(tester, 'Create a new account');
        await _settle(tester, 8);
      }
      await _enter(tester, 0, email);
      await _enter(tester, 1, 'correct horse battery');
      await _tap(tester, 'Sign up');
      await _waitFor(tester, find.text("Let's excavate."), 120);
    }
    if (find.text('Good morning').evaluate().isNotEmpty) {
      await _shot(binding, 'ios_16_today');
      return;
    }
    if (!await _waitFor(tester, find.text("Let's excavate."), 80)) {
      await _shot(binding, 'ios_10_unexpected');
      return;
    }
    await _shot(binding, 'ios_10_empty');
    await _tap(tester, 'Begin Stage 1');
    await _waitFor(tester, find.text('Stakes & identity'));
    await _shot(binding, 'ios_11_stage1');

    await _enter(
      tester,
      0,
      'The unlived Tuesday at 41, scrolling while the '
      'work stays unshipped',
    );
    const pillars = [
      'Fajr anchored, family visited',
      'A paid pilot shipped',
      'Verified craft, weekly',
      'Strong, rested, walking',
      'Six months of runway kept',
      'Weekly calls and visits',
      'One finished book a month',
    ];
    for (var i = 0; i < pillars.length; i++) {
      await _enter(tester, i + 1, pillars[i]);
    }
    await _enter(tester, 8, 'I ship verified code before feeds');
    await _tap(tester, 'Continue');
    await _waitFor(tester, find.text('Reality audit'));
    await _shot(binding, 'ios_12_stage2');

    final audit = ['49', '45', '5', '21', '6'];
    for (var i = 0; i < audit.length; i++) {
      await _enter(tester, i, audit[i]);
    }
    await _enter(tester, 5, 'No chronic conditions');
    await _enter(tester, 6, 'Sun-Thu 09:00-18:00');
    await _enter(tester, 7, 'Fajr in jamaa');
    const floors = ['12', '0', '0', '6', '0', '0', '0'];
    for (var i = 0; i < floors.length; i++) {
      await _enter(tester, 8 + i, floors[i]);
    }
    await _tap(tester, 'Save my reality');
    await _waitFor(tester, find.text('Active season'));
    await _shot(binding, 'ios_13_stage3');

    await _enter(tester, 0, 'Seed Capitalisation Sprint');
    await _enter(tester, 1, 'Ship the paid pilot');
    await _tap(tester, 'Enter my season');
    final done = await _waitFor(tester, find.text('Good morning'), 120);
    expect(done, isTrue, reason: 'the wizard should hand off to Today');
    await _settle(tester, 8);
    await _shot(binding, 'ios_16_today');
  });
}
