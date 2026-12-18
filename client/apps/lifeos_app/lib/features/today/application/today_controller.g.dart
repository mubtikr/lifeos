// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Builds Today Home's face from the cache.

@ProviderFor(TodayHome)
final todayHomeProvider = TodayHomeProvider._();

/// Builds Today Home's face from the cache.
final class TodayHomeProvider
    extends $AsyncNotifierProvider<TodayHome, TodayHomeState> {
  /// Builds Today Home's face from the cache.
  TodayHomeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayHomeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayHomeHash();

  @$internal
  @override
  TodayHome create() => TodayHome();
}

String _$todayHomeHash() => r'a4e466c70a41e2aaacb9a82c7526a4665d143a3b';

/// Builds Today Home's face from the cache.

abstract class _$TodayHome extends $AsyncNotifier<TodayHomeState> {
  FutureOr<TodayHomeState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TodayHomeState>, TodayHomeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TodayHomeState>, TodayHomeState>,
              AsyncValue<TodayHomeState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
