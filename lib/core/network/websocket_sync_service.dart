import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/core/network/websocket_event.dart';
import 'package:thae_nge_lay/core/network/websocket_reconnect_tracker.dart';
import 'package:thae_nge_lay/core/storage/local_storage_service.dart';

export 'websocket_event.dart';

part 'websocket_sync_service.g.dart';

class WebSocketSyncService with WidgetsBindingObserver {
  static const bool _kVerboseWsLogs =
      bool.fromEnvironment('VERBOSE_WS_LOGS', defaultValue: false);

  final String? Function()? _tokenProvider;
  bool _observerAttached = false;
  bool _isBackgrounded = false;

  WebSocketSyncService({String? Function()? tokenProvider})
      : _tokenProvider = tokenProvider {
    try {
      WidgetsBinding.instance.addObserver(this);
      _observerAttached = true;
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isBackgrounded = true;
      _pingTimer?.cancel();
      _pingTimer = null;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
    } else if (state == AppLifecycleState.resumed) {
      _isBackgrounded = false;
      if (_currentUserId != null) {
        if (_channel != null && isConnected) {
          _startPing();
          _subscribe();
        } else if (!_isConnecting) {
          connect();
        }
      }
    }
  }

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  Timer? _pingTimer;

  String? _currentUserId;
  String? _currentCoupleSpaceId;
  bool _isConnecting = false;

  final WebSocketReconnectTracker _tracker = WebSocketReconnectTracker();

  final StreamController<WebSocketEvent> _eventController =
      StreamController<WebSocketEvent>.broadcast();
  final StreamController<void> _connectedController =
      StreamController<void>.broadcast();

  Stream<WebSocketEvent> get eventStream => _eventController.stream;
  Stream<void> get onConnectedStream => _connectedController.stream;

  bool get isConnected => _channel != null && !_isConnecting;
  String? get currentUserId => _currentUserId;
  String? get currentCoupleSpaceId => _currentCoupleSpaceId;

  Stream<WebSocketEvent> onEvent(String eventType) {
    return _eventController.stream.where((e) => e.event == eventType);
  }

  /// Simulation hook for testing incoming WebSocket events
  @visibleForTesting
  void simulateIncomingEvent(WebSocketEvent event) {
    _eventController.add(event);
  }

  // High-frequency events silenced in logs to prevent CPU & console saturation
  static const Set<String> _highFrequencyEvents = {
    'PONG',
    'PING',
    'HEARTBEAT',
    'LOCATION_UPDATE',
    'LOCATION_HEARTBEAT',
  };

  void sendEvent({
    required String event,
    required Map<String, dynamic> data,
    String? topic,
  }) {
    if (_channel != null && _currentCoupleSpaceId != null && _currentCoupleSpaceId!.isNotEmpty) {
      try {
        final payload = jsonEncode({
          'action': 'EVENT',
          'event': event,
          'coupleSpaceId': _currentCoupleSpaceId!,
          'senderId': _currentUserId ?? '',
          'topic': topic ?? '/topic/couple.${_currentCoupleSpaceId!}.status',
          'data': data,
        });
        _channel!.sink.add(payload);
        if (kDebugMode && _kVerboseWsLogs && !_highFrequencyEvents.contains(event.toUpperCase())) {
          debugPrint('[WebSocket] Sent event $event: $payload');
        }
      } catch (e) {
        if (kDebugMode && _kVerboseWsLogs) {
          debugPrint('[WebSocket] Send event error: $e');
        }
      }
    }
  }

  void updateCredentials({required String? userId, required String? coupleSpaceId}) {
    final changed = _currentUserId != userId || _currentCoupleSpaceId != coupleSpaceId;
    _currentUserId = userId;
    _currentCoupleSpaceId = coupleSpaceId;

    if (userId == null) {
      _reconnectTimer?.cancel();
      _isConnecting = false;
      _cleanup();
      return;
    }

    if (changed) {
      if (_channel != null && isConnected) {
        _subscribe();
      } else {
        connect();
      }
    } else if (_channel == null && !_isConnecting) {
      connect();
    }
  }

  Uri _buildAuthenticatedWsUri() {
    final baseUri = Uri.parse(ApiEndpoints.wsUrl);
    final token = _tokenProvider?.call();
    if (token == null || token.isEmpty) {
      return baseUri;
    }
    final queryParams = Map<String, String>.from(baseUri.queryParameters);
    queryParams['token'] = token;
    return baseUri.replace(queryParameters: queryParams);
  }

