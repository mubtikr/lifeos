import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {Brightness brightness = Brightness.dark}) =>
    MaterialApp(
      theme: LifeOsTheme.build(brightness),
      home: Scaffold(body: child),
    );

void main() {
  group('layout service', () {
    test('maps widths to token window classes', () {
      expect(lifeOsWindowClassForWidth(0), LifeOsWindowClass.compact);
      expect(lifeOsWindowClassForWidth(599), LifeOsWindowClass.compact);
      expect(lifeOsWindowClassForWidth(600), LifeOsWindowClass.medium);
      expect(lifeOsWindowClassForWidth(1023), LifeOsWindowClass.medium);
      expect(lifeOsWindowClassForWidth(1024), LifeOsWindowClass.expanded);
      expect(lifeOsWindowClassForWidth(1439), LifeOsWindowClass.expanded);
      expect(lifeOsWindowClassForWidth(1440), LifeOsWindowClass.large);
      expect(LifeOsWindowClass.expanded.isDesktop, isTrue);
      expect(LifeOsWindowClass.large.isLarge, isTrue);
      expect(LifeOsWindowClass.medium.isDesktop, isFalse);
    });

    test('content column max width follows window class', () {
      expect(
        lifeOsContentMaxWidthFor(LifeOsWindowClass.compact),
        LifeOSTokens.geometryContentMaxPhone,
      );
      expect(
        lifeOsContentMaxWidthFor(LifeOsWindowClass.medium),
        LifeOSTokens.geometryContentMaxTablet,
      );
      expect(
        lifeOsContentMaxWidthFor(LifeOsWindowClass.expanded),
        LifeOSTokens.geometryContentMaxDesktop,
      );
    });

    testWidgets('LifeOsPageScaffold renders title, actions and body', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          LifeOsPageScaffold(
            title: 'Today',
            subtitle: 'Your day at a glance',
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => tapped += 1,
              ),
            ],
            body: const Text('Body content'),
          ),
        ),
      );
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Your day at a glance'), findsOneWidget);
      expect(find.text('Body content'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.settings));
      expect(tapped, 1);
    });

    testWidgets('LifeOsContentColumn clamps to the desktop max width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          const LifeOsContentColumn(
            child: SizedBox(key: Key('content'), width: 2000, height: 10),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const Key('content'))).width,
        LifeOSTokens.geometryContentMaxDesktop,
      );
    });

    testWidgets('LifeOsSectionHeader and LifeOsDefinitionRow render', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              LifeOsSectionHeader(
                title: 'Health',
                subtitle: 'Daily habits',
                actionLabel: 'See all',
                onAction: () {},
              ),
              const LifeOsDefinitionRow(label: 'Water', value: '6 / 8 cups'),
            ],
          ),
        ),
      );
      expect(find.text('Health'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);
      expect(find.text('6 / 8 cups'), findsOneWidget);
    });
  });

  group('interactive primitives', () {
    testWidgets('LifeOsInteractiveCard honours tap, selection and 48dp', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: SizedBox(
              width: 240,
              child: LifeOsInteractiveCard(
                onTap: () => taps += 1,
                selected: true,
                semanticsLabel: 'Open habit',
                child: const Text('Habit card'),
              ),
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel(RegExp('Open habit')), findsOneWidget);
      expect(
        tester.getSize(find.byType(LifeOsInteractiveCard)).height,
        greaterThanOrEqualTo(LifeOSTokens.spaceTouchTarget),
      );
      await tester.tap(find.text('Habit card'));
      expect(taps, 1);
    });

    testWidgets('LifeOsButton reports loading and secondary variants', (
      tester,
    ) async {
      var secondaryTaps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              const LifeOsButton(
                label: 'Saving',
                onPressed: null,
                isLoading: true,
              ),
              LifeOsSecondaryButton(
                label: 'Cancel',
                onPressed: () => secondaryTaps += 1,
              ),
              LifeOsDestructiveButton(
                label: 'Delete',
                filled: false,
                onPressed: () {},
              ),
            ],
          ),
        ),
      );
      expect(find.text('Saving'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      expect(secondaryTaps, 1);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('LifeOsIconButton has tooltip and 48dp target', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          LifeOsIconButton(
            icon: Icons.close,
            tooltip: 'Close',
            onPressed: () => taps += 1,
          ),
        ),
      );
      final size = tester.getSize(find.byType(LifeOsIconButton));
      expect(size.width, greaterThanOrEqualTo(LifeOSTokens.spaceTouchTarget));
      expect(size.height, greaterThanOrEqualTo(LifeOSTokens.spaceTouchTarget));
      await tester.tap(find.byType(LifeOsIconButton));
      expect(taps, 1);
    });
  });

  group('settings and selection components', () {
    testWidgets('LifeOsSettingsSection and rows render and tap', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          LifeOsSettingsSection(
            title: 'Appearance',
            footer: 'Applies everywhere',
            children: [
              LifeOsSettingsRow(
                title: 'Theme',
                subtitle: 'Dark',
                onTap: () => taps += 1,
              ),
              const LifeOsSettingsRow(
                title: 'Delete account',
                destructive: true,
                showChevron: false,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Applies everywhere'), findsOneWidget);
      await tester.tap(find.text('Theme'));
      expect(taps, 1);
      expect(find.text('Delete account'), findsOneWidget);
    });

    testWidgets('LifeOsSwitchRow toggles via the adaptive switch', (
      tester,
    ) async {
      bool? next;
      await tester.pumpWidget(
        _wrap(
          LifeOsSwitchRow(
            title: 'Weekly review',
            subtitle: 'Sunday evening',
            value: false,
            onChanged: (value) => next = value,
          ),
        ),
      );
      expect(find.byType(SwitchListTile), findsOneWidget);
      await tester.tap(find.text('Weekly review'));
      expect(next, isTrue);
    });

    testWidgets('LifeOsSegmentedChoice changes selection', (tester) async {
      String? chosen;
      await tester.pumpWidget(
        _wrap(
          LifeOsSegmentedChoice<String>(
            title: 'Language',
            selected: 'en',
            onSelected: (value) => chosen = value,
            options: const [
              LifeOsChoiceOption(value: 'en', label: 'English'),
              LifeOsChoiceOption(value: 'ar', label: 'العربية'),
            ],
          ),
        ),
      );
      await tester.tap(find.text('العربية'));
      expect(chosen, 'ar');
    });

    testWidgets('LifeOsFilterChipGroup toggles multi-select values', (
      tester,
    ) async {
      Set<String>? next;
      await tester.pumpWidget(
        _wrap(
          LifeOsFilterChipGroup<String>(
            multiSelect: true,
            selected: const {'health'},
            onChanged: (value) => next = value,
            options: const [
              LifeOsFilterOption(value: 'health', label: 'Health'),
              LifeOsFilterOption(value: 'finance', label: 'Finance'),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Finance'));
      expect(next, {'health', 'finance'});
      expect(
        tester.getSize(find.byType(LifeOsChip).first).height,
        greaterThanOrEqualTo(LifeOSTokens.geometryIosMinTouchTarget),
      );
    });

    testWidgets('LifeOsPillTabBar and tags render', (tester) async {
      var index = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              LifeOsPillTabBar(
                index: index,
                onChanged: (value) => index = value,
                tabs: const [
                  LifeOsTabItem(label: 'Day', icon: Icons.wb_sunny),
                  LifeOsTabItem(label: 'Week', icon: Icons.date_range),
                ],
              ),
              const LifeOsTag(label: 'Warning', tone: LifeOsTagTone.warning),
              const LifeOsPill(label: 'Pill', icon: Icons.bolt),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Week'));
      expect(index, 1);
      expect(find.text('Warning'), findsOneWidget);
      expect(find.text('Pill'), findsOneWidget);
    });
  });

  group('inputs and data viz', () {
    testWidgets('LifeOsTextField forwards text changes', (tester) async {
      String? changed;
      await tester.pumpWidget(
        _wrap(
          LifeOsTextField(
            label: 'Search',
            hint: 'Find anything',
            onChanged: (value) => changed = value,
          ),
        ),
      );
      expect(find.text('Search'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'water');
      expect(changed, 'water');
    });

    testWidgets('LifeOsDropdown renders the selected item', (tester) async {
      await tester.pumpWidget(
        _wrap(
          LifeOsDropdown<String>(
            label: 'Currency',
            value: 'EGP',
            onChanged: (_) {},
            items: const [
              LifeOsDropdownItem(value: 'EGP', label: 'EGP'),
              LifeOsDropdownItem(value: 'USD', label: 'USD'),
            ],
          ),
        ),
      );
      expect(find.text('EGP'), findsOneWidget);
    });

    testWidgets('metrics, chart frame and legend render', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SingleChildScrollView(
            child: Column(
              children: [
                LifeOsRingMetric(value: 68, label: 'Momentum'),
                LifeOsMeter(
                  value: 3,
                  max: 8,
                  label: 'Water',
                  caption: '3 of 8',
                ),
                LifeOsChartFrame(
                  title: 'Spending',
                  subtitle: 'This week',
                  legend: [
                    LifeOsLegendItem(
                      label: 'Needs',
                      color: LifeOSTokens.pillarFinance,
                    ),
                  ],
                  child: SizedBox(height: 42),
                ),
                LifeOsStatBlock(
                  label: 'Net worth',
                  value: 'EGP 12,350.50',
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Momentum'), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);
      expect(find.text('Spending'), findsOneWidget);
      expect(find.text('Needs'), findsOneWidget);
      expect(find.text('Net worth'), findsOneWidget);
    });
  });

  group('state views and adaptive chrome', () {
    testWidgets('banner tones, skeleton and empty search render', (
      tester,
    ) async {
      var retried = 0;
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                LifeOsBanner(
                  message: 'Sync paused',
                  tone: LifeOsBannerTone.warning,
                  actionLabel: 'Retry',
                  onAction: () => retried += 1,
                ),
                const LifeOsSkeletonList(rows: 2),
                const LifeOsSkeletonText(lines: 2),
                const LifeOsEmptySearch(
                  title: 'No matches',
                  message: 'Try again',
                ),
                const LifeOsNoResults(title: 'Nothing yet', message: 'Later'),
                const LifeOsSurface(
                  tone: LifeOsSurfaceTone.sunken,
                  child: Text('Surface body'),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Sync paused'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, 1);
      expect(find.text('No matches'), findsOneWidget);
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(find.text('Surface body'), findsOneWidget);
    });

    testWidgets('adaptive dialog shows a bottom sheet on phones', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final anchor = GlobalKey();
      await tester.pumpWidget(_wrap(SizedBox(key: anchor)));
      final future = showLifeOsAdaptiveDialog<void>(
        anchor.currentContext!,
        builder: (_) => const LifeOsAdaptiveDialog(
          title: 'Confirm',
          content: Text('Body'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LifeOsSheet), findsOneWidget);
      expect(find.byType(LifeOsAdaptiveDialog), findsOneWidget);
      Navigator.of(anchor.currentContext!).pop();
      await tester.pumpAndSettle();
      await future;
    });

    testWidgets('adaptive dialog shows a centered dialog on desktop', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final anchor = GlobalKey();
      await tester.pumpWidget(_wrap(SizedBox(key: anchor)));
      final future = showLifeOsAdaptiveDialog<void>(
        anchor.currentContext!,
        builder: (_) => const LifeOsAdaptiveDialog(
          title: 'Confirm',
          content: Text('Body'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(LifeOsSheet), findsNothing);
      Navigator.of(anchor.currentContext!).pop();
      await tester.pumpAndSettle();
      await future;
    });

    testWidgets('showLifeOsSnackBar presents a token snack bar', (
      tester,
    ) async {
      var undone = 0;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => LifeOsButton(
              label: 'Delete',
              onPressed: () => showLifeOsSnackBar(
                context,
                message: 'Item deleted',
                actionLabel: 'Undo',
                onAction: () => undone += 1,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Item deleted'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.tap(find.text('Undo'));
      expect(undone, 1);
    });
  });

  group('direction and formatting', () {
    test('directional icons mirror in RTL', () {
      expect(
        directionalIconData(Icons.arrow_back, TextDirection.rtl),
        Icons.arrow_forward,
      );
      expect(
        directionalIconData(Icons.arrow_back, TextDirection.ltr),
        Icons.arrow_back,
      );
      expect(
        directionalIconData(Icons.chevron_right, TextDirection.rtl),
        Icons.chevron_left,
      );
    });

    test('bidi isolates and amount grouping', () {
      expect(bidiIsolateLtr('EGP 1,234.50'), '\u2066EGP 1,234.50\u2069');
      expect(bidiIsolateRtl('مرحبا'), '\u2067مرحبا\u2069');
      expect(
        LifeOsFormatters.amount(value: 1234.5, currencySymbol: 'EGP'),
        '\u2066EGP1,234.50\u2069',
      );
      expect(
        LifeOsFormatters.amount(
          value: -99,
          currencySymbol: 'USD',
          symbolBefore: false,
        ),
        '\u2066-99.00 USD\u2069',
      );
    });

    testWidgets('LifeOsAmountText uses tabular figures', (tester) async {
      await tester.pumpWidget(
        _wrap(const LifeOsAmountText(value: 12.5, currencySymbol: 'EGP')),
      );
      final text = tester.widget<Text>(find.byType(Text));
      expect(text.style?.fontFeatures, const [FontFeature.tabularFigures()]);
    });
  });
}
