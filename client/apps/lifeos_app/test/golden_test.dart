@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/main.dart';
import 'package:material_ui/material_ui.dart';

typedef _Variant = ({String name, Brightness brightness, Locale locale});

void main() {
  const variants = <_Variant>[
    (name: 'today_dark_en', brightness: Brightness.dark, locale: Locale('en')),
    (
      name: 'today_light_en',
      brightness: Brightness.light,
      locale: Locale('en'),
    ),
    (
      name: 'today_dark_rtl_ar',
      brightness: Brightness.dark,
      locale: Locale('ar'),
    ),
  ];

  for (final variant in variants) {
    testWidgets('golden ${variant.name}', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LifeOsApp(brightness: variant.brightness, locale: variant.locale),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(LifeOsApp),
        matchesGoldenFile('goldens/${variant.name}.png'),
      );
    });
  }
}
