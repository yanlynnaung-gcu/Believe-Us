import 'dart:math';
import 'package:fpdart/fpdart.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/features/location_trust/data/services/geocoding_service.dart';
import 'package:thae_nge_lay/features/location_trust/domain/partner_location_arrival_model.dart';
import 'package:thae_nge_lay/features/location_trust/domain/trusted_place_model.dart';
import 'package:thae_nge_lay/features/notifications/service/fcm_notification_service.dart';

class SmartArrivalEngine {
  final GeocodingService _geocodingService;
  final FcmNotificationService _fcmService;

  SmartArrivalEngine({
    required GeocodingService geocodingService,
    required FcmNotificationService fcmService,
  }) : _geocodingService = geocodingService,
       _fcmService = fcmService;

  /// Haversine formula to calculate accurate ground distance in meters
  static double calculateDistanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * pi / 180.0;
    final dLon = (lon2 - lon1) * pi / 180.0;

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180.0) *
            cos(lat2 * pi / 180.0) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  Future<Either<Failure, PartnerLocationArrivalModel>> processLocalHeartbeat({
    required String partnerId,
    required String partnerName,
    required double latitude,
    required double longitude,
    required double speedKmh,
    required int batteryLevel,
    required bool isCharging,
    required List<TrustedPlaceModel> cachedTrustedPlaces,
    required List<PartnerLocationArrivalModel> cachedArrivalLogs,
  }) async {
    final now = DateTime.now();

    // 1. Check if inside 150m radius of any Trusted Place
    TrustedPlaceModel? matchedPlace;
    for (final place in cachedTrustedPlaces) {
      final dist = calculateDistanceMeters(
        latitude,
        longitude,
        place.latitude,
        place.longitude,
      );
      if (dist <= place.radiusMeters) {
        matchedPlace = place;
        break;
      }
    }

    PartnerLocationArrivalModel? activeLog;
    if (cachedArrivalLogs.isNotEmpty &&
        cachedArrivalLogs.last.departedAt == null) {
      activeLog = cachedArrivalLogs.last;
    }

    if (matchedPlace != null) {
      if (activeLog != null && activeLog.placeName == matchedPlace.name) {
        final updated = activeLog.copyWith(
          latitude: latitude,
          longitude: longitude,
          batteryLevel: batteryLevel,
          isCharging: isCharging,
          speedKmh: speedKmh,
          lastUpdatedAt: now,
        );
        cachedArrivalLogs[cachedArrivalLogs.length - 1] = updated;
        return right(updated);
      } else {
        if (activeLog != null) {
          cachedArrivalLogs[cachedArrivalLogs.length - 1] = activeLog.copyWith(
            departedAt: now,
            status: MovementStatus.moving,
          );
        }

        final address = await _geocodingService.reverseGeocode(
          latitude: latitude,
          longitude: longitude,
        );

        final newArrival = PartnerLocationArrivalModel(
          id: 'log-${now.millisecondsSinceEpoch}',
          userId: partnerId,
          latitude: latitude,
          longitude: longitude,
          addressLine: address,
          placeName: matchedPlace.name,
          status: MovementStatus.stationary,
          speedKmh: speedKmh,
          batteryLevel: batteryLevel,
          isCharging: isCharging,
          arrivedAt: now,
          departedAt: null,
          lastUpdatedAt: now,
        );
        cachedArrivalLogs.add(newArrival);

        if (matchedPlace.notifyArrival) {
          _fcmService.triggerLocationArrivalPush(
            partnerName: partnerName,
            placeName: matchedPlace.name,
          );
        }

        return right(newArrival);
      }
    }

    if (activeLog != null) {
      final distFromActive = calculateDistanceMeters(
        latitude,
        longitude,
        activeLog.latitude,
        activeLog.longitude,
      );

      if (distFromActive > 200.0) {
        cachedArrivalLogs[cachedArrivalLogs.length - 1] = activeLog.copyWith(
          departedAt: now,
          status: MovementStatus.moving,
        );
      } else {
        final updated = activeLog.copyWith(
          lastUpdatedAt: now,
          batteryLevel: batteryLevel,
          isCharging: isCharging,
          speedKmh: speedKmh,
        );
        cachedArrivalLogs[cachedArrivalLogs.length - 1] = updated;
        return right(updated);
      }
    }

    if (speedKmh < 3.0) {
      final address = await _geocodingService.reverseGeocode(
        latitude: latitude,
        longitude: longitude,
      );

      final newArrival = PartnerLocationArrivalModel(
        id: 'log-${now.millisecondsSinceEpoch}',
        userId: partnerId,
        latitude: latitude,
        longitude: longitude,
        addressLine: address,
        placeName: address.split(',').first,
        status: MovementStatus.stationary,
        speedKmh: speedKmh,
        batteryLevel: batteryLevel,
        isCharging: isCharging,
        arrivedAt: now,
        departedAt: null,
        lastUpdatedAt: now,
      );
      cachedArrivalLogs.add(newArrival);
      return right(newArrival);
    }

    final movingState = PartnerLocationArrivalModel(
      id: 'moving-${now.millisecondsSinceEpoch}',
      userId: partnerId,
      latitude: latitude,
      longitude: longitude,
      addressLine: 'In Transit',
      placeName: 'Moving (${speedKmh.toStringAsFixed(0)} km/h)',
      status: MovementStatus.moving,
      speedKmh: speedKmh,
      batteryLevel: batteryLevel,
      isCharging: isCharging,
      arrivedAt: now,
      departedAt: null,
      lastUpdatedAt: now,
    );
    return right(movingState);
  }
}
