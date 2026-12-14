// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menubar_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads the summary, drives the Laser toggle and refreshes while visible.

@ProviderFor(MenubarController)
final menubarControllerProvider = MenubarControllerProvider._();

/// Loads the summary, drives the Laser toggle and refreshes while visible.
final class MenubarControllerProvider
    extends $AsyncNotifierProvider<MenubarController, MenubarState> {
  /// Loads the summary, drives the Laser toggle and refreshes while visible.
  MenubarControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'menubarControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$menubarControllerHash();

  @$internal
  @override
  MenubarController create() => MenubarController();
}

String _$menubarControllerHash() => r'9c9e900f3187e8877709a4daaa14d8067464275a';

/// Loads the summary, drives the Laser toggle and refreshes while visible.

abstract class _$MenubarController extends $AsyncNotifier<MenubarState> {
  FutureOr<MenubarState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<MenubarState>, MenubarState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MenubarState>, MenubarState>,
              AsyncValue<MenubarState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
