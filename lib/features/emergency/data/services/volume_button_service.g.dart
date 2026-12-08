// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'volume_button_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(volumeButtonService)
final volumeButtonServiceProvider = VolumeButtonServiceProvider._();

final class VolumeButtonServiceProvider
    extends
        $FunctionalProvider<
          VolumeButtonService,
          VolumeButtonService,
          VolumeButtonService
        >
    with $Provider<VolumeButtonService> {
  VolumeButtonServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'volumeButtonServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$volumeButtonServiceHash();

  @$internal
  @override
  $ProviderElement<VolumeButtonService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VolumeButtonService create(Ref ref) {
    return volumeButtonService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VolumeButtonService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VolumeButtonService>(value),
    );
  }
}

String _$volumeButtonServiceHash() =>
    r'643d37c2edfa14c3b44c20bc438161378bc4438d';
