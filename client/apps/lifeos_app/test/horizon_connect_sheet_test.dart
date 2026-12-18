import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/calendar_connect_sheet.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

class _EmptyHorizon extends HorizonController {
  @override
  Future<HorizonState> build() async => const HorizonEmpty();
}

class _EmptyPrayer extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() async => const PrayerHorizonEmpty();
}

Widget _app(Brightness brightness) => ProviderScope(
  overrides: [
    horizonControllerProvider.overrideWith(_EmptyHorizon.new),
    prayerHorizonProvider.overrideWith(_EmptyPrayer.new),
  ],
  child: MaterialApp(
    theme: LifeOsTheme.build(brightness),
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: const Scaffold(body: HorizonScreen()),
  ),
);

void main() {
  testWidgets('calendar_connect_sheet_uses_light_surface_in_light_mode', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Brightness.light));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect a calendar'));
    await tester.pumpAndSettle();

    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.backgroundColor, LifeOSTokens.surfacesSurfaceLight);
    expect(
      calendarConnectSheetBackground(Brightness.light),
      LifeOSTokens.surfacesSurfaceLight,
    );
  });

  testWidgets('calendar_connect_sheet_uses_dark_surface_in_dark_mode', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Brightness.dark));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect a calendar'));
    await tester.pumpAndSettle();

    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.backgroundColor, LifeOSTokens.surfacesSurfaceDark);
    expect(
      calendarConnectSheetBackground(Brightness.dark),
      LifeOSTokens.surfacesSurfaceDark,
    );
  });
}