  void connect() {
    if (_isConnecting || _channel != null) return;
    final token = _tokenProvider?.call();
    if (_tokenProvider != null && (token == null || token.isEmpty)) {
      if (kDebugMode && _kVerboseWsLogs) {
        debugPrint('[WebSocket] Skipping connect: no JWT token available.');
      }
      return;
    }

    _isConnecting = true;

    try {
      final uri = _buildAuthenticatedWsUri();
      if (kDebugMode && _kVerboseWsLogs) {
        debugPrint('[WebSocket] Connecting to ${uri.replace(queryParameters: {})} (Attempt ${_tracker.attempts}) ...');
      }

      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      channel.ready.then((_) {
        if (!identical(channel, _channel) || _connectedController.isClosed) {
          return;
        }
        _isConnecting = false;
        _tracker.reset();
        if (kDebugMode && _kVerboseWsLogs) {
          debugPrint('[WebSocket] Handshake succeeded.');
        }
        _subscribe();
        _startPing();
        _connectedController.add(null);
      }).catchError((error) {
        if (!identical(channel, _channel)) return;
        if (kDebugMode && _kVerboseWsLogs) {
          debugPrint('[WebSocket] Handshake Error: $error');
        }
        _scheduleExponentialReconnect();
      });

      _subscription = channel.stream.listen(
        (data) {
          if (!identical(channel, _channel)) return;
          _isConnecting = false;
          _tracker.reset();
          _handleMessage(data);
        },
        onError: (error) {
          if (!identical(channel, _channel)) return;
          if (kDebugMode && _kVerboseWsLogs) {
            debugPrint('[WebSocket] Connection Error: $error');
          }
          _scheduleExponentialReconnect();
        },
        onDone: () {
          if (!identical(channel, _channel)) return;
          if (kDebugMode && _kVerboseWsLogs) {
            debugPrint('[WebSocket] Connection closed by server.');
          }
          _scheduleExponentialReconnect();
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (kDebugMode && _kVerboseWsLogs) {
        debugPrint('[WebSocket] Connect exception: $e');
      }
      _scheduleExponentialReconnect();
    }
  }

  void _subscribe() {
    if (_channel == null || _currentUserId == null) return;
    try {
      final topics = WebSocketEvent.buildTopics(_currentCoupleSpaceId);
      final payload = jsonEncode({
        'action': 'SUBSCRIBE',
        'userId': _currentUserId,
        'coupleSpaceId': _currentCoupleSpaceId ?? '',
        'topics': topics,
      });
      _channel!.sink.add(payload);
      if (kDebugMode && _kVerboseWsLogs) {
        debugPrint(
          '[WebSocket] Subscribed User $_currentUserId to Space $_currentCoupleSpaceId '
          '(${topics.length} topics)',
        );
      }
    } catch (e) {
      if (kDebugMode && _kVerboseWsLogs) {
        debugPrint('[WebSocket] Subscribe error: $e');
      }
    }
  }

  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 35), (_) {
      if (_channel != null) {
        try {
          _channel!.sink.add(jsonEncode({'action': 'PING'}));
        } catch (_) {}
      }
    });
  }

  void _handleMessage(dynamic raw) {
    try {
      final Map<String, dynamic> json = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final event = json['event'] as String? ?? 'UNKNOWN';
      final topic = json['topic'] as String?;
      final spaceId = json['coupleSpaceId'] as String?;

      if (kDebugMode && _kVerboseWsLogs && !_highFrequencyEvents.contains(event.toUpperCase())) {
        debugPrint('[WebSocket Event Received] $event: $json');
      }

      final eventData = json.containsKey('data') && json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : json;

      if (!_eventController.isClosed) {
        _eventController.add(
          WebSocketEvent(
            event: event,
            data: eventData,
            topic: topic,
            coupleSpaceId: spaceId,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode && _kVerboseWsLogs) {
        debugPrint('[WebSocket] Parse error: $e');
      }
    }
  }

  void _scheduleExponentialReconnect() {
    _isConnecting = false;
    _cleanup();

    if (_currentUserId == null || _isBackgrounded) return;
    if (_reconnectTimer != null && _reconnectTimer!.isActive) {
      return;
    }

    final delayMs = _tracker.getNextDelayMs();
    _reconnectTimer = Timer(Duration(milliseconds: delayMs), () {
      if (_currentUserId != null) {
        connect();
      }
    });
  }

  void _cleanup() {
    _pingTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }

  void dispose() {
    if (_observerAttached) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
      _observerAttached = false;
    }
    _reconnectTimer?.cancel();
    _cleanup();
    _eventController.close();
    _connectedController.close();
  }
}

@Riverpod(keepAlive: true)
WebSocketSyncService webSocketSyncService(Ref ref) {
  final storage = ref.watch(localStorageServiceProvider);
  final service = WebSocketSyncService(tokenProvider: () => storage.authToken);
  ref.onDispose(() => service.dispose());
  return service;
}
