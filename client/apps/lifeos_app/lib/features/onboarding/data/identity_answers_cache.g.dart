// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'identity_answers_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The answers cache bound to the signed-in account.

@ProviderFor(identityAnswersCache)
final identityAnswersCacheProvider = IdentityAnswersCacheProvider._();

/// The answers cache bound to the signed-in account.

final class IdentityAnswersCacheProvider
    extends
        $FunctionalProvider<
          AsyncValue<IdentityAnswersCache>,
          IdentityAnswersCache,
          FutureOr<IdentityAnswersCache>
        >
    with
        $FutureModifier<IdentityAnswersCache>,
        $FutureProvider<IdentityAnswersCache> {
  /// The answers cache bound to the signed-in account.
  IdentityAnswersCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'identityAnswersCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$identityAnswersCacheHash();

  @$internal
  @override
  $FutureProviderElement<IdentityAnswersCache> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<IdentityAnswersCache> create(Ref ref) {
    return identityAnswersCache(ref);
  }
}

String _$identityAnswersCacheHash() =>
    r'b7cc3bfc91ba30a0a3d33d4769be2ea68919ee81';
