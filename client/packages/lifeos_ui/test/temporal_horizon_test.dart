import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

TemporalHorizonData _data({String fajr = 'Fajr', String sleep = 'Sleep'}) {
  final day = DateTime(2026, 12, 12);
  return TemporalHorizonData(
    anchors: [
      TemporalHorizonAnchor(
        label: fajr,
        at: day.add(const Duration(hours: 5, minutes: 9)),
      ),
      TemporalHorizonAnchor(
        label: 'Dhuhr',
        at: day.add(const Duration(hours: 11, minutes: 49)),
      ),
      TemporalHorizonAnchor(
        label: 'Asr',
        at: day.add(const Duration(hours: 14, minutes: 37)),
      ),
      TemporalHorizonAnchor(
        label: 'Maghrib',
        at: day.add(const Duration(hours: 16, minutes: 56)),
      ),
      TemporalHorizonAnchor(
        label: 'Isha',
        at: day.add(const Duration(hours: 18, minutes: 19)),
      ),
      TemporalHorizonAnchor(
        label: sleep,
        at: day.add(const Duration(hours: 20, minutes: 19)),
      ),
    ],
    now: day.add(const Duration(hours: 14)),
    youAreHereLabel: 'You are here',
  );
}

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) {
  return Directionality(
    textDirection: direction,
    child: MaterialApp(
      theme: LifeOsTheme.build(Brightness.dark),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  test('awake remaining never goes negative and formats as Xh YYm', () {
    final data = _data();
    expect(data.awakeRemaining, const Duration(hours: 6, minutes: 19));
    expect(formatAwakeRemaining(data.awakeRemaining), '6h 19m');

    final past = TemporalHorizonData(
      anchors: data.anchors,
      now: data.sleepAt.add(const Duration(hours: 1)),
      youAreHereLabel: 'You are here',
    );
    expect(past.awakeRemaining, Duration.zero);
    expect(formatAwakeRemaining(past.awakeRemaining), '0h 00m');
  });

  testWidgets('strip paints inside a RepaintBoundary (Doc 01 §8-2)', (
    tester,
  ) async {
    await tester.pumpWidget(_host(TemporalHorizonStrip(data: _data())));
    expect(
      find.descendant(
        of: find.byType(TemporalHorizonStrip),
        matching: find.byType(RepaintBoundary),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('You are here'), findsOneWidget);
  });

  testWidgets('strip builds under RTL with Arabic labels without overflow', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        TemporalHorizonStrip(
          data: _data(fajr: 'الفجر', sleep: 'النوم'),
        ),
        direction: TextDirection.rtl,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(TemporalHorizonStrip), findsOneWidget);
  });

  testWidgets('countdown is tabular, bounded and timer-free when static', (
    tester,
  ) async {
    final data = _data();
    await tester.pumpWidget(
      _host(
        AwakeCountdown(
          sleepAt: data.sleepAt,
          now: data.now,
          format: (remaining) =>
              '${formatAwakeRemaining(remaining)} awake left',
          tick: false,
        ),
      ),
    );
    expect(find.text('6h 19m awake left'), findsOneWidget);
    expect(find.byType(LifeOsTabularText), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(LifeOsTabularText),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );
    // A static countdown must not schedule timers (no pending-timer failure).
  });

  test('temporalHorizonAnchorX maps the axis for LTR and RTL and clamps', () {
    expect(temporalHorizonAnchorX(0, 200, TextDirection.ltr), 0);
    expect(temporalHorizonAnchorX(0.25, 200, TextDirection.ltr), 50);
    expect(temporalHorizonAnchorX(1, 200, TextDirection.ltr), 200);
    expect(temporalHorizonAnchorX(0, 200, TextDirection.rtl), 200);
    expect(temporalHorizonAnchorX(0.25, 200, TextDirection.rtl), 150);
    expect(temporalHorizonAnchorX(1, 200, TextDirection.rtl), 0);
    expect(temporalHorizonAnchorX(-0.5, 200, TextDirection.ltr), 0);
    expect(temporalHorizonAnchorX(1.5, 200, TextDirection.ltr), 200);
    expect(temporalHorizonAnchorX(-0.5, 200, TextDirection.rtl), 200);
    expect(temporalHorizonAnchorX(1.5, 200, TextDirection.rtl), 0);
  });

  testWidgets('strip height grows with text scaling without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(_host(TemporalHorizonStrip(data: _data())));
    final baseHeight = tester.getSize(find.byType(TemporalHorizonStrip)).height;
    expect(baseHeight, 88);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MaterialApp(
          theme: LifeOsTheme.build(Brightness.dark),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                textScaler: TextScaler.linear(1.3),
              ),
              child: Center(
                child: TemporalHorizonStrip(data: _data()),
              ),
            ),
          ),
        ),
      ),
    );
    final scaledHeight = tester
        .getSize(find.byType(TemporalHorizonStrip))
        .height;
    expect(scaledHeight, greaterThan(baseHeight));
    expect(tester.takeException(), isNull);
  });

  testWidgets('RTL strip with scaled text paints at a narrow width', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          theme: LifeOsTheme.build(Brightness.dark),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                textScaler: TextScaler.linear(1.3),
              ),
              child: Center(
                child: TemporalHorizonStrip(
                  data: _data(fajr: 'الفجر', sleep: 'النوم'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(TemporalHorizonStrip), findsOneWidget);
  });

  testWidgets('countdown advances on the injected clock, not the device', (
    tester,
  ) async {
    final data = _data();
    // A city clock one minute later than the reference: the tick must use it.
    final cityClock = data.sleepAt.subtract(
      const Duration(hours: 6, minutes: 18),
    );
    await tester.pumpWidget(
      _host(
        AwakeCountdown(
          sleepAt: data.sleepAt,
          now: data.now,
          format: formatAwakeRemaining,
          clock: () => cityClock,
        ),
      ),
    );
    expect(find.text('6h 19m'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('6h 18m'), findsOneWidget);
  });

  testWidgets('countdown ticks once per minute while mounted', (tester) async {
    final data = _data();
    await tester.pumpWidget(
      _host(
        AwakeCountdown(
          sleepAt: data.sleepAt,
          now: data.now,
          format: formatAwakeRemaining,
        ),
      ),
    );
    // Advance a minute of fake time: the periodic timer fires without errors.
    await tester.pump(const Duration(minutes: 1));
    expect(tester.takeException(), isNull);
    // Unmount cancels the timer cleanly.
    await tester.pumpWidget(const SizedBox());
  });
}
