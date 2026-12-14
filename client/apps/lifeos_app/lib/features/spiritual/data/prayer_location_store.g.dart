// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prayer_location_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The user's chosen city, or null until they pick one.

@ProviderFor(SelectedPrayerCity)
final selectedPrayerCityProvider = SelectedPrayerCityProvider._();

/// The user's chosen city, or null until they pick one.
final class SelectedPrayerCityProvider
    extends $AsyncNotifierProvider<SelectedPrayerCity, LifeOsCity?> {
  /// The user's chosen city, or null until they pick one.
  SelectedPrayerCityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedPrayerCityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedPrayerCityHash();

  @$internal
  @override
  SelectedPrayerCity create() => SelectedPrayerCity();
}

String _$selectedPrayerCityHash() =>
    r'5c41f438e15f3e99f956a3c8c787341cb6ca731a';

/// The user's chosen city, or null until they pick one.

abstract class _$SelectedPrayerCity extends $AsyncNotifier<LifeOsCity?> {
  FutureOr<LifeOsCity?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LifeOsCity?>, LifeOsCity?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LifeOsCity?>, LifeOsCity?>,
              AsyncValue<LifeOsCity?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
