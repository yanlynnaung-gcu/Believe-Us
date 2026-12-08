// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'anniversary_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(AnniversaryNotifier)
final anniversaryProvider = AnniversaryNotifierProvider._();

final class AnniversaryNotifierProvider
    extends $NotifierProvider<AnniversaryNotifier, AnniversaryEngineState> {
  AnniversaryNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'anniversaryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$anniversaryNotifierHash();

  @$internal
  @override
  AnniversaryNotifier create() => AnniversaryNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnniversaryEngineState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnniversaryEngineState>(value),
    );
  }
}

String _$anniversaryNotifierHash() =>
    r'cef11600e3d62f99a717428ffbeb0c93771ad874';

abstract class _$AnniversaryNotifier extends $Notifier<AnniversaryEngineState> {
  AnniversaryEngineState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AnniversaryEngineState, AnniversaryEngineState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AnniversaryEngineState, AnniversaryEngineState>,
              AnniversaryEngineState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
