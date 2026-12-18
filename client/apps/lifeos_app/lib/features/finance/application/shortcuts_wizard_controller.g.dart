// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shortcuts_wizard_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Drives the wizard steps, template metadata/share flow and dry-run sandbox.

@ProviderFor(ShortcutsWizardController)
final shortcutsWizardControllerProvider = ShortcutsWizardControllerProvider._();

/// Drives the wizard steps, template metadata/share flow and dry-run sandbox.
final class ShortcutsWizardControllerProvider
    extends $NotifierProvider<ShortcutsWizardController, ShortcutsWizardState> {
  /// Drives the wizard steps, template metadata/share flow and dry-run sandbox.
  ShortcutsWizardControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shortcutsWizardControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shortcutsWizardControllerHash();

  @$internal
  @override
  ShortcutsWizardController create() => ShortcutsWizardController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShortcutsWizardState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShortcutsWizardState>(value),
    );
  }
}

String _$shortcutsWizardControllerHash() =>
    r'7d4e733a7a4df73f2de302d82375747f612cd49e';

/// Drives the wizard steps, template metadata/share flow and dry-run sandbox.

abstract class _$ShortcutsWizardController
    extends $Notifier<ShortcutsWizardState> {
  ShortcutsWizardState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ShortcutsWizardState, ShortcutsWizardState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ShortcutsWizardState, ShortcutsWizardState>,
              ShortcutsWizardState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
