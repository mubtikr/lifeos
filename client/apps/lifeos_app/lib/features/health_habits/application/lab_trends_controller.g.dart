// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lab_trends_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads the Doctor Summary Markdown for the export sheet.

@ProviderFor(LabSummaryController)
final labSummaryControllerProvider = LabSummaryControllerProvider._();

/// Loads the Doctor Summary Markdown for the export sheet.
final class LabSummaryControllerProvider
    extends $AsyncNotifierProvider<LabSummaryController, LabSummaryState> {
  /// Loads the Doctor Summary Markdown for the export sheet.
  LabSummaryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'labSummaryControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$labSummaryControllerHash();

  @$internal
  @override
  LabSummaryController create() => LabSummaryController();
}

String _$labSummaryControllerHash() =>
    r'b5a837bb3675c435af5d55f1dd1a5d86e14c5886';

/// Loads the Doctor Summary Markdown for the export sheet.

abstract class _$LabSummaryController extends $AsyncNotifier<LabSummaryState> {
  FutureOr<LabSummaryState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LabSummaryState>, LabSummaryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LabSummaryState>, LabSummaryState>,
              AsyncValue<LabSummaryState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
