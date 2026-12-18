import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/widgets/directional_icon.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child, TextDirection direction) => MaterialApp(
  home: Directionality(
    textDirection: direction,
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  test('directional icon contract matches Material conventions', () {
    expect(Icons.favorite_border.matchTextDirection, isFalse);
    expect(Icons.arrow_back.matchTextDirection, isTrue);
    expect(Icons.chevron_right.matchTextDirection, isTrue);
  });

  testWidgets('DirectionalIcon renders untouched in LTR', (tester) async {
    await tester.pumpWidget(
      _host(
        const DirectionalIcon(Icons.favorite_border, semanticLabel: 'Fav'),
        TextDirection.ltr,
      ),
    );
    expect(
      find.descendant(
        of: find.byType(DirectionalIcon),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.icon, Icons.favorite_border);
    expect(icon.semanticLabel, 'Fav');
    expect(find.bySemanticsLabel('Fav'), findsOneWidget);
  });

  testWidgets('DirectionalIcon mirrors the glyph in RTL', (tester) async {
    await tester.pumpWidget(
      _host(
        const DirectionalIcon(Icons.favorite_border),
        TextDirection.rtl,
      ),
    );
    final transformFinder = find.descendant(
      of: find.byType(DirectionalIcon),
      matching: find.byType(Transform),
    );
    expect(transformFinder, findsOneWidget);
    final matrix = tester.widget<Transform>(transformFinder).transform;
    expect(matrix.entry(0, 0), -1.0);
    expect(matrix.entry(1, 1), 1.0);
    expect(find.byType(Icon), findsOneWidget);
  });

  testWidgets('DirectionalIcon rejects built-in directional icons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const DirectionalIcon(Icons.arrow_back), TextDirection.rtl),
    );
    expect(tester.takeException(), isA<AssertionError>());
  });

  test('lib never branches on isRtl to flip icons manually', () {
    final pattern = RegExp(r'isRtl\s*\?');
    final hits = <String>[];
    for (final entity in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!entity.path.endsWith('.dart')) continue;
      if (entity.path.contains('/l10n/')) continue;
      final lines = entity.readAsLinesSync();
      for (var index = 0; index < lines.length; index++) {
        final line = lines[index];
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//')) continue;
        if (pattern.hasMatch(line)) {
          hits.add('${entity.path}:${index + 1}');
        }
      }
    }
    expect(hits, isEmpty, reason: 'Manual RTL icon branches: $hits');
  });
}
