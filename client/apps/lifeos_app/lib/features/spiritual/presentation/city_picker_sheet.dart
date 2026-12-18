/// Calm, searchable city picker for the offline prayer engine (TASK-102,
/// T-W4-02).
///
/// This is Doc 07 §6.1's documented fallback for the Location pre-prompt:
/// a manual city choice keeps prayer anchors exact with zero permission and
/// zero network. T-W4-02 adds search, the current-city marker, the calculation
/// method selector, cancel/error states and an explicit note about location
/// sharing.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_location_store.dart';
import 'package:lifeos_app/features/spiritual/data/prayer_preferences.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:lifeos_app/features/spiritual/l10n/prayer_strings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the city picker sheet.
Future<void> showPrayerCityPicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _PrayerCityPickerSheet(),
  );
}

class _PrayerCityPickerSheet extends ConsumerStatefulWidget {
  const _PrayerCityPickerSheet();

  @override
  ConsumerState<_PrayerCityPickerSheet> createState() =>
      _PrayerCityPickerSheetState();
}

class _PrayerCityPickerSheetState
    extends ConsumerState<_PrayerCityPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LifeOsCity> _filtered(String localeCode) {
    final raw = _query.trim().toLowerCase();
    if (raw.isEmpty) return lifeOsCities;
    return lifeOsCities
        .where(
          (city) =>
              city.nameEn.toLowerCase().contains(raw) ||
              city.nameAr.contains(raw) ||
              city.id.contains(raw),
        )
        .toList();
  }

  Future<void> _selectCity(LifeOsCity city, PrayerStrings strings) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    await ref.read(prayerHorizonProvider.notifier).selectCity(city);
    if (!mounted) return;
    final result = ref.read(prayerHorizonProvider).value;
    if (result is PrayerHorizonFailureState) {
      setState(() {
        _busy = false;
        _error = strings.citySaveFailed;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _selectMethod(PrayerMethod method, PrayerStrings strings) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    await ref.read(prayerHorizonProvider.notifier).selectMethod(method);
    if (!mounted) return;
    final result = ref.read(prayerHorizonProvider).value;
    setState(() {
      _busy = false;
      if (result is PrayerHorizonFailureState) {
        _error = strings.methodSaveFailed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final arabic = locale.languageCode == 'ar';
    final strings = PrayerStrings.of(context);
    final currentCityId = ref.watch(selectedPrayerCityProvider).value?.id;
    final method =
        ref.watch(prayerPreferencesProvider).value?.method ??
        PrayerMethod.egyptian;
    final cities = _filtered(locale.languageCode);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceMd,
                0,
                LifeOSTokens.spaceXs,
                LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.horizonCityPickerTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Flexible(
                    child: LifeOsTextButton(
                      key: const ValueKey<String>('city-picker-cancel'),
                      label: strings.cancel,
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceMd,
                0,
                LifeOSTokens.spaceMd,
                LifeOSTokens.spaceXs,
              ),
              child: TextField(
                key: const ValueKey<String>('city-picker-search'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: strings.searchCitiesHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (cities.isEmpty)
                    Padding(
                      padding: const EdgeInsetsDirectional.all(
                        LifeOSTokens.spaceMd,
                      ),
                      child: Text(
                        strings.noCityMatches,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondary,
                        ),
                      ),
                    )
                  else
                    for (final city in cities)
                      ListTile(
                        key: ValueKey<String>('city-${city.id}'),
                        minVerticalPadding: LifeOSTokens.spaceXs,
                        leading: city.id == currentCityId
                            ? const Icon(
                                Icons.check_circle,
                                color: LifeOSTokens.pillarSpiritual,
                              )
                            : null,
                        title: Text(arabic ? city.nameAr : city.nameEn),
                        subtitle: Text(
                          city.id == currentCityId
                              ? strings.currentCity
                              : (arabic ? city.nameEn : city.nameAr),
                        ),
                        onTap: _busy
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                _selectCity(city, strings);
                              },
                      ),
                  const Divider(height: LifeOSTokens.spaceMd),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      LifeOSTokens.spaceMd,
                      LifeOSTokens.spaceXs,
                      LifeOSTokens.spaceMd,
                      LifeOSTokens.spaceXs,
                    ),
                    child: Text(
                      strings.methodTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      LifeOSTokens.spaceMd,
                      0,
                      LifeOSTokens.spaceMd,
                      LifeOSTokens.spaceSm,
                    ),
                    child: Wrap(
                      spacing: LifeOSTokens.spaceXs,
                      runSpacing: LifeOSTokens.spaceXs,
                      children: [
                        for (final option in PrayerMethod.values)
                          ChoiceChip(
                            key: ValueKey<String>('method-${option.slug}'),
                            label: Text(strings.methodLabel(option)),
                            selected: option == method,
                            onSelected: _busy
                                ? null
                                : (_) => _selectMethod(option, strings),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      LifeOSTokens.spaceMd,
                      0,
                      LifeOSTokens.spaceMd,
                      LifeOSTokens.spaceMd,
                    ),
                    child: Text(
                      strings.locationConsentNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceMd,
                  0,
                  LifeOSTokens.spaceMd,
                  LifeOSTokens.spaceSm,
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
