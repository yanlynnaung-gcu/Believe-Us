import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/network/websocket_sync_service.dart';
import 'package:thae_nge_lay/features/location/domain/partner_location_status.dart';
import 'package:thae_nge_lay/features/location/services/location_service.dart';

part 'partner_location_notifier.g.dart';

@Riverpod(keepAlive: true)
class PartnerLocationNotifier extends _$PartnerLocationNotifier
    with WidgetsBindingObserver {
  Timer? _pollingTimer;
  StreamSubscription? _wsSub;
  bool _observerAttached = false;

  double _partnerLat = 16.8295;
  double _partnerLon = 96.1305;
  int _partnerBattery = 88;
  bool _partnerIsCharging = true;
  String _placeName = 'Kamayut, Yangon';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _pollingTimer?.cancel();
      _pollingTimer = null;
    } else if (state == AppLifecycleState.resumed) {
      _startPeriodicUpdates();
      refreshPartnerStatus();
    }
  }

  @override
  PartnerLocationStatus build() {
    _pollingTimer?.cancel();
    _wsSub?.cancel();

    if (!_observerAttached) {
      try {
        WidgetsBinding.instance.addObserver(this);
        _observerAttached = true;
      } catch (_) {}
    }

    ref.onDispose(() {
      _pollingTimer?.cancel();
      _wsSub?.cancel();
      if (_observerAttached) {
        try {
          WidgetsBinding.instance.removeObserver(this);
        } catch (_) {}
        _observerAttached = false;
      }
    });

    final ws = ref.watch(webSocketSyncServiceProvider);
    _wsSub = ws.onEvent('LOCATION_UPDATE').listen((e) {
      try {
        final d = e.data;
        if (d.containsKey('latitude')) {
          _partnerLat = (d['latitude'] as num).toDouble();
        }
        if (d.containsKey('longitude')) {
          _partnerLon = (d['longitude'] as num).toDouble();
        }
        if (d.containsKey('batteryLevel')) {
          _partnerBattery = (d['batteryLevel'] as num).toInt();
        }
        if (d.containsKey('isCharging')) {
          _partnerIsCharging = d['isCharging'] as bool? ?? false;
        }
        if (d.containsKey('placeName')) {
          _placeName = d['placeName'].toString();
        }
        final newStatus = _calculateStatus();
        if (_hasStatusChanged(newStatus)) {
          state = newStatus;
        }
      } catch (_) {}
    });

    _startPeriodicUpdates();
    return _calculateStatus();
  }

  bool _hasStatusChanged(PartnerLocationStatus newStatus) {
    return (state.latitude - newStatus.latitude).abs() > 0.0001 ||
        (state.longitude - newStatus.longitude).abs() > 0.0001 ||
        state.placeName != newStatus.placeName ||
        state.batteryLevel != newStatus.batteryLevel ||
        state.isCharging != newStatus.isCharging ||
        (state.distanceKm ?? 0.0) != (newStatus.distanceKm ?? 0.0);
  }

  PartnerLocationStatus _calculateStatus() {
    final locationSvc = ref.read(locationServiceProvider);
    const userLat = 16.7795;
    const userLon = 96.1603;

    final distanceKm = locationSvc.calculateDistanceInKm(
      startLatitude: userLat,
      startLongitude: userLon,
      endLatitude: _partnerLat,
      endLongitude: _partnerLon,
    );

    return PartnerLocationStatus(
      latitude: _partnerLat,
      longitude: _partnerLon,
      placeName: _placeName,
      batteryLevel: _partnerBattery,
      isCharging: _partnerIsCharging,
      lastUpdated: DateTime.now(),
      isOnline: true,
      distanceKm: double.parse(distanceKm.toStringAsFixed(1)),
    );
  }

  void _startPeriodicUpdates() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      final newStatus = _calculateStatus();
      if (_hasStatusChanged(newStatus)) {
        state = newStatus;
      }
    });
  }

  void refreshPartnerStatus() {
    state = _calculateStatus();
  }
}
