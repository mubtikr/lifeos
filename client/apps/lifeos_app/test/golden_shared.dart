import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One golden variant: the three mandatory renderings (Obsidian Dark EN, Warm
/// Paper Light EN, Obsidian Dark RTL AR — Doc 01 §8-16) plus the 1.3× Dynamic
/// Type doubles (Doc 01 §8-15).
typedef GoldenVariant = ({
  String name,
  Brightness brightness,
  Locale locale,
  double textScale,
});

/// The canonical six variants every touched screen renders.
const goldenVariants = <GoldenVariant>[
  (
    name: 'dark_en',
    brightness: Brightness.dark,
    locale: Locale('en'),
    textScale: 1,
  ),
  (
    name: 'light_en',
    brightness: Brightness.light,
    locale: Locale('en'),
    textScale: 1,
  ),
  (
    name: 'dark_rtl_ar',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1,
  ),
  (
    name: 'dark_en_t13',
    brightness: Brightness.dark,
    locale: Locale('en'),
    textScale: 1.3,
  ),
  (
    name: 'light_en_t13',
    brightness: Brightness.light,
    locale: Locale('en'),
    textScale: 1.3,
  ),
  (
    name: 'dark_rtl_ar_t13',
    brightness: Brightness.dark,
    locale: Locale('ar'),
    textScale: 1.3,
  ),
];

const _fontAssets = <String, List<String>>{
  'Inter': [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ],
  'IBMPlexSansArabic': [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ],
};

/// Loads the app's real bundled fonts into the test engine.
///
/// Doc 09 v3.6-1: without this the harness renders the engine's block test
/// font, so every golden's text is solid rectangles. Every golden file calls
/// this in `setUpAll`; the renders must show the same glyphs the device shows.
Future<void> loadAppFonts() async {
  for (final entry in _fontAssets.entries) {
    final loader = FontLoader(entry.key);
    for (final asset in entry.value) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }
  await _loadMaterialIconFont();
}

/// Icons are glyphs too: without the MaterialIcons font the runner draws every
/// icon as a hollow box in the goldens. Load the SDK artifact when present (it
/// always is in a normal `flutter test` environment); the app itself bundles
/// the same font through `uses-material-design`.
Future<void> _loadMaterialIconFont() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) return;
  final file = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (!file.existsSync()) return;
  final bytes = ByteData.sublistView(file.readAsBytesSync());
  final loader = FontLoader('MaterialIcons')..addFont(Future.value(bytes));
  await loader.load();
}

/// Wraps [home] in the app shell for a golden variant.
Widget goldenApp({
  required Widget home,
  required GoldenVariant variant,
  // `Override` is intentionally not exported by flutter_riverpod 3.x, so the
  // test helper accepts the overrides as objects and lets inference cast.
  List<Object> overrides = const [],
}) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: MaterialApp(
      theme: LifeOsTheme.build(variant.brightness),
      locale: variant.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
      debugShowCheckedModeBanner: false,
    ),
  );
}

/// Applies the variant's viewport (390×844 @1x) and text scale to the tester,
/// registering the resets so each test leaves the binding clean.
void applyVariant(
  WidgetTester tester,
  GoldenVariant variant, {
  Size surface = const Size(390, 844),
}) {
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = variant.textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Lets `Image.asset` decode real pixels before the golden snapshot: asset
/// images load asynchronously and `pumpAndSettle` does not await I/O.
Future<void> precacheGoldenImages(
  WidgetTester tester,
  List<String> assets,
) async {
  final context = tester.element(find.byType(MaterialApp));
  await tester.runAsync(() async {
    for (final asset in assets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}
