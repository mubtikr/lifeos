import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('WCAG AA contrast tokens', () {
    for (final brightness in Brightness.values) {
      final dark = brightness == Brightness.dark;
      final mode = dark ? 'dark' : 'light';
      final surfaces = <String, Color>{
        'canvas': dark
            ? LifeOSTokens.surfacesCanvasDark
            : LifeOSTokens.surfacesCanvasLight,
        'surface': dark
            ? LifeOSTokens.surfacesSurfaceDark
            : LifeOSTokens.surfacesSurfaceLight,
        'raised': dark
            ? LifeOSTokens.surfacesRaisedDark
            : LifeOSTokens.surfacesRaisedLight,
        'sunken': dark
            ? LifeOSTokens.surfacesSunkenDark
            : LifeOSTokens.surfacesSunkenLight,
      };

      test('all text roles pass 4.5:1 on every $mode surface', () {
        final textRoles = <String, Color>{
          'primary': LifeOsTheme.primaryText(brightness),
          'secondary': LifeOsTheme.secondaryText(brightness),
          'muted': LifeOsTheme.mutedText(brightness),
          'destructive': LifeOsTheme.destructiveText(brightness),
          'info': LifeOsTheme.infoText(brightness),
          for (final status in ['urgent', 'warning', 'positive'])
            'status.$status': LifeOsTheme.statusText(brightness, status),
          for (final pillar in [
            'highlight',
            'spiritual',
            'health',
            'finance',
            'family',
            'knowledge',
          ])
            'pillarInk.$pillar': LifeOsTheme.pillarInk(brightness, pillar),
        };
        for (final surface in surfaces.entries) {
          for (final role in textRoles.entries) {
            final ratio = _contrast(role.value, surface.value);
            expect(
              ratio,
              greaterThanOrEqualTo(4.5),
              reason: '$mode ${role.key} on ${surface.key} = $ratio',
            );
          }
        }
      });

      test('focus ring passes 3:1 on every $mode surface', () {
        final ring = LifeOsTheme.focusRing(brightness);
        for (final surface in surfaces.entries) {
          final ratio = _contrast(ring, surface.value);
          expect(
            ratio,
            greaterThanOrEqualTo(3.0),
            reason: '$mode focus on ${surface.key} = $ratio',
          );
        }
      });

      test('semantic containers pass on $mode theme', () {
        const highlight = LifeOSTokens.pillarHighlight;
        final onAccent = dark
            ? LifeOSTokens.textOnAccentDark
            : LifeOSTokens.textOnAccentLight;
        expect(_contrast(onAccent, highlight), greaterThanOrEqualTo(4.5));

        final destructiveBg = LifeOsTheme.destructiveText(brightness);
        final onDestructive = dark
            ? LifeOSTokens.destructiveOnDark
            : LifeOSTokens.destructiveOnLight;
        expect(
          _contrast(onDestructive, destructiveBg),
          greaterThanOrEqualTo(4.5),
        );

        final dangerContainer = dark
            ? LifeOSTokens.destructiveContainerDark
            : LifeOSTokens.destructiveContainerLight;
        expect(
          _contrast(LifeOsTheme.destructiveText(brightness), dangerContainer),
          greaterThanOrEqualTo(4.5),
        );

        final infoContainer = dark
            ? LifeOSTokens.surfacesInfoSurfaceDark
            : LifeOSTokens.surfacesInfoSurfaceLight;
        expect(
          _contrast(LifeOsTheme.infoText(brightness), infoContainer),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });

  group('LifeOsTheme', () {
    test('builds dark and light surfaces from tokens', () {
      final dark = LifeOsTheme.build(Brightness.dark);
      final light = LifeOsTheme.build(Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(light.brightness, Brightness.light);
      expect(dark.scaffoldBackgroundColor, LifeOSTokens.surfacesCanvasDark);
      expect(light.scaffoldBackgroundColor, LifeOSTokens.surfacesCanvasLight);
      expect(dark.colorScheme.surface, LifeOSTokens.surfacesSurfaceDark);
      expect(light.colorScheme.surface, LifeOSTokens.surfacesSurfaceLight);
      expect(dark.colorScheme.onSurface, LifeOSTokens.textPrimaryDark);
      expect(light.colorScheme.onSurface, LifeOSTokens.textPrimaryLight);
      expect(dark.colorScheme.error, LifeOSTokens.destructiveTextDark);
      expect(light.colorScheme.error, LifeOSTokens.destructiveTextLight);
      expect(dark.dividerTheme.color, LifeOSTokens.surfacesBorderSubtleDark);
      expect(light.dividerTheme.color, LifeOSTokens.surfacesBorderSubtleLight);
    });

    test('semantic typography roles drive TextTheme', () {
      final theme = LifeOsTheme.build(Brightness.dark);
      final text = theme.textTheme;
      expect(text.displayLarge?.fontSize, LifeOSTokens.typeDisplayLgSize);
      expect(
        text.displayLarge?.fontWeight,
        FontWeight.w700,
      );
      expect(
        text.displayLarge?.letterSpacing,
        LifeOSTokens.typeDisplayLgTracking,
      );
      expect(text.headlineLarge?.fontSize, LifeOSTokens.typeHeadlineSize);
      expect(text.titleLarge?.fontSize, LifeOSTokens.typeTitleLgSize);
      expect(text.titleMedium?.fontWeight, FontWeight.w600);
      expect(text.bodyMedium?.fontSize, LifeOSTokens.typeBodyMdSize);
      expect(text.bodyMedium?.fontWeight, FontWeight.w400);
      expect(text.labelSmall?.fontSize, LifeOSTokens.typeLabelSmSize);
      expect(text.labelMedium?.letterSpacing, LifeOSTokens.typeLabelMdTracking);
      // Semantic role extension mirrors the Material slots.
      expect(text.titleLg?.fontSize, LifeOSTokens.typeTitleLgSize);
      expect(text.bodyMd?.fontSize, LifeOSTokens.typeBodyMdSize);
      expect(text.labelMd?.fontSize, LifeOSTokens.typeLabelMdSize);
      // Numeric data roles carry tabular figures.
      expect(text.data?.fontSize, LifeOSTokens.typeDataSize);
      expect(text.dataSm?.fontSize, LifeOSTokens.typeDataSmSize);
      expect(
        text.data?.fontFeatures,
        const [FontFeature.tabularFigures()],
      );
    });

    test('Arabic locale widens line height by the token factor', () {
      final en = LifeOsTheme.build(Brightness.dark, locale: const Locale('en'));
      final ar = LifeOsTheme.build(Brightness.dark, locale: const Locale('ar'));
      final enHeight = en.textTheme.bodyMedium!.height!;
      final arHeight = ar.textTheme.bodyMedium!.height!;
      expect(
        arHeight / enHeight,
        closeTo(LifeOSTokens.typographyArabicLineHeightFactor, 0.001),
      );
      expect(ar.textTheme.bodyMedium?.fontFamilyFallback, isNotEmpty);
    });

    test('platform geometry adapts Windows/macOS vs mobile', () {
      expect(LifeOsTheme.cardRadiusForPlatform(TargetPlatform.macOS), 12);
      expect(LifeOsTheme.cardRadiusForPlatform(TargetPlatform.windows), 12);
      expect(LifeOsTheme.cardRadiusForPlatform(TargetPlatform.iOS), 16);
      expect(LifeOsTheme.cardRadiusForPlatform(TargetPlatform.android), 16);
      expect(
        LifeOsTheme.controlHeightForPlatform(TargetPlatform.macOS),
        LifeOSTokens.geometryControlHeightDesktop,
      );
      expect(
        LifeOsTheme.controlHeightForPlatform(TargetPlatform.windows),
        LifeOSTokens.geometryControlHeightDesktop,
      );
      expect(
        LifeOsTheme.controlHeightForPlatform(TargetPlatform.android),
        LifeOSTokens.geometryControlHeightTouch,
      );
    });

    test('component themes are populated from tokens', () {
      final theme = LifeOsTheme.build(Brightness.light);
      expect(theme.cardTheme.color, LifeOSTokens.surfacesSurfaceLight);
      expect(
        theme.dialogTheme.backgroundColor,
        LifeOSTokens.surfacesSurfaceLight,
      );
      expect(
        theme.bottomSheetTheme.modalBackgroundColor,
        LifeOSTokens.surfacesSurfaceLight,
      );
      expect(
        theme.inputDecorationTheme.fillColor,
        LifeOSTokens.surfacesSunkenLight,
      );
      expect(theme.filledButtonTheme.style, isNotNull);
      expect(theme.outlinedButtonTheme.style, isNotNull);
      expect(theme.textButtonTheme.style, isNotNull);
      expect(theme.segmentedButtonTheme.style, isNotNull);
      expect(
        theme.navigationBarTheme.backgroundColor,
        LifeOSTokens.surfacesSurfaceLight,
      );
      expect(
        theme.navigationRailTheme.backgroundColor,
        LifeOSTokens.surfacesSurfaceLight,
      );
      expect(theme.chipTheme.selectedColor, LifeOSTokens.surfacesSelectedLight);
      expect(
        theme.snackBarTheme.backgroundColor,
        LifeOSTokens.textPrimaryLight,
      );
      expect(theme.pageTransitionsTheme.builders, isNotEmpty);
    });
  });

  group('LifeOsMotion', () {
    testWidgets('reduced motion zeroes transition durations', (tester) async {
      LifeOsWindowClass? windowClass;
      bool? reduced;
      Duration? fast;
      Duration? standard;
      Duration? slow;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                reduced = LifeOsMotion.reducedOf(context);
                fast = LifeOsMotion.fastOf(context);
                standard = LifeOsMotion.standardOf(context);
                slow = LifeOsMotion.slowOf(context);
                windowClass = LifeOsWindowClassScope.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(reduced, isTrue);
      expect(fast, Duration.zero);
      expect(standard, Duration.zero);
      expect(slow, Duration.zero);
      expect(windowClass, LifeOsWindowClass.compact);
    });

    testWidgets('default motion uses token durations', (tester) async {
      late BuildContext captured;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(1200, 800)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) {
                captured = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(LifeOsMotion.reducedOf(captured), isFalse);
      expect(LifeOsMotion.fastOf(captured), LifeOSTokens.motionFast);
      expect(LifeOsMotion.standardOf(captured), LifeOSTokens.motionStandard);
      expect(LifeOsMotion.slowOf(captured), LifeOSTokens.motionSlow);
      expect(
        LifeOsWindowClassScope.of(captured),
        LifeOsWindowClass.expanded,
      );
    });

    testWidgets('LoadingShimmer stops animating under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: LifeOsTheme.build(Brightness.dark),
            home: const Scaffold(body: LoadingShimmer()),
          ),
        ),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 2),
      );
      expect(
        find.descendant(
          of: find.byType(LoadingShimmer),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
    });
  });
}
