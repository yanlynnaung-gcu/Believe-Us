// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_location_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PartnerLocationNotifier)
final partnerLocationProvider = PartnerLocationNotifierProvider._();

final class PartnerLocationNotifierProvider
    extends $NotifierProvider<PartnerLocationNotifier, PartnerLocationStatus> {
  PartnerLocationNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'partnerLocationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$partnerLocationNotifierHash();

  @$internal
  @override
  PartnerLocationNotifier create() => PartnerLocationNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PartnerLocationStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PartnerLocationStatus>(value),
    );
  }
}

String _$partnerLocationNotifierHash() =>
    r'87e9e6c2ef712055912f5389271496cc8c1d50fc';

abstract class _$PartnerLocationNotifier
    extends $Notifier<PartnerLocationStatus> {
  PartnerLocationStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PartnerLocationStatus, PartnerLocationStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PartnerLocationStatus, PartnerLocationStatus>,
              PartnerLocationStatus,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
