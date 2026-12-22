import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/network/websocket_sync_service.dart';

part 'websocket_service.g.dart';

/// Standard Real-Time Active Synchronization Service (STOMP / WebSocket)
/// Handles Daily Notes, Live map location sync, and active couple chats.
class WebSocketService {
  final WebSocketSyncService _syncService;

  WebSocketService({WebSocketSyncService? syncService})
      : _syncService = syncService ?? WebSocketSyncService();

  static const double _minLocationDistanceMeters = 10.0;
  static const Duration _minLocationInterval = Duration(seconds: 4);

  String? _userId;
  String? _coupleSpaceId;
  double? _lastSentLat;
  double? _lastSentLng;
  DateTime? _lastLocationSentAt;

  // Streams for specific domain events
  final StreamController<Map<String, dynamic>> _dailyNoteController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _locationController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _chatController =
      StreamController<Map<String, dynamic>>.broadcast();

  StreamSubscription<WebSocketEvent>? _eventSub;

  Stream<Map<String, dynamic>> get dailyNoteStream => _dailyNoteController.stream;
  Stream<Map<String, dynamic>> get locationStream => _locationController.stream;
  Stream<Map<String, dynamic>> get chatStream => _chatController.stream;
  Stream<WebSocketEvent> get rawEventStream => _syncService.eventStream;

  bool get isConnected => _syncService.isConnected;

  void initialize({required String? userId, required String? coupleSpaceId}) {
    _userId = userId;
    _coupleSpaceId = coupleSpaceId;

    _eventSub?.cancel();
    _eventSub = _syncService.eventStream.listen(_routeEvent);

    _syncService.updateCredentials(userId: userId, coupleSpaceId: coupleSpaceId);
  }

  void _routeEvent(WebSocketEvent event) {
    final topic = event.topic ?? '';
    final eventName = event.event.toUpperCase();

    // Route Daily Notes
    if (topic.endsWith('.note') ||
        eventName == 'NOTE_UPDATE' ||
        eventName == 'DAILY_NOTE') {
      _dailyNoteController.add(event.data);
    }

    // Route Live Location Updates
    if (topic.endsWith('.location') ||
        eventName == 'LOCATION_UPDATE' ||
        eventName == 'HEARTBEAT') {
      _locationController.add(event.data);
    }

    // Route Active Chat
    if (topic.endsWith('.chat') ||
        eventName == 'CHAT_MESSAGE' ||
        eventName == 'MESSAGE') {
      _chatController.add(event.data);
    }
  }

  /// Sends a Daily Note synchronization event to the partner over WebSocket
  void sendDailyNote({
    required String note,
    String? mood,
    Map<String, dynamic>? additionalData,
  }) {
    final spaceId = _coupleSpaceId ?? _syncService.currentCoupleSpaceId;
    final userId = _userId ?? _syncService.currentUserId;
    if (spaceId == null || spaceId.isEmpty) return;
    final topic = '/topic/couple.$spaceId.note';
    final payload = <String, dynamic>{
      'type': 'DAILY_NOTE',
      'note': note,
      'mood': mood ?? 'happy',
      'senderId': userId ?? '',
      'coupleSpaceId': spaceId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      if (additionalData != null) ...additionalData,
    };

    _syncService.sendEvent(
      event: 'NOTE_UPDATE',
      topic: topic,
      data: payload,
    );
    debugPrint('[WebSocketService] Dispatched Daily Note to $topic: $note');
  }

  /// Sends live GPS map location heartbeat to the partner over WebSocket.
  /// Enforces a minimum 10m distance filter or 4-second interval to prevent socket flooding.
  void sendLocationHeartbeat({
    required double latitude,
    required double longitude,
    double? speed,
    double? heading,
    int? batteryLevel,
    bool isCharging = false,
  }) {
    final spaceId = _coupleSpaceId ?? _syncService.currentCoupleSpaceId;
    final userId = _userId ?? _syncService.currentUserId;
    if (spaceId == null || spaceId.isEmpty) return;

    final now = DateTime.now();
    if (_lastLocationSentAt != null && _lastSentLat != null && _lastSentLng != null) {
      final elapsed = now.difference(_lastLocationSentAt!);
      final distanceMeters = Geolocator.distanceBetween(
        _lastSentLat!,
        _lastSentLng!,
        latitude,
        longitude,
      );
      if (distanceMeters < _minLocationDistanceMeters && elapsed < _minLocationInterval) {
        return;
      }
    }

    _lastSentLat = latitude;
    _lastSentLng = longitude;
    _lastLocationSentAt = now;

    final topic = '/topic/couple.$spaceId.location';
    final payload = <String, dynamic>{
      'type': 'LOCATION_HEARTBEAT',
      'senderId': userId ?? '',
      'coupleSpaceId': spaceId,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed ?? 0.0,
      'heading': heading ?? 0.0,
      'batteryLevel': batteryLevel ?? 100,
      'isCharging': isCharging,
      'timestamp': now.millisecondsSinceEpoch,
    };

    _syncService.sendEvent(
      event: 'LOCATION_UPDATE',
      topic: topic,
      data: payload,
    );
  }

  /// Sends active couple chat message
  void sendChatMessage(Map<String, dynamic> messageData) {
    final spaceId = _coupleSpaceId ?? _syncService.currentCoupleSpaceId;
    if (spaceId == null || spaceId.isEmpty) return;
    final topic = '/topic/couple.$spaceId.chat';

    _syncService.sendEvent(
      event: 'CHAT_MESSAGE',
      topic: topic,
      data: messageData,
    );
  }

  void connect() => _syncService.connect();

  void dispose() {
    _eventSub?.cancel();
    _dailyNoteController.close();
    _locationController.close();
    _chatController.close();
  }
}

@Riverpod(keepAlive: true)
WebSocketService webSocketService(Ref ref) {
  final syncService = ref.watch(webSocketSyncServiceProvider);
  final service = WebSocketService(syncService: syncService);
  ref.onDispose(() => service.dispose());
  return service;
}
