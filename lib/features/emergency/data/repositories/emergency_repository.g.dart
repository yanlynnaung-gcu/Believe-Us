// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'emergency_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(emergencyRepository)
final emergencyRepositoryProvider = EmergencyRepositoryProvider._();

final class EmergencyRepositoryProvider
    extends
        $FunctionalProvider<
          EmergencyRepository,
          EmergencyRepository,
          EmergencyRepository
        >
    with $Provider<EmergencyRepository> {
  EmergencyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'emergencyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$emergencyRepositoryHash();

  @$internal
  @override
  $ProviderElement<EmergencyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EmergencyRepository create(Ref ref) {
    return emergencyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EmergencyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EmergencyRepository>(value),
    );
  }
}

String _$emergencyRepositoryHash() =>
    r'768042d1baf5b91ee92bfbd32c0175ec31157b8e';
