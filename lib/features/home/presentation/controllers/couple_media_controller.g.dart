// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'couple_media_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CoupleMediaController)
final coupleMediaControllerProvider = CoupleMediaControllerProvider._();

final class CoupleMediaControllerProvider
    extends $NotifierProvider<CoupleMediaController, CoupleMediaState> {
  CoupleMediaControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coupleMediaControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coupleMediaControllerHash();

  @$internal
  @override
  CoupleMediaController create() => CoupleMediaController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CoupleMediaState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CoupleMediaState>(value),
    );
  }
}

String _$coupleMediaControllerHash() =>
    r'094a7845ac8b3ce62ba1bc905788d2e1c0d8c55f';

abstract class _$CoupleMediaController extends $Notifier<CoupleMediaState> {
  CoupleMediaState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CoupleMediaState, CoupleMediaState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CoupleMediaState, CoupleMediaState>,
              CoupleMediaState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
