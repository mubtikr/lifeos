// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Appearance, language and first-run persistence.
///
/// Read once before the first frame in `main()` so the stored choices apply
/// with no flash (TASK-009 context 2); every setter writes the choice to the
/// platform preference store and updates the in-memory state immediately so
/// the `MaterialApp` rebuilds on the spot (AC 3, AC 6).

@ProviderFor(AppSettings)
final appSettingsProvider = AppSettingsProvider._();

/// Appearance, language and first-run persistence.
///
/// Read once before the first frame in `main()` so the stored choices apply
/// with no flash (TASK-009 context 2); every setter writes the choice to the
/// platform preference store and updates the in-memory state immediately so
/// the `MaterialApp` rebuilds on the spot (AC 3, AC 6).
final class AppSettingsProvider
    extends $AsyncNotifierProvider<AppSettings, AppSettingsState> {
  /// Appearance, language and first-run persistence.
  ///
  /// Read once before the first frame in `main()` so the stored choices apply
  /// with no flash (TASK-009 context 2); every setter writes the choice to the
  /// platform preference store and updates the in-memory state immediately so
  /// the `MaterialApp` rebuilds on the spot (AC 3, AC 6).
  AppSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appSettingsHash();

  @$internal
  @override
  AppSettings create() => AppSettings();
}

String _$appSettingsHash() => r'5004fb9ab35ceff0abc0f286ae706c07ffe7a425';

/// Appearance, language and first-run persistence.
///
/// Read once before the first frame in `main()` so the stored choices apply
/// with no flash (TASK-009 context 2); every setter writes the choice to the
/// platform preference store and updates the in-memory state immediately so
/// the `MaterialApp` rebuilds on the spot (AC 3, AC 6).

abstract class _$AppSettings extends $AsyncNotifier<AppSettingsState> {
  FutureOr<AppSettingsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<AppSettingsState>, AppSettingsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AppSettingsState>, AppSettingsState>,
              AsyncValue<AppSettingsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
