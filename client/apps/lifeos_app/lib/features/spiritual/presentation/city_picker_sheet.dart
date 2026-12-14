/// Calm city picker for the offline prayer engine (TASK-102, D9).
///
/// This is Doc 07 §6.1's documented fallback for the Location pre-prompt:
/// a manual city choice keeps prayer anchors exact with zero permission and
/// zero network.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the city picker sheet.
Future<void> showPrayerCityPicker(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _PrayerCityPickerSheet(ref: ref),
  );
}

class _PrayerCityPickerSheet extends StatelessWidget {
  const _PrayerCityPickerSheet({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final arabic = locale.languageCode == 'ar';
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              LifeOSTokens.spaceMd,
              0,
              LifeOSTokens.spaceMd,
              LifeOSTokens.spaceXs,
            ),
            child: Text(
              l10n.horizonCityPickerTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: lifeOsCities.length,
              itemBuilder: (context, index) {
                final city = lifeOsCities[index];
                return ListTile(
                  minVerticalPadding: LifeOSTokens.spaceXs,
                  title: Text(arabic ? city.nameAr : city.nameEn),
                  subtitle: Text(arabic ? city.nameEn : city.nameAr),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref.read(prayerHorizonProvider.notifier).selectCity(city);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
