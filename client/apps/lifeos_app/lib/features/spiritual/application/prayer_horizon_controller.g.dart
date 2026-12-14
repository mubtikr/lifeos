// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prayer_horizon_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The source of prayer snapshots; overridable in tests and goldens.

@ProviderFor(prayerTimesSource)
final prayerTimesSourceProvider = PrayerTimesSourceProvider._();

/// The source of prayer snapshots; overridable in tests and goldens.

final class PrayerTimesSourceProvider
    extends
        $FunctionalProvider<
          OfflinePrayerTimesSource,
          OfflinePrayerTimesSource,
          OfflinePrayerTimesSource
        >
    with $Provider<OfflinePrayerTimesSource> {
  /// The source of prayer snapshots; overridable in tests and goldens.
  PrayerTimesSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'prayerTimesSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$prayerTimesSourceHash();

  @$internal
  @override
  $ProviderElement<OfflinePrayerTimesSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OfflinePrayerTimesSource create(Ref ref) {
    return prayerTimesSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OfflinePrayerTimesSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OfflinePrayerTimesSource>(value),
    );
  }
}

String _$prayerTimesSourceHash() => r'be0c56693f660e8374e2d6c79d20bf061d43cd0c';

/// Computes the prayer horizon for the selected city.

@ProviderFor(PrayerHorizon)
final prayerHorizonProvider = PrayerHorizonProvider._();

/// Computes the prayer horizon for the selected city.
final class PrayerHorizonProvider
    extends $AsyncNotifierProvider<PrayerHorizon, PrayerHorizonState> {
  /// Computes the prayer horizon for the selected city.
  PrayerHorizonProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'prayerHorizonProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$prayerHorizonHash();

  @$internal
  @override
  PrayerHorizon create() => PrayerHorizon();
}

String _$prayerHorizonHash() => r'310b7fedaa96c68d977f03e65c04b4ff2fdfb61d';

/// Computes the prayer horizon for the selected city.

abstract class _$PrayerHorizon extends $AsyncNotifier<PrayerHorizonState> {
  FutureOr<PrayerHorizonState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PrayerHorizonState>, PrayerHorizonState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PrayerHorizonState>, PrayerHorizonState>,
              AsyncValue<PrayerHorizonState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
