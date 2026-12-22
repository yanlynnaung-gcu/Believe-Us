import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/network/websocket_sync_service.dart';
import 'package:thae_nge_lay/features/auth/presentation/controllers/auth_state_notifier.dart';
import 'package:thae_nge_lay/features/emergency/data/repositories/emergency_repository.dart';
import 'package:thae_nge_lay/features/emergency/data/services/volume_button_service.dart';
import 'package:thae_nge_lay/features/emergency/domain/emergency_sos_model.dart';
import 'package:thae_nge_lay/features/emergency/presentation/controllers/emergency_state.dart';
import 'package:thae_nge_lay/features/emergency/presentation/controllers/volume_triple_press_detector.dart';
import 'package:thae_nge_lay/features/location/services/location_service.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/controllers/location_detail_controller.dart';

export 'emergency_state.dart';

part 'emergency_controller.g.dart';

class _EmergencyLifecycleObserver with WidgetsBindingObserver {
  final VoidCallback onResumed;

  _EmergencyLifecycleObserver({required this.onResumed});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResumed();
    }
  }
}

@Riverpod(keepAlive: true)
class EmergencyController extends _$EmergencyController {
  StreamSubscription? _volumeSub;
  StreamSubscription? _wsAlertSub;
  StreamSubscription? _wsResolvedSub;
  StreamSubscription? _wsConnectedSub;
  VolumeTriplePressDetector? _pressDetector;
  _EmergencyLifecycleObserver? _lifecycleObserver;
  bool _isSyncingMissedAlerts = false;

  @override
  EmergencyState build() {
    _pressDetector = VolumeTriplePressDetector(
      onCountChanged: (count) {
        state = state.copyWith(volumePressCount: count);
      },
      onTriplePress: () {
        triggerEmergencySOS(
          message: '🚨 EMERGENCY SOS! Physical Volume Up pressed 3 times!',
        );
      },
    );

    _lifecycleObserver = _EmergencyLifecycleObserver(
      onResumed: () {
        syncUnacknowledgedAlerts();
      },
    );
    WidgetsBinding.instance.addObserver(_lifecycleObserver!);

    ref.onDispose(() {
      _volumeSub?.cancel();
      _wsAlertSub?.cancel();
      _wsResolvedSub?.cancel();
      _wsConnectedSub?.cancel();
      _pressDetector?.dispose();
      if (_lifecycleObserver != null) {
        WidgetsBinding.instance.removeObserver(_lifecycleObserver!);
        _lifecycleObserver = null;
      }
    });

    final auth = ref.watch(authStateProvider);
    ref.read(webSocketSyncServiceProvider).updateCredentials(
      userId: auth?.id,
      coupleSpaceId: auth?.coupleSpaceId,
    );

    _initSubscriptions();

    if (auth?.coupleSpaceId != null && auth!.coupleSpaceId!.isNotEmpty) {
      Future.microtask(syncUnacknowledgedAlerts);
    }

    return const EmergencyState();
  }

  void _initSubscriptions() {
    final volumeSvc = ref.watch(volumeButtonServiceProvider);
    _volumeSub?.cancel();
    _volumeSub = volumeSvc.volumeButtonEvents.listen((event) {
      if (event == VolumeButtonEvent.VOLUME_UP) {
        handleVolumeUpPress();
      }
    });

    final ws = ref.watch(webSocketSyncServiceProvider);
    _wsAlertSub?.cancel();
    _wsAlertSub = ws.onEvent('EMERGENCY_ALERT').listen((event) {
      _handleIncomingEmergencyAlert(event.data);
    });

    _wsResolvedSub?.cancel();
    _wsResolvedSub = ws.onEvent('EMERGENCY_RESOLVED').listen((event) {
      _handleIncomingEmergencyResolved(event.data);
    });

    _wsConnectedSub?.cancel();
    _wsConnectedSub = ws.onConnectedStream.listen((_) {
      syncUnacknowledgedAlerts();
    });
  }

  /// Fetches any unacknowledged emergency SOS alerts persisted while offline.
  Future<void> syncUnacknowledgedAlerts() async {
    if (_isSyncingMissedAlerts) return;
    final auth = ref.read(authStateProvider);
    final currentUserId = auth?.id;
    final coupleSpaceId = auth?.coupleSpaceId;
    if (currentUserId == null || coupleSpaceId == null || coupleSpaceId.isEmpty) {
      return;
    }

    _isSyncingMissedAlerts = true;
    try {
      final result = await ref.read(emergencyRepositoryProvider).fetchUnacknowledgedAlerts();
      result.fold(
        (_) {},
        (alerts) {
          final partnerAlert = alerts.cast<EmergencySOSModel?>().firstWhere(
            (a) => a != null && a.senderId != currentUserId,
            orElse: () => null,
          );
          if (partnerAlert != null && state.activeAlert?.alertId != partnerAlert.alertId) {
            state = state.copyWith(
              activeAlert: partnerAlert,
              isAlarmActive: true,
            );
            HapticFeedback.heavyImpact();
          }
        },
      );
    } finally {
      _isSyncingMissedAlerts = false;
    }
  }

