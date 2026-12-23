// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'websocket_sync_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(webSocketSyncService)
final webSocketSyncServiceProvider = WebSocketSyncServiceProvider._();

final class WebSocketSyncServiceProvider
    extends
        $FunctionalProvider<
          WebSocketSyncService,
          WebSocketSyncService,
          WebSocketSyncService
        >
    with $Provider<WebSocketSyncService> {
  WebSocketSyncServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webSocketSyncServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webSocketSyncServiceHash();

  @$internal
  @override
  $ProviderElement<WebSocketSyncService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WebSocketSyncService create(Ref ref) {
    return webSocketSyncService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebSocketSyncService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebSocketSyncService>(value),
    );
  }
}

String _$webSocketSyncServiceHash() =>
    r'347a1e9d4c4606254d6677df1f7d7cd0b34c8f51';
