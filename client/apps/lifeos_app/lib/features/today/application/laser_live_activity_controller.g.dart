// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'laser_live_activity_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the Laser toggle, the widget snapshot and the Live Activity.

@ProviderFor(LaserLiveActivity)
final laserLiveActivityProvider = LaserLiveActivityProvider._();

/// Owns the Laser toggle, the widget snapshot and the Live Activity.
final class LaserLiveActivityProvider
    extends $NotifierProvider<LaserLiveActivity, LaserLiveState> {
  /// Owns the Laser toggle, the widget snapshot and the Live Activity.
  LaserLiveActivityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'laserLiveActivityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$laserLiveActivityHash();

  @$internal
  @override
  LaserLiveActivity create() => LaserLiveActivity();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LaserLiveState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LaserLiveState>(value),
    );
  }
}

String _$laserLiveActivityHash() => r'a92fc22ad7926e3a74e11f05cd23fd037caa458d';

/// Owns the Laser toggle, the widget snapshot and the Live Activity.

abstract class _$LaserLiveActivity extends $Notifier<LaserLiveState> {
  LaserLiveState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LaserLiveState, LaserLiveState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LaserLiveState, LaserLiveState>,
              LaserLiveState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