  void handleVolumeUpPress() {
    _pressDetector?.handlePress();
  }

  /// High-accuracy GPS capture, emergency API dispatch, and local alarm activation
  Future<EmergencySOSModel?> triggerEmergencySOS({String? message}) async {
    state = state.copyWith(isTriggering: true, errorMessage: null);

    for (final ms in [0, 160, 320]) {
      Future.delayed(Duration(milliseconds: ms), HapticFeedback.heavyImpact);
    }

    final loc = await _resolveLocation();
    final distressMsg = (message != null && message.trim().isNotEmpty)
        ? message.trim()
        : '🚨 EMERGENCY SOS: Immediate assistance required!';

    final auth = ref.read(authStateProvider);
    final coupleSpaceId = auth?.coupleSpaceId ?? '';
    final senderName = auth?.displayName ?? 'You';
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final fallbackAlertId = 'sos_$nowMs';

    final repo = ref.read(emergencyRepositoryProvider);
    final result = await repo.sendEmergencyAlert(
      latitude: loc.lat,
      longitude: loc.lng,
      message: distressMsg,
      address: loc.address,
      timestamp: nowMs,
    );

    EmergencySOSModel activeModel = EmergencySOSModel(
      alertId: fallbackAlertId,
      senderId: auth?.id ?? 'me',
      senderName: senderName,
      partnerId: auth?.partnerId,
      coupleSpaceId: coupleSpaceId,
      latitude: loc.lat,
      longitude: loc.lng,
      timestamp: DateTime.fromMillisecondsSinceEpoch(nowMs),
      message: distressMsg,
      address: loc.address,
      status: 'ACTIVE_EMERGENCY',
      isSender: true,
    );

    result.fold(
      (failure) {
        // Fallback: dispatch via the existing authenticated WebSocket connection
        if (coupleSpaceId.isNotEmpty) {
          ref.read(webSocketSyncServiceProvider).sendEvent(
            event: 'EMERGENCY_ALERT',
            topic: '/topic/couple.$coupleSpaceId.emergency',
            data: activeModel.toJson(),
          );
        }
        state = state.copyWith(
          isTriggering: false,
          isAlarmActive: true,
          activeAlert: activeModel,
          errorMessage: failure.message,
        );
      },
      (sosModel) {
        activeModel = sosModel;
        state = state.copyWith(
          isTriggering: false,
          isAlarmActive: true,
          activeAlert: sosModel,
          errorMessage: null,
        );
      },
    );

    return activeModel;
  }

  Future<({double lat, double lng, String address})> _resolveLocation() async {
    double lat = 16.8295, lng = 96.1305;
    String addr = 'Live GPS Location';
    try {
      final pos = await ref.read(locationServiceProvider).getCurrentPosition();
      if (pos != null) {
        lat = pos.latitude;
        lng = pos.longitude;
      }
    } catch (_) {}
    try {
      final resolved = await ref.read(geocodingServiceProvider).reverseGeocode(
        latitude: lat,
        longitude: lng,
      );
      if (resolved.isNotEmpty) addr = resolved;
    } catch (_) {}
    return (lat: lat, lng: lng, address: addr);
  }

  void _handleIncomingEmergencyAlert(dynamic rawData) {
    if (rawData is Map) {
      final map = Map<String, dynamic>.from(rawData);
      final currentUserId = ref.read(authStateProvider)?.id;
      final model = EmergencySOSModel.fromJson(
        map,
        isSender: currentUserId != null && map['senderId']?.toString() == currentUserId,
      );
      if (model.isSender) return;
      state = state.copyWith(
        activeAlert: model,
        isAlarmActive: true,
      );
      HapticFeedback.heavyImpact();
    }
  }

  void _handleIncomingEmergencyResolved(dynamic rawData) {
    if (rawData is Map) {
      final resolvedAlertId = rawData['alertId']?.toString();
      if (state.activeAlert != null &&
          (resolvedAlertId == null || state.activeAlert!.alertId == resolvedAlertId)) {
        state = state.copyWith(
          clearActiveAlert: true,
          isAlarmActive: false,
          volumePressCount: 0,
          errorMessage: null,
        );
      }
    }
  }

  void dismissAlert() {
    final alert = state.activeAlert;
    if (alert != null) {
      final auth = ref.read(authStateProvider);
      final coupleSpaceId = auth?.coupleSpaceId ?? alert.coupleSpaceId;
      ref.read(emergencyRepositoryProvider).acknowledgeAlert(alert.alertId);
      ref.read(webSocketSyncServiceProvider).sendEvent(
        event: 'EMERGENCY_RESOLVED',
        topic: '/topic/couple.$coupleSpaceId.emergency',
        data: {
          'alertId': alert.alertId,
          'status': 'RESOLVED',
          'resolvedBy': auth?.displayName ?? 'You',
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        },
      );
    }

    state = state.copyWith(
      clearActiveAlert: true,
      isAlarmActive: false,
      volumePressCount: 0,
      errorMessage: null,
    );
  }
}
