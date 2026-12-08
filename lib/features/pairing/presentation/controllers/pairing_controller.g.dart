// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pairing_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PairingController)
final pairingControllerProvider = PairingControllerProvider._();

final class PairingControllerProvider
    extends $NotifierProvider<PairingController, PairingUIState> {
  PairingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pairingControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pairingControllerHash();

  @$internal
  @override
  PairingController create() => PairingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PairingUIState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PairingUIState>(value),
    );
  }
}

String _$pairingControllerHash() => r'8d1a896f8e659c0c4c9411753b13cbf6c2a72c62';

abstract class _$PairingController extends $Notifier<PairingUIState> {
  PairingUIState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PairingUIState, PairingUIState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PairingUIState, PairingUIState>,
              PairingUIState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
