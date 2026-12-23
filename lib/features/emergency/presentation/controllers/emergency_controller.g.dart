// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'emergency_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(EmergencyController)
final emergencyControllerProvider = EmergencyControllerProvider._();

final class EmergencyControllerProvider
    extends $NotifierProvider<EmergencyController, EmergencyState> {
  EmergencyControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'emergencyControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$emergencyControllerHash();

  @$internal
  @override
  EmergencyController create() => EmergencyController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EmergencyState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EmergencyState>(value),
    );
  }
}

String _$emergencyControllerHash() =>
    r'5adfc1d24bc875c537996b92f2b712fc7798b13e';

abstract class _$EmergencyController extends $Notifier<EmergencyState> {
  EmergencyState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<EmergencyState, EmergencyState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EmergencyState, EmergencyState>,
              EmergencyState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
