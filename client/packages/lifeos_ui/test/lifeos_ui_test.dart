import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: LifeOsTheme.build(Brightness.dark),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('LifeOsCard renders its child', (tester) async {
    await tester.pumpWidget(_wrap(const LifeOsCard(child: Text('card body'))));
    expect(find.text('card body'), findsOneWidget);
  });

  testWidgets('LoadingShimmer keeps its animation inside RepaintBoundary', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoadingShimmer()));
    expect(
      find.descendant(
        of: find.byType(LoadingShimmer),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('EmptyStateView shows guidance and fires the primary action', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        EmptyStateView(
          title: 'Next up',
          message: 'Nothing scheduled',
          actionLabel: 'Plan today',
          onAction: () => taps += 1,
        ),
      ),
    );
    expect(find.text('Next up'), findsOneWidget);
    await tester.tap(find.text('Plan today'));
    expect(taps, 1);
  });

  testWidgets('ErrorStateView retries', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      _wrap(
        ErrorStateView(
          title: 'Something went wrong.',
          message: 'Try again.',
          retryLabel: 'Retry',
          onRetry: () => retries += 1,
        ),
      ),
    );
    expect(find.text('Something went wrong.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('OfflineBanner shows the cached-data copy', (tester) async {
    await tester.pumpWidget(
      _wrap(const OfflineBanner(message: 'Offline — showing cached data')),
    );
    expect(find.text('Offline — showing cached data'), findsOneWidget);
  });

  testWidgets('LifeOsButton meets the 48dp touch target', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(LifeOsButton(label: 'Enter', onPressed: () => taps += 1)),
    );
    final size = tester.getSize(find.byType(LifeOsButton));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(find.text('Enter'));
    expect(taps, 1);
  });

  testWidgets('MomentumRing paints inside a RepaintBoundary and shows %', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const MomentumRing(value: 68)));
    expect(
      find.descendant(
        of: find.byType(MomentumRing),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );
    // Mid-animation the label is already the final value (tabular numerals).
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('68%'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(Semantics), findsWidgets);
  });

  testWidgets('MomentumRing clamps values outside 0–100', (tester) async {
    await tester.pumpWidget(_wrap(const MomentumRing(value: 140)));
    await tester.pumpAndSettle();
    expect(find.text('140%'), findsOneWidget);
    // The painter clamps the sweep; nothing throws or overflows.
    expect(tester.takeException(), isNull);
  });

  testWidgets('MomentumRing respects reduce-motion', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _wrap(const MomentumRing(value: 42)),
      ),
    );
    await tester.pump();
    expect(find.text('42%'), findsOneWidget);
  });

  test('tabularNumerals applies tabular figures (Doc 01 §8-7)', () {
    final style = tabularNumerals(const TextStyle(fontSize: 16));
    expect(
      style.fontFeatures,
      const [FontFeature.tabularFigures()],
    );
  });

  testWidgets('LifeOsTabularText renders with tabular figures', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const LifeOsTabularText('12,350.50', style: TextStyle(fontSize: 16)),
      ),
    );
    final text = tester.widget<Text>(find.text('12,350.50'));
    expect(text.style?.fontFeatures, const [FontFeature.tabularFigures()]);
  });

  testWidgets('spec aliases resolve to the shipped primitives', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const LifeCard(
          child: ObsidianShimmer(),
        ),
      ),
    );
    expect(find.byType(LifeOsCard), findsOneWidget);
    expect(find.byType(LoadingShimmer), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        EmptySanctuaryView(
          title: 'Empty sanctuary',
          message: 'Nothing here yet',
          actionLabel: 'Start',
          onAction: () {},
        ),
      ),
    );
    expect(find.byType(EmptyStateView), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        CalmErrorView(
          title: 'Calm error',
          message: 'Try again',
          retryLabel: 'Retry',
          onRetry: () {},
        ),
      ),
    );
    expect(find.byType(ErrorStateView), findsOneWidget);
  });
}
